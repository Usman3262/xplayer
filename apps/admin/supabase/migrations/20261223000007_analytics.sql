-- 10.1 Analytics. Apps send small events in batches (app open, play start,
-- errors). The server rolls them up by day. No stream URLs, credentials or
-- panel logins. Raw events are kept briefly; daily numbers last longer.
-- Top titles feed the existing watch_stats Home / Top 10 source.

insert into public.feature_flags (key, name, description, enabled)
values ('analytics', 'Usage analytics', 'Apps send batched opens, plays and errors for the Analytics page', true)
on conflict (key) do nothing;

insert into public.app_settings (key, category, value_type, value, default_value, validation, description) values
  ('analytics.event_retention_days', 'analytics', 'int', '14', '14', '{"min":2,"max":90}',
   'Days to keep raw analytics events'),
  ('analytics.daily_retention_days', 'analytics', 'int', '365', '365', '{"min":30,"max":730}',
   'Days to keep daily analytics rollups')
on conflict (key) do nothing;

create table public.analytics_events (
  id            bigint generated always as identity primary key,
  created_at    timestamptz not null default now(),
  occurred_at   timestamptz not null,
  device_id     text not null check (device_id ~ '^[a-z0-9]{8,64}$'),
  user_id       uuid references auth.users (id) on delete set null,
  platform      text not null check (platform in ('android', 'ios', 'android_tv', 'web')),
  app_version   text check (char_length(app_version) <= 40),
  event         text not null check (event in ('app_open', 'play', 'error')),
  kind          text check (kind is null or kind in ('movie', 'series', 'live', 'episode')),
  panel_type    text check (panel_type is null or panel_type in ('xtream', 'm3u', 'stalker')),
  title         text check (title is null or char_length(title) <= 200),
  tmdb_id       int check (tmdb_id is null or tmdb_id > 0),
  panel_item_id text check (panel_item_id is null or char_length(panel_item_id) <= 80),
  error_kind    text check (error_kind is null or char_length(error_kind) <= 40)
);
comment on table public.analytics_events is '10.1 raw batched app events. No credentials or stream URLs. Auto-pruned.';
create index analytics_events_created_idx on public.analytics_events (created_at desc);
create index analytics_events_device_idx on public.analytics_events (device_id, created_at desc);
create index analytics_events_play_idx on public.analytics_events (event, occurred_at desc)
  where event = 'play';

create table public.analytics_daily (
  day         date not null,
  event       text not null check (event in ('app_open', 'play', 'error')),
  kind        text not null default '',
  panel_type  text not null default '',
  platform    text not null default '',
  error_kind  text not null default '',
  count       bigint not null default 0 check (count >= 0),
  primary key (day, event, kind, panel_type, platform, error_kind)
);
comment on table public.analytics_daily is '10.1 daily counts for opens, plays and errors.';
create index analytics_daily_day_idx on public.analytics_daily (day desc);

create table public.analytics_device_days (
  day         date not null,
  device_id   text not null check (device_id ~ '^[a-z0-9]{8,64}$'),
  platform    text not null,
  panel_type  text not null default '',
  primary key (day, device_id)
);
comment on table public.analytics_device_days is '10.1 one row per device per day, for active-device counts.';
create index analytics_device_days_day_idx on public.analytics_device_days (day desc);

create table public.analytics_title_daily (
  day           date not null,
  kind          text not null check (kind in ('movie', 'series', 'live')),
  title_key     text not null,
  title         text not null check (char_length(title) <= 200),
  tmdb_id       int,
  panel_item_id text,
  plays         bigint not null default 0 check (plays >= 0),
  primary key (day, kind, title_key)
);
comment on table public.analytics_title_daily is '10.1 daily play counts per title. Used by Analytics and watch_stats.';
create index analytics_title_daily_plays_idx on public.analytics_title_daily (day desc, plays desc);

alter table public.analytics_events enable row level security;
alter table public.analytics_daily enable row level security;
alter table public.analytics_device_days enable row level security;
alter table public.analytics_title_daily enable row level security;

revoke all on public.analytics_events from anon, authenticated;
revoke all on public.analytics_daily from anon, authenticated;
revoke all on public.analytics_device_days from anon, authenticated;
revoke all on public.analytics_title_daily from anon, authenticated;

