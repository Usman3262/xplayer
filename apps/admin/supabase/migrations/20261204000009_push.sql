-- 8.8 Push notifications (Firebase Cloud Messaging).
--
--   push_tokens     one FCM token per app install (guests too). Written only by the
--                   RPC push_register; nobody reads it except the sender (service role).
--   push_campaigns  what the admin sends: text, optional in-app link / image, targeting
--                   (platforms, countries, signed-in / guests, one user), now or later.
--   Edge Function `push-send` (Firebase service account in the secret
--   FCM_SERVICE_ACCOUNT) claims due campaigns and sends; pg_cron wakes it each minute
--   only when something is due. Tokens unused for 270 days are removed (FCM advice).
--
-- Admin: Notifications module (notifications.read / notifications.write).
-- App setting push.enabled (off → apps stop registering and drop their token).

insert into public.app_settings (key, category, value_type, value, default_value, validation, description) values
  ('push.enabled', 'app', 'bool', 'true', 'true', '{}',
   'Apps register for push notifications (Firebase). Off = no new tokens, apps drop theirs')
on conflict (key) do nothing;

-- ── Tokens
create table public.push_tokens (
  device_id    text primary key check (device_id ~ '^[a-z0-9]{8,64}$'),
  token        text not null unique check (char_length(token) between 20 and 4096),
  user_id      uuid references auth.users (id) on delete set null,
  platform     text not null check (platform in ('android', 'ios', 'android_tv')),
  locale       text check (locale ~ '^[a-z]{2,3}$'),
  country      text check (country ~ '^[A-Z]{2}$'),
  app_version  text check (char_length(app_version) <= 40),
  last_seen_at timestamptz not null default now(),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
alter table public.push_tokens enable row level security; -- no policies: RPC / service role only
create index push_tokens_user_idx on public.push_tokens (user_id) where user_id is not null;
create index push_tokens_seen_idx on public.push_tokens (last_seen_at);
create trigger push_tokens_updated_at before update on public.push_tokens
  for each row execute function public.set_updated_at();

-- Register / refresh this install's token. Guests call it with the anon key; a
-- signed-in call links the token to the account (sign-out → called again → unlinked).
create or replace function public.push_register(
  p_device text, p_token text, p_platform text,
  p_locale text default null, p_country text default null, p_app text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  did text := lower(coalesce(p_device, ''));
begin
  if did !~ '^[a-z0-9]{8,64}$' then raise exception 'bad device id' using errcode = '22023'; end if;
  if char_length(coalesce(p_token, '')) not between 20 and 4096 then
    raise exception 'bad token' using errcode = '22023';
  end if;
  -- A token that moved to another install (restore from backup) belongs to the new one.
  delete from public.push_tokens where token = p_token and device_id <> did;
  insert into public.push_tokens as t (device_id, token, user_id, platform, locale, country, app_version)
  values (did, p_token, (select auth.uid()),
          case when p_platform in ('android', 'ios', 'android_tv') then p_platform else 'android' end,
          case when lower(p_locale) ~ '^[a-z]{2,3}$' then lower(p_locale) end,
          case when upper(p_country) ~ '^[A-Z]{2}$' then upper(p_country) end,
          left(p_app, 40))
  on conflict (device_id) do update set
    token = excluded.token, user_id = excluded.user_id, platform = excluded.platform,
    locale = excluded.locale, country = excluded.country, app_version = excluded.app_version,
    last_seen_at = now();
end;
$$;

create or replace function public.push_unregister(p_device text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.push_tokens
   where device_id = lower(coalesce(p_device, ''))
     and (user_id is null or user_id = (select auth.uid()));
end;
$$;

revoke all on function public.push_register(text, text, text, text, text, text) from public;
revoke all on function public.push_unregister(text) from public;
grant execute on function public.push_register(text, text, text, text, text, text) to anon, authenticated;
grant execute on function public.push_unregister(text) to anon, authenticated;

-- ── Campaigns
create table public.push_campaigns (
  id            uuid primary key default gen_random_uuid(),
  title         text not null check (char_length(btrim(title)) between 1 and 80),
  body          text not null check (char_length(btrim(body)) between 1 and 300),
  link          text check (link ~ '^/[A-Za-z0-9/_?=&.%-]{0,200}$' or link ~ '^https://[^\s]{4,500}$'),
  image_url     text check (image_url ~ '^https://[^\s]{4,500}$'),
  platforms     text[] check (platforms <@ array['android', 'ios', 'android_tv']),
  countries     text[] check (array_length(countries, 1) is null or array_length(countries, 1) <= 50),
  audience      text not null default 'all' check (audience in ('all', 'signed_in', 'guests')),
  user_id       uuid references auth.users (id) on delete cascade,
  status        text not null default 'scheduled' check (status in ('scheduled', 'sending', 'sent', 'failed', 'cancelled')),
  send_at       timestamptz not null default now(),
  started_at    timestamptz,
  finished_at   timestamptz,
  targeted      int not null default 0,
  sent_count    int not null default 0,
  failed_count  int not null default 0,
  removed_count int not null default 0,
  error         text check (char_length(error) <= 500),
  created_by    uuid references auth.users (id) on delete set null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
alter table public.push_campaigns enable row level security;
create policy push_campaigns_admin_select on public.push_campaigns
  for select to authenticated using ((select public.has_permission('notifications.read')));
create index push_campaigns_due_idx on public.push_campaigns (send_at) where status = 'scheduled';
create index push_campaigns_created_idx on public.push_campaigns (created_at desc);
create trigger push_campaigns_updated_at before update on public.push_campaigns
  for each row execute function public.set_updated_at();

-- Who a campaign reaches (shared by the estimate and the sender).
create or replace function public._push_matches(
  t public.push_tokens, p_platforms text[], p_countries text[], p_audience text, p_user uuid)
returns boolean
language sql
stable
set search_path = ''
as $$
  select (p_platforms is null or cardinality(p_platforms) = 0 or t.platform = any (p_platforms))
     and (p_countries is null or cardinality(p_countries) = 0 or t.country = any (p_countries))
     and (p_user is null or t.user_id = p_user)
     and case p_audience when 'signed_in' then t.user_id is not null
                         when 'guests' then t.user_id is null else true end
     and t.last_seen_at > now() - interval '270 days';
$$;

create or replace function public._push_user_by_email(p_email text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select id from auth.users where lower(email) = lower(btrim(p_email)) limit 1;
$$;
revoke all on function public._push_user_by_email(text) from public, anon, authenticated;

create or replace function public.admin_push_estimate(
  p_platforms text[] default null, p_countries text[] default null,
  p_audience text default 'all', p_user_email text default null)
returns int
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  uid uuid;
begin
  if not public.has_permission('notifications.read') then raise exception 'not allowed' using errcode = '42501'; end if;
  if nullif(btrim(coalesce(p_user_email, '')), '') is not null then
    uid := public._push_user_by_email(p_user_email);
    if uid is null then return 0; end if;
  end if;
  return (select count(*) from public.push_tokens t
           where public._push_matches(t, p_platforms, p_countries, coalesce(p_audience, 'all'), uid));
end;
$$;

create or replace function public.admin_push_create(
  p_title text, p_body text, p_link text default null, p_image_url text default null,
  p_platforms text[] default null, p_countries text[] default null,
  p_audience text default 'all', p_user_email text default null, p_send_at timestamptz default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid;
  cid uuid;
begin
  if not public.has_permission('notifications.write') then raise exception 'not allowed' using errcode = '42501'; end if;
  if nullif(btrim(coalesce(p_user_email, '')), '') is not null then
    uid := public._push_user_by_email(p_user_email);
    if uid is null then raise exception 'user_not_found' using errcode = 'P0002'; end if;
  end if;
  if p_send_at is not null and p_send_at > now() + interval '90 days' then
    raise exception 'send_at too far' using errcode = '22023';
  end if;
  insert into public.push_campaigns (title, body, link, image_url, platforms, countries, audience, user_id, send_at, created_by)
  values (btrim(p_title), btrim(p_body), nullif(btrim(coalesce(p_link, '')), ''), nullif(btrim(coalesce(p_image_url, '')), ''),
          nullif(p_platforms, '{}'), nullif(array(select upper(c) from unnest(p_countries) c), '{}'),
          coalesce(p_audience, 'all'), uid, greatest(coalesce(p_send_at, now()), now()), (select auth.uid()))
  returning id into cid;
  perform public.log_audit('push.create', 'push_campaigns', cid::text, null,
    jsonb_build_object('title', btrim(p_title), 'audience', coalesce(p_audience, 'all'), 'send_at', coalesce(p_send_at, now())), null);
  return cid;
end;
$$;

create or replace function public.admin_push_cancel(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.has_permission('notifications.write') then raise exception 'not allowed' using errcode = '42501'; end if;
  update public.push_campaigns set status = 'cancelled', finished_at = now()
   where id = p_id and status = 'scheduled';
  if not found then raise exception 'not_scheduled' using errcode = 'P0002'; end if;
  perform public.log_audit('push.cancel', 'push_campaigns', p_id::text, null, jsonb_build_object('status', 'cancelled'), null);
end;
$$;

revoke all on function public.admin_push_estimate(text[], text[], text, text) from public, anon;
revoke all on function public.admin_push_create(text, text, text, text, text[], text[], text, text, timestamptz) from public, anon;
revoke all on function public.admin_push_cancel(uuid) from public, anon;
grant execute on function public.admin_push_estimate(text[], text[], text, text) to authenticated;
grant execute on function public.admin_push_create(text, text, text, text, text[], text[], text, text, timestamptz) to authenticated;
grant execute on function public.admin_push_cancel(uuid) to authenticated;

-- ── Sender helpers (service role only: the Edge Function)
-- Claims due campaigns (or one given id that is still scheduled) → status sending.
create or replace function public.push_claim(p_id uuid default null)
returns setof public.push_campaigns
language plpgsql
security definer
set search_path = ''
as $$
begin
  return query
  update public.push_campaigns c set status = 'sending', started_at = now()
   where c.id in (
     select id from public.push_campaigns
      where status = 'scheduled' and (case when p_id is null then send_at <= now() else id = p_id end)
      order by send_at limit 5
      for update skip locked)
  returning c.*;
end;
$$;

-- Tokens of a campaign, keyset by device_id.
create or replace function public.push_targets(p_campaign uuid, p_after text default '', p_limit int default 500)
returns table (device_id text, token text, platform text)
language sql
stable
security definer
set search_path = ''
as $$
  select t.device_id, t.token, t.platform
    from public.push_tokens t, public.push_campaigns c
   where c.id = p_campaign
     and t.device_id > coalesce(p_after, '')
     and public._push_matches(t, c.platforms, c.countries, c.audience, c.user_id)
   order by t.device_id
   limit least(greatest(coalesce(p_limit, 500), 1), 1000);
$$;

create or replace function public.push_finish(
  p_campaign uuid, p_targeted int, p_sent int, p_failed int, p_dead_tokens text[], p_error text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  removed int := 0;
begin
  if cardinality(p_dead_tokens) > 0 then
    delete from public.push_tokens where token = any (p_dead_tokens);
    get diagnostics removed = row_count;
  end if;
  update public.push_campaigns set
    status = case when p_error is not null and p_sent = 0 then 'failed' else 'sent' end,
    finished_at = now(), targeted = p_targeted, sent_count = p_sent, failed_count = p_failed,
    removed_count = removed, error = left(p_error, 500)
   where id = p_campaign;
end;
$$;

revoke all on function public.push_claim(uuid) from public, anon, authenticated;
revoke all on function public.push_targets(uuid, text, int) from public, anon, authenticated;
revoke all on function public.push_finish(uuid, int, int, int, text[], text) from public, anon, authenticated;
revoke all on function public._push_matches(public.push_tokens, text[], text[], text, uuid) from public, anon, authenticated;

-- Admin pages refresh live (same as the other admin tables).
alter publication supabase_realtime add table public.push_campaigns;

-- ── Cron: wake the sender only when something is due; daily token cleanup.
-- Needs two Vault secrets (set once, never in git): push_send_url (the function URL)
-- and push_cron_secret (same value as the function secret PUSH_CRON_SECRET).
create extension if not exists pg_net with schema extensions;
create extension if not exists pg_cron;

create or replace function public._push_cron_tick()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  url text;
  secret text;
begin
  if not exists (select 1 from public.push_campaigns where status = 'scheduled' and send_at <= now()) then
    return;
  end if;
  select decrypted_secret into url from vault.decrypted_secrets where name = 'push_send_url';
  select decrypted_secret into secret from vault.decrypted_secrets where name = 'push_cron_secret';
  if url is null or secret is null then
    raise warning 'push cron: vault secrets push_send_url / push_cron_secret missing';
    return;
  end if;
  perform net.http_post(url := url, body := '{}'::jsonb,
    headers := jsonb_build_object('content-type', 'application/json', 'x-cron-secret', secret),
    timeout_milliseconds := 5000);
end;
$$;
revoke all on function public._push_cron_tick() from public, anon, authenticated;

create or replace function public._push_cleanup()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.push_tokens where last_seen_at < now() - interval '270 days';
  delete from public.push_campaigns where created_at < now() - interval '1 year';
  -- A sender that died mid-way: mark it failed after 30 minutes (the admin can send again).
  update public.push_campaigns set status = 'failed', finished_at = now(), error = 'sender stopped'
   where status = 'sending' and started_at < now() - interval '30 minutes';
$$;
revoke all on function public._push_cleanup() from public, anon, authenticated;

select cron.schedule('push-due', '* * * * *', 'select public._push_cron_tick()');
select cron.schedule('push-cleanup', '17 3 * * *', 'select public._push_cleanup()');
