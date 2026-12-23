-- 10.1 follow-up: prefix every PL/pgSQL variable so none can clash with a
-- table column (`day`, `title_key`, …).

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
  v_enabled boolean;
  v_recent int;
  v_n int := 0;
  v_e jsonb;
  v_ev text;
  v_knd text;
  v_pnl text;
  v_ttl text;
  v_err text;
  v_item text;
  v_tmdb int;
  v_t timestamptz;
  v_plat text;
  v_day date;
  v_title_kind text;
  v_title_key text;
begin
  select f.enabled into v_enabled from public.feature_flags f where f.key = 'analytics';
  if v_enabled is false then
    return 0;
  end if;
  v_plat := case when p_platform in ('android', 'ios', 'android_tv', 'web') then p_platform else null end;
  if p_device !~ '^[a-z0-9]{8,64}$' or v_plat is null
     or jsonb_typeof(p_events) <> 'array' or jsonb_array_length(p_events) > 50 then
    return 0;
  end if;

  select count(*) into v_recent from public.analytics_events
   where device_id = p_device and created_at > now() - interval '10 minutes';
  if v_recent >= 200 then
    return 0;
  end if;

  for v_e in select * from jsonb_array_elements(p_events) loop
    continue when jsonb_typeof(v_e) <> 'object';
    v_ev := v_e ->> 'e';
    continue when v_ev not in ('app_open', 'play', 'error');
    v_knd := v_e ->> 'kind';
    if v_knd is not null and v_knd not in ('movie', 'series', 'live', 'episode') then
      v_knd := null;
    end if;
    v_pnl := v_e ->> 'panel';
    if v_pnl is not null and v_pnl not in ('xtream', 'm3u', 'stalker') then
      v_pnl := null;
    end if;
    v_ttl := public._analytics_clean_title(v_e ->> 'title');
    if v_ttl = '' or v_ttl ~* 'https?://' or v_ttl ~* 'password' then
      v_ttl := null;
    end if;
    v_err := left(regexp_replace(lower(coalesce(v_e ->> 'error', '')), '[^a-z0-9_]+', '', 'g'), 40);
    if v_err = '' then v_err := null; end if;
    v_item := left(trim(coalesce(v_e ->> 'item', '')), 80);
    if v_item = '' or v_item ~* 'https?://' then v_item := null; end if;
    begin
      v_tmdb := nullif(v_e ->> 'tmdb', '')::int;
    exception when others then
      v_tmdb := null;
    end;
    if v_tmdb is not null and v_tmdb <= 0 then v_tmdb := null; end if;
    begin
      v_t := (v_e ->> 't')::timestamptz;
    exception when others then
      v_t := now();
    end;
    if v_t is null or v_t > now() + interval '1 day' or v_t < now() - interval '7 days' then
      v_t := now();
    end if;
    if v_ev = 'play' and v_knd is null then
      continue;
    end if;
    if v_ev = 'error' and v_err is null then
      v_err := 'other';
    end if;

    insert into public.analytics_events (
      occurred_at, device_id, user_id, platform, app_version, event, kind,
      panel_type, title, tmdb_id, panel_item_id, error_kind)
    values (
      v_t, p_device, (select auth.uid()), v_plat, left(p_version, 40), v_ev, v_knd,
      v_pnl, v_ttl, v_tmdb, v_item, v_err);

    v_day := (v_t at time zone 'utc')::date;
    insert into public.analytics_daily (day, event, kind, panel_type, platform, error_kind, count)
    values (v_day, v_ev, coalesce(v_knd, ''), coalesce(v_pnl, ''), v_plat, coalesce(v_err, ''), 1)
    on conflict (day, event, kind, panel_type, platform, error_kind)
    do update set count = public.analytics_daily.count + 1;

    insert into public.analytics_device_days (day, device_id, platform, panel_type)
    values (v_day, p_device, v_plat, coalesce(v_pnl, ''))
    on conflict (day, device_id) do update
      set panel_type = case when excluded.panel_type <> '' then excluded.panel_type
                            else public.analytics_device_days.panel_type end;

    if v_ev = 'play' and v_ttl is not null then
      v_title_kind := case when v_knd in ('series', 'episode') then 'series'
                           when v_knd = 'live' then 'live' else 'movie' end;
      v_title_key := public._analytics_title_key(v_title_kind, v_ttl, v_tmdb, v_item);
      insert into public.analytics_title_daily (day, kind, title_key, title, tmdb_id, panel_item_id, plays)
      values (v_day, v_title_kind, v_title_key, v_ttl, v_tmdb, v_item, 1)
      on conflict (day, kind, title_key) do update
        set plays = public.analytics_title_daily.plays + 1,
            title = excluded.title,
            tmdb_id = coalesce(excluded.tmdb_id, public.analytics_title_daily.tmdb_id),
            panel_item_id = coalesce(excluded.panel_item_id, public.analytics_title_daily.panel_item_id);
    end if;
    v_n := v_n + 1;
  end loop;
  return v_n;
end;
$$;
revoke all on function public.record_analytics_events(text, text, text, jsonb) from public;
grant execute on function public.record_analytics_events(text, text, text, jsonb) to anon, authenticated;