grant select on public.analytics_daily to authenticated;
grant select on public.analytics_title_daily to authenticated;
grant select on public.analytics_device_days to authenticated;
grant select on public.analytics_events to authenticated;

create policy analytics_daily_admin on public.analytics_daily
  for select to authenticated using ((select public.has_permission('analytics.read')));
create policy analytics_title_daily_admin on public.analytics_title_daily
  for select to authenticated using ((select public.has_permission('analytics.read')));
create policy analytics_device_days_admin on public.analytics_device_days
  for select to authenticated using ((select public.has_permission('analytics.read')));
create policy analytics_events_admin on public.analytics_events
  for select to authenticated using ((select public.has_permission('analytics.read')));

create or replace function public._analytics_title_key(
  p_kind text, p_title text, p_tmdb int, p_item text)
returns text
language sql
immutable
set search_path = ''
as $$
  select coalesce(
    case when p_tmdb is not null and p_tmdb > 0 then 'tmdb:' || p_tmdb::text end,
    case when length(trim(coalesce(p_title, ''))) >= 2 then 'title:' || lower(trim(p_title)) end,
    case when length(trim(coalesce(p_item, ''))) >= 1 then 'item:' || trim(p_item) end,
    'unknown'
  );
$$;
revoke all on function public._analytics_title_key(text, text, int, text) from public, anon, authenticated;

create or replace function public._analytics_clean_title(p_title text)
returns text
language sql
immutable
set search_path = ''
as $$
  select left(regexp_replace(trim(coalesce(p_title, '')), '\s+', ' ', 'g'), 200);
$$;
revoke all on function public._analytics_clean_title(text) from public, anon, authenticated;

-- Batch upload. Never throws to the app: bad rows are skipped, floods return 0.
create or replace function public.record_analytics_events(
  p_device text,
  p_platform text,
  p_version text,
  p_events jsonb
)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  enabled boolean;
  recent int;
  n int := 0;
  e jsonb;
  ev text;
  knd text;
  pnl text;
  ttl text;
  err text;
  item text;
  tmdb int;
  t timestamptz;
  plat text;
  day date;
  title_kind text;
  title_key text;
begin
  select f.enabled into enabled from public.feature_flags f where f.key = 'analytics';
  if enabled is false then
    return 0;
  end if;
  plat := case when p_platform in ('android', 'ios', 'android_tv', 'web') then p_platform else null end;
  if p_device !~ '^[a-z0-9]{8,64}$' or plat is null
     or jsonb_typeof(p_events) <> 'array' or jsonb_array_length(p_events) > 50 then
    return 0;
  end if;

  select count(*) into recent from public.analytics_events
   where device_id = p_device and created_at > now() - interval '10 minutes';
  if recent >= 200 then
    return 0;
  end if;

  for e in select * from jsonb_array_elements(p_events) loop
    continue when jsonb_typeof(e) <> 'object';
    ev := e ->> 'e';
    continue when ev not in ('app_open', 'play', 'error');
    knd := e ->> 'kind';
    if knd is not null and knd not in ('movie', 'series', 'live', 'episode') then
      knd := null;
    end if;
    pnl := e ->> 'panel';
    if pnl is not null and pnl not in ('xtream', 'm3u', 'stalker') then
      pnl := null;
    end if;
    ttl := public._analytics_clean_title(e ->> 'title');
    if ttl = '' or ttl ~* 'https?://' or ttl ~* 'password' then
      ttl := null;
    end if;
    err := left(regexp_replace(lower(coalesce(e ->> 'error', '')), '[^a-z0-9_]+', '', 'g'), 40);
    if err = '' then err := null; end if;
    item := left(trim(coalesce(e ->> 'item', '')), 80);
    if item = '' or item ~* 'https?://' then item := null; end if;
    begin
      tmdb := nullif(e ->> 'tmdb', '')::int;
    exception when others then
      tmdb := null;
    end;
    if tmdb is not null and tmdb <= 0 then tmdb := null; end if;
    begin
      t := (e ->> 't')::timestamptz;
    exception when others then
      t := now();
    end;
    if t is null or t > now() + interval '1 day' or t < now() - interval '7 days' then
      t := now();
    end if;
    if ev = 'play' and knd is null then
      continue;
    end if;
    if ev = 'error' and err is null then
      err := 'other';
    end if;

    insert into public.analytics_events (
      occurred_at, device_id, user_id, platform, app_version, event, kind,
      panel_type, title, tmdb_id, panel_item_id, error_kind)
    values (
      t, p_device, (select auth.uid()), plat, left(p_version, 40), ev, knd,
      pnl, ttl, tmdb, item, err);

    day := (t at time zone 'utc')::date;
    insert into public.analytics_daily (day, event, kind, panel_type, platform, error_kind, count)
    values (day, ev, coalesce(knd, ''), coalesce(pnl, ''), plat, coalesce(err, ''), 1)
    on conflict (day, event, kind, panel_type, platform, error_kind)
    do update set count = public.analytics_daily.count + 1;

    insert into public.analytics_device_days (day, device_id, platform, panel_type)
    values (day, p_device, plat, coalesce(pnl, ''))
    on conflict (day, device_id) do update
      set panel_type = case when excluded.panel_type <> '' then excluded.panel_type
                            else public.analytics_device_days.panel_type end;

    if ev = 'play' and ttl is not null then
      title_kind := case when knd in ('series', 'episode') then 'series'
                         when knd = 'live' then 'live' else 'movie' end;
      title_key := public._analytics_title_key(title_kind, ttl, tmdb, item);
      insert into public.analytics_title_daily (day, kind, title_key, title, tmdb_id, panel_item_id, plays)
      values (day, title_kind, title_key, ttl, tmdb, item, 1)
      on conflict (day, kind, title_key) do update
        set plays = public.analytics_title_daily.plays + 1,
            title = excluded.title,
            tmdb_id = coalesce(excluded.tmdb_id, public.analytics_title_daily.tmdb_id),
            panel_item_id = coalesce(excluded.panel_item_id, public.analytics_title_daily.panel_item_id);
    end if;
    n := n + 1;
  end loop;
  return n;
