-- 10.3 Provider health. Daily counts per panel host from scrubbed app logs.
-- Host names only: no credentials, paths or stream URLs.

create table public.provider_health_daily (
  day           date not null,
  host          text not null check (char_length(host) between 1 and 253 and host !~ '[/@[:space:]]'),
  requests      bigint not null default 0 check (requests >= 0),
  ok            bigint not null default 0 check (ok >= 0),
  errors        bigint not null default 0 check (errors >= 0),
  timeouts      bigint not null default 0 check (timeouts >= 0),
  rate_limited  bigint not null default 0 check (rate_limited >= 0),
  primary key (day, host)
);
comment on table public.provider_health_daily is '10.3 daily panel-host health from app logs. Host only.';
create index provider_health_daily_day_idx on public.provider_health_daily (day desc);
create index if not exists app_logs_tag_logged_idx on public.app_logs (tag, logged_at desc);

alter table public.provider_health_daily enable row level security;
revoke all on public.provider_health_daily from anon, authenticated;
grant select on public.provider_health_daily to authenticated;
create policy provider_health_daily_admin on public.provider_health_daily
  for select to authenticated using ((select public.has_permission('providers.read')));

create or replace function public._provider_host_from_log(p_message text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(lower(coalesce(
    substring(coalesce(p_message, '') from 'https?://(?:[^/@[:space:]]+@)?([^/:?[:space:]]+)'),
    substring(coalesce(p_message, '') from '^([A-Za-z0-9.-]+\.[A-Za-z0-9.-]+)')
  )), '');
$$;
revoke all on function public._provider_host_from_log(text) from public, anon, authenticated;

create or replace function public._provider_log_kind(p_message text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when p_message ~* 'TIMEOUT' then 'timeout'
    when p_message ~* 'HTTP 429|answered HTTP 429' then 'rate_limited'
    when p_message ~* 'NETWORK ERROR|FAILED|CRASHED|HTTP 4[0-9][0-9]|HTTP 5[0-9][0-9]' then 'error'
    when p_message ~* 'HTTP 2[0-9][0-9]|OK in' then 'ok'
    else 'other'
  end;
$$;
revoke all on function public._provider_log_kind(text) from public, anon, authenticated;

create or replace function public._provider_health_rollup(p_day date)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.provider_health_daily where day = p_day;
  insert into public.provider_health_daily (day, host, requests, ok, errors, timeouts, rate_limited)
  select p_day,
         h.host,
         count(*) filter (where h.kind <> 'other'),
         count(*) filter (where h.kind = 'ok'),
         count(*) filter (where h.kind = 'error'),
         count(*) filter (where h.kind = 'timeout'),
         count(*) filter (where h.kind = 'rate_limited')
    from (
      select public._provider_host_from_log(l.message) as host,
             public._provider_log_kind(l.message) as kind
        from public.app_logs l
       where l.tag = 'PANEL'
         and (l.logged_at at time zone 'utc')::date = p_day
    ) h
   where h.host is not null
     and h.host !~ '[/@[:space:]]'
     and char_length(h.host) between 1 and 253
   group by h.host;
end;
$$;
revoke all on function public._provider_health_rollup(date) from public, anon, authenticated;

create or replace function public._provider_health_maintenance()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public._provider_health_rollup(((now() at time zone 'utc')::date));
  perform public._provider_health_rollup(((now() at time zone 'utc')::date - 1));
  delete from public.provider_health_daily
   where day < ((now() at time zone 'utc')::date - 90);
end;
$$;
revoke all on function public._provider_health_maintenance() from public, anon, authenticated;

create extension if not exists pg_cron;
select cron.schedule('provider-health-rollup', '17 * * * *', 'select public._provider_health_maintenance()');

create or replace function public.admin_provider_health(p_days int default 7)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_days int := least(greatest(coalesce(p_days, 7), 1), 30);
  v_from date := ((now() at time zone 'utc')::date - (v_days - 1));
  v_hosts jsonb;
  v_daily jsonb;
begin
  if not public.has_permission('providers.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  perform public._provider_health_rollup(((now() at time zone 'utc')::date));
  select coalesce(jsonb_agg(x.row order by x.errors desc, x.timeouts desc, x.rate_limited desc, x.host), '[]'::jsonb)
    into v_hosts
    from (
      select d.host,
             sum(d.requests) as requests,
             sum(d.ok) as ok,
             sum(d.errors) as errors,
             sum(d.timeouts) as timeouts,
             sum(d.rate_limited) as rate_limited,
             jsonb_build_object(
               'host', d.host,
               'requests', sum(d.requests),
               'ok', sum(d.ok),
               'errors', sum(d.errors),
               'timeouts', sum(d.timeouts),
               'rate_limited', sum(d.rate_limited)
             ) as row
        from public.provider_health_daily d
       where d.day >= v_from
       group by d.host
    ) x;
  select coalesce(jsonb_agg(jsonb_build_object(
           'day', s.day,
           'requests', s.requests,
           'errors', s.errors,
           'timeouts', s.timeouts,
           'rate_limited', s.rate_limited
         ) order by s.day), '[]'::jsonb)
    into v_daily
    from (
      select d.day,
             sum(d.requests) as requests,
             sum(d.errors) as errors,
             sum(d.timeouts) as timeouts,
             sum(d.rate_limited) as rate_limited
        from public.provider_health_daily d
       where d.day >= v_from
       group by d.day
    ) s;
  return jsonb_build_object('days', v_days, 'hosts', v_hosts, 'daily', v_daily);
end;
$$;
revoke all on function public.admin_provider_health(int) from public, anon;
grant execute on function public.admin_provider_health(int) to authenticated;

create or replace function public.admin_health_overview()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_logs_on boolean;
  v_keep int;
begin
  if not public.has_permission('settings.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select coalesce((value)::text::boolean, true) into v_logs_on
    from public.app_settings where key = 'diagnostics.remote_logs';
  select coalesce((value)::text::int, 7) into v_keep
    from public.app_settings where key = 'diagnostics.log_retention_days';
  return jsonb_build_object(
    'db_ok', true,
    'remote_logs_on', coalesce(v_logs_on, true),
    'log_retention_days', coalesce(v_keep, 7),
    'log_lines_24h', (select count(*) from public.app_logs where created_at > now() - interval '24 hours'),
    'log_lines_7d', (select count(*) from public.app_logs where created_at > now() - interval '7 days'),
    'error_lines_24h', (select count(*) from public.app_logs where tag = 'ERR' and created_at > now() - interval '24 hours'),
    'panel_lines_24h', (select count(*) from public.app_logs where tag = 'PANEL' and created_at > now() - interval '24 hours')
  );
end;
$$;
revoke all on function public.admin_health_overview() from public, anon;
grant execute on function public.admin_health_overview() to authenticated;
