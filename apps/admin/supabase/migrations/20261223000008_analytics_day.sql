-- 10.1 follow-up: PL/pgSQL variable `day` clashed with analytics_daily.day
-- (same class of bug as 9.4 redeem_coupon `code`).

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
  v_day date;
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

    v_day := (t at time zone 'utc')::date;
    insert into public.analytics_daily (day, event, kind, panel_type, platform, error_kind, count)
    values (v_day, ev, coalesce(knd, ''), coalesce(pnl, ''), plat, coalesce(err, ''), 1)
    on conflict (day, event, kind, panel_type, platform, error_kind)
    do update set count = public.analytics_daily.count + 1;

    insert into public.analytics_device_days (day, device_id, platform, panel_type)
    values (v_day, p_device, plat, coalesce(pnl, ''))
    on conflict (day, device_id) do update
      set panel_type = case when excluded.panel_type <> '' then excluded.panel_type
                            else public.analytics_device_days.panel_type end;

    if ev = 'play' and ttl is not null then
      title_kind := case when knd in ('series', 'episode') then 'series'
                         when knd = 'live' then 'live' else 'movie' end;
      title_key := public._analytics_title_key(title_kind, ttl, tmdb, item);
      insert into public.analytics_title_daily (day, kind, title_key, title, tmdb_id, panel_item_id, plays)
      values (v_day, title_kind, title_key, ttl, tmdb, item, 1)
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