end;
$$;
revoke all on function public.record_analytics_events(text, text, text, jsonb) from public;
grant execute on function public.record_analytics_events(text, text, text, jsonb) to anon, authenticated;

-- Public top titles for the watch_stats Home / Top 10 source. No user ids.
create or replace function public.get_watch_stats(
  p_kind text default 'mixed',
  p_days int default 14,
  p_limit int default 40
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  enabled boolean;
  knd text := case when p_kind in ('movie', 'series', 'live', 'mixed') then p_kind else 'mixed' end;
  days int := least(greatest(coalesce(p_days, 14), 1), 90);
  lim int := least(greatest(coalesce(p_limit, 40), 1), 50);
  items jsonb;
begin
  select f.enabled into enabled from public.feature_flags f where f.key = 'analytics';
  if enabled is false then
    return '[]'::jsonb;
  end if;
  select coalesce(jsonb_agg(x.item order by x.plays desc, x.title), '[]'::jsonb)
    into items
    from (
      select t.kind, t.title, t.tmdb_id, t.panel_item_id, sum(t.plays)::int as plays,
             jsonb_build_object(
               'kind', t.kind,
               'title', t.title,
               'tmdb_id', t.tmdb_id,
               'panel_item_id', t.panel_item_id,
               'plays', sum(t.plays)::int
             ) as item
        from public.analytics_title_daily t
       where t.day >= ((now() at time zone 'utc')::date - (days - 1))
         and (knd = 'mixed' or t.kind = knd)
       group by t.kind, t.title_key, t.title, t.tmdb_id, t.panel_item_id
       order by sum(t.plays) desc, t.title
       limit lim
    ) x;
  return items;
end;
$$;
revoke all on function public.get_watch_stats(text, int, int) from public;
grant execute on function public.get_watch_stats(text, int, int) to anon, authenticated;

create or replace function public.admin_analytics_overview(p_days int default 7)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  days int := least(greatest(coalesce(p_days, 7), 1), 90);
  since date := ((now() at time zone 'utc')::date - (days - 1));
  flag_on boolean;
  result jsonb;
begin
  if not public.has_permission('analytics.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select f.enabled into flag_on from public.feature_flags f where f.key = 'analytics';

  select jsonb_build_object(
    'days', days,
    'flag_on', coalesce(flag_on, true),
    'active_devices', (select count(distinct device_id) from public.analytics_device_days where day >= since),
    'app_opens', (select coalesce(sum(count), 0) from public.analytics_daily where day >= since and event = 'app_open'),
    'plays', (select coalesce(sum(count), 0) from public.analytics_daily where day >= since and event = 'play'),
    'errors', (select coalesce(sum(count), 0) from public.analytics_daily where day >= since and event = 'error'),
    'by_kind', coalesce((
      select jsonb_agg(jsonb_build_object('kind', kind, 'plays', plays) order by plays desc)
        from (select kind, sum(count)::int as plays from public.analytics_daily
               where day >= since and event = 'play' and kind <> '' group by kind) k), '[]'::jsonb),
    'by_panel', coalesce((
      select jsonb_agg(jsonb_build_object('panel', panel_type, 'plays', plays, 'opens', opens) order by plays desc)
        from (
          select coalesce(nullif(panel_type, ''), 'unknown') as panel_type,
                 coalesce(sum(count) filter (where event = 'play'), 0)::int as plays,
                 coalesce(sum(count) filter (where event = 'app_open'), 0)::int as opens
            from public.analytics_daily where day >= since group by 1
        ) p), '[]'::jsonb),
    'by_platform', coalesce((
      select jsonb_agg(jsonb_build_object('platform', platform, 'devices', devices, 'opens', opens) order by devices desc)
        from (
          select d.platform,
                 count(distinct d.device_id)::int as devices,
                 coalesce((select sum(a.count) from public.analytics_daily a
                            where a.day >= since and a.event = 'app_open' and a.platform = d.platform), 0)::int as opens
            from public.analytics_device_days d where d.day >= since group by d.platform
        ) p), '[]'::jsonb),
    'top_titles', coalesce((
      select jsonb_agg(jsonb_build_object(
               'kind', kind, 'title', title, 'tmdb_id', tmdb_id, 'plays', plays) order by plays desc)
        from (
          select kind, title, tmdb_id, sum(plays)::int as plays
            from public.analytics_title_daily
           where day >= since
           group by kind, title_key, title, tmdb_id
           order by sum(plays) desc
           limit 20
        ) t), '[]'::jsonb),
    'errors_by_kind', coalesce((
      select jsonb_agg(jsonb_build_object('error', error_kind, 'count', n) order by n desc)
        from (select error_kind, sum(count)::int as n from public.analytics_daily
               where day >= since and event = 'error' and error_kind <> '' group by error_kind) e), '[]'::jsonb),
    'daily', coalesce((
      select jsonb_agg(jsonb_build_object(
               'day', d.day, 'opens', d.opens, 'plays', d.plays, 'errors', d.errors, 'devices', d.devices)
             order by d.day)
        from (
          select gs::date as day,
                 coalesce((select sum(count) from public.analytics_daily a
                            where a.day = gs::date and a.event = 'app_open'), 0)::int as opens,
                 coalesce((select sum(count) from public.analytics_daily a
                            where a.day = gs::date and a.event = 'play'), 0)::int as plays,
                 coalesce((select sum(count) from public.analytics_daily a
                            where a.day = gs::date and a.event = 'error'), 0)::int as errors,
                 coalesce((select count(*) from public.analytics_device_days dd
                            where dd.day = gs::date), 0)::int as devices
            from generate_series(since, (now() at time zone 'utc')::date, interval '1 day') gs
        ) d), '[]'::jsonb)
  ) into result;
  return result;
end;
$$;
revoke all on function public.admin_analytics_overview(int) from public, anon;
grant execute on function public.admin_analytics_overview(int) to authenticated;

create or replace function public._analytics_maintenance()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  event_days int;
  daily_days int;
begin
  select coalesce((value)::text::int, 14) into event_days
    from public.app_settings where key = 'analytics.event_retention_days';
  select coalesce((value)::text::int, 365) into daily_days
    from public.app_settings where key = 'analytics.daily_retention_days';
  delete from public.analytics_events
   where id in (select id from public.analytics_events
                 where created_at < now() - make_interval(days => coalesce(event_days, 14))
                 limit 20000);
  delete from public.analytics_device_days where day < ((now() at time zone 'utc')::date - coalesce(daily_days, 365));
  delete from public.analytics_daily where day < ((now() at time zone 'utc')::date - coalesce(daily_days, 365));
  delete from public.analytics_title_daily where day < ((now() at time zone 'utc')::date - coalesce(daily_days, 365));
end;
$$;
revoke all on function public._analytics_maintenance() from public, anon, authenticated;

create extension if not exists pg_cron;
select cron.schedule('analytics-retention', '23 3 * * *', 'select public._analytics_maintenance()');
