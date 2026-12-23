-- 9.1 Plans & entitlements. Clients never write these tables.
-- A signed-in account with no grant (or an expired/revoked one) uses the default plan.
-- Plan features can only turn a flag OFF; admin flags and user/country overrides stay in charge otherwise.
-- Guests are unchanged (no account → config flags only).
-- Until payments (9.2), only an admin grant writes user_entitlements.

-- ── Plans
create table public.plans (
  id             uuid primary key default gen_random_uuid(),
  key            text not null unique check (key ~ '^[a-z][a-z0-9_]{0,39}$'),
  name           text not null check (char_length(btrim(name)) between 1 and 60),
  description    text not null default '' check (char_length(description) <= 300),
  price_label    text not null default '' check (char_length(price_label) <= 40),
  duration_days  int check (duration_days is null or duration_days between 1 and 3650),
  max_devices    int not null default 5 check (max_devices between 1 and 50),
  max_profiles   int not null default 5 check (max_profiles between 1 and 10),
  max_panels     int not null default 5 check (max_panels between 1 and 50),
  features       jsonb not null default '{}'::jsonb,
  is_default     boolean not null default false,
  is_visible     boolean not null default true,
  is_active      boolean not null default true,
  sort_order     int not null default 0,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  check (jsonb_typeof(features) = 'object')
);
comment on table public.plans is 'Subscription plans (9.1). features: flag key → false turns that feature off for the plan.';
create unique index plans_one_default on public.plans (is_default) where is_default;
create trigger plans_set_updated_at before update on public.plans
  for each row execute function public.set_updated_at();

alter table public.plans enable row level security;
create policy plans_admin_select on public.plans
  for select to authenticated using (public.has_permission('subscriptions.read'));
grant select on public.plans to authenticated;

-- ── Current grant (one row per user; missing row = default plan)
create table public.user_entitlements (
  user_id     uuid primary key references auth.users (id) on delete cascade,
  plan_id     uuid not null references public.plans (id),
  status      text not null default 'active' check (status in ('active', 'revoked')),
  starts_at   timestamptz not null default now(),
  ends_at     timestamptz,
  granted_by  uuid references auth.users (id) on delete set null,
  note        text check (note is null or char_length(note) <= 500),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  check (ends_at is null or ends_at > starts_at)
);
comment on table public.user_entitlements is 'Current plan grant per account. Written only by admin RPCs.';
create index user_entitlements_plan_idx on public.user_entitlements (plan_id);
create index user_entitlements_ends_idx on public.user_entitlements (ends_at) where ends_at is not null;
create trigger user_entitlements_set_updated_at before update on public.user_entitlements
  for each row execute function public.set_updated_at();

alter table public.user_entitlements enable row level security;
create policy user_entitlements_own_or_admin on public.user_entitlements
  for select to authenticated
  using (user_id = (select auth.uid()) or public.has_permission('subscriptions.read'));
grant select on public.user_entitlements to authenticated;

-- ── History
create table public.entitlement_events (
  id          bigint generated always as identity primary key,
  user_id     uuid not null references auth.users (id) on delete cascade,
  plan_id     uuid references public.plans (id) on delete set null,
  action      text not null check (action in ('grant', 'extend', 'revoke')),
  actor_id    uuid references auth.users (id) on delete set null,
  before      jsonb,
  after       jsonb,
  note        text,
  created_at  timestamptz not null default now()
);
comment on table public.entitlement_events is 'Grant / extend / revoke history (9.1).';
create index entitlement_events_user_idx on public.entitlement_events (user_id, created_at desc);
alter table public.entitlement_events enable row level security;
create policy entitlement_events_admin_select on public.entitlement_events
  for select to authenticated using (public.has_permission('subscriptions.read'));
grant select on public.entitlement_events to authenticated;

-- Seed: free matches today's global limits so existing accounts keep working.
-- Paid plans use the spec example limits; features stay empty (inherit flags) until you turn some off.
insert into public.plans (key, name, description, price_label, duration_days, max_devices, max_profiles, max_panels, is_default, sort_order) values
  ('free',    'Free',    'Default plan for every account until a paid plan is granted.', '',        null, 5, 5, 5, true,  10),
  ('basic',   'Basic',   'Example paid plan. Edit the limits and features any time.',     '',        30,   2, 1, 2, false, 20),
  ('premium', 'Premium', 'Example paid plan. Edit the limits and features any time.',     '',        30,   3, 3, 5, false, 30),
  ('vip',     'VIP',     'Example paid plan. Edit the limits and features any time.',     '',        365,  5, 5, 10, false, 40);

-- ── Resolve the plan in force for a user
create or replace function public._plan_for(p_user uuid)
returns public.plans
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  rec public.plans;
begin
  select p.* into rec
    from public.user_entitlements e
    join public.plans p on p.id = e.plan_id
   where e.user_id = p_user
     and e.status = 'active'
     and p.is_active
     and (e.ends_at is null or e.ends_at > now());
  if rec.id is null then
    select * into rec from public.plans where is_default and is_active limit 1;
  end if;
  if rec.id is null then
    raise exception 'no default plan' using errcode = 'P0001';
  end if;
  return rec;
end;
$$;
revoke all on function public._plan_for(uuid) from public, anon, authenticated;

create or replace function public._entitlement_json(p_user uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  pl public.plans;
  ent public.user_entitlements;
begin
  pl := public._plan_for(p_user);
  select * into ent from public.user_entitlements where user_id = p_user;
  return jsonb_build_object(
    'plan_id', pl.id,
    'plan_key', pl.key,
    'plan_name', pl.name,
    'description', pl.description,
    'price_label', pl.price_label,
    'max_devices', pl.max_devices,
    'max_profiles', pl.max_profiles,
    'max_panels', pl.max_panels,
    'features', pl.features,
    'status', case
      when ent.user_id is null then 'default'
      when ent.status = 'revoked' then 'revoked'
      when ent.ends_at is not null and ent.ends_at <= now() then 'expired'
      else 'active' end,
    'starts_at', ent.starts_at,
    'ends_at', ent.ends_at,
    'granted', ent.user_id is not null and ent.status = 'active'
               and (ent.ends_at is null or ent.ends_at > now())
  );
end;
$$;
revoke all on function public._entitlement_json(uuid) from public, anon, authenticated;

-- App: current plan, limits and feature restrictions for the signed-in account.
create or replace function public.get_my_entitlements()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  return public._entitlement_json(uid);
end;
$$;
revoke all on function public.get_my_entitlements() from public, anon;
grant execute on function public.get_my_entitlements() to authenticated;

-- Profile limit follows the plan of the signed-in account.
create or replace function public._max_profiles()
returns int
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  fallback int;
begin
  select coalesce((select (value #>> '{}')::int from public.app_settings where key = 'account.max_profiles'), 5)
    into fallback;
  if uid is null then return fallback; end if;
  return (public._plan_for(uid)).max_profiles;
end;
$$;

-- Device check-in: a NEW (or re-activated) device is refused when the plan is full.
-- Devices already on the account keep working if the plan is later lowered.
create or replace function public.device_checkin(p_device jsonb, p_signed_in boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  did text := lower(coalesce(p_device->>'id', ''));
  was_revoked timestamptz;
  exists_row boolean;
  active_n int;
  lim int;
begin
  if uid is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if did !~ '^[a-z0-9]{8,64}$' then
    raise exception 'bad device id' using errcode = '22023';
  end if;
  select revoked_at, true into was_revoked, exists_row
    from public.user_devices where user_id = uid and device_id = did;
  if was_revoked is not null and not p_signed_in then
    return jsonb_build_object('revoked', true);
  end if;

  -- New install, or signing in again after a remote sign-out: count against the plan.
  if exists_row is not true or (was_revoked is not null and p_signed_in) then
    perform pg_advisory_xact_lock(hashtext('user_devices:' || uid::text));
    select count(*) into active_n from public.user_devices
     where user_id = uid and revoked_at is null and device_id <> did;
    lim := (public._plan_for(uid)).max_devices;
    if active_n >= lim then
      raise exception 'device_limit' using errcode = 'P0001', hint = lim::text;
    end if;
  end if;

  insert into public.user_devices as d (user_id, device_id, name, platform, model, os_version, app_version, panel_kind)
  values (uid, did,
          left(nullif(p_device->>'name', ''), 80),
          case when p_device->>'platform' in ('android', 'ios', 'android_tv', 'web') then p_device->>'platform' else 'other' end,
          left(p_device->>'model', 120), left(p_device->>'os', 60), left(p_device->>'app', 40),
          case when p_device->>'panel' in ('xtream', 'm3u', 'stalker') then p_device->>'panel' end)
  on conflict (user_id, device_id) do update set
    model = excluded.model, os_version = excluded.os_version, app_version = excluded.app_version,
    panel_kind = coalesce(excluded.panel_kind, d.panel_kind), platform = excluded.platform,
    last_seen_at = now(), revoked_at = null, revoked_by = null;
  return jsonb_build_object('revoked', false);
end;
$$;

-- Signed-in users: plan features that are false turn those flags off.
-- Plan-targeted feature_overrides (target_type = 'plan') apply after country, before user.
create or replace function public.get_app_config(
  p_platform text,
  p_app_version text default null,
  p_known_version bigint default null,
  p_country text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  cv public.config_versions;
  snap jsonb;
  now_ts timestamptz := now();
  uid uuid := (select auth.uid());
  signed_in boolean := false;
  v_country text := upper(left(nullif(trim(p_country), ''), 2));
  flags jsonb := '{}'::jsonb;
  f jsonb;
  on_ boolean;
  ov record;
  has_schedule boolean := false;
  home jsonb;
  plan_key text;
  feat jsonb;
  k text;
begin
  if p_platform not in ('android', 'ios', 'tv') then
    raise exception 'unknown platform' using errcode = '22023';
  end if;

  select * into cv from public.config_versions order by version desc limit 1;
  if cv.version is null then
    return jsonb_build_object('version', 0, 'unchanged', false);
  end if;
  snap := cv.snapshot;

  if uid is not null then
    select coalesce(p.country, v_country), not p.is_guest
      into v_country, signed_in
      from public.profiles p where p.id = uid;
  end if;

  has_schedule :=
       exists (select 1 from jsonb_array_elements(snap -> 'flags') x
               where x ->> 'from' is not null or x ->> 'to' is not null)
    or jsonb_array_length(snap -> 'maintenance') > 0
    or exists (select 1 from jsonb_array_elements(snap -> 'home' -> 'sections') x
               where x ->> 'from' is not null or x ->> 'to' is not null
                  or x -> 'countries' <> 'null'::jsonb or (x ->> 'login')::boolean)
    or exists (select 1 from jsonb_array_elements(snap -> 'home' -> 'banners') x
               where x ->> 'from' is not null or x ->> 'to' is not null
                  or x -> 'countries' <> 'null'::jsonb or (x ->> 'login')::boolean);

  if p_known_version = cv.version and not has_schedule and uid is null then
    return jsonb_build_object('version', cv.version, 'unchanged', true);
  end if;

  for f in select * from jsonb_array_elements(snap -> 'flags') loop
    on_ := (f ->> 'enabled')::boolean
      and (f -> 'platforms' = 'null'::jsonb or (f -> 'platforms') ? p_platform)
      and (f ->> 'min' is null or p_app_version is null
           or public.version_cmp(p_app_version, f ->> 'min') >= 0)
      and (f ->> 'max' is null or p_app_version is null
           or public.version_cmp(p_app_version, f ->> 'max') <= 0)
      and (f ->> 'from' is null or (f ->> 'from')::timestamptz <= now_ts)
      and (f ->> 'to' is null or (f ->> 'to')::timestamptz > now_ts);
    flags := flags || jsonb_build_object(f ->> 'key', on_);
  end loop;

  if uid is not null then
    plan_key := (public._plan_for(uid)).key;
    for ov in
      select o.flag_key, o.enabled
      from public.feature_overrides o
      where ((o.target_type = 'country' and o.target_value = v_country)
          or (o.target_type = 'plan' and o.target_value = plan_key)
          or (o.target_type = 'user' and o.target_value = uid::text))
        and (o.starts_at is null or o.starts_at <= now_ts)
        and (o.ends_at is null or o.ends_at > now_ts)
        and flags ? o.flag_key
      order by case o.target_type when 'country' then 1 when 'plan' then 2 else 3 end
    loop
      flags := flags || jsonb_build_object(ov.flag_key, ov.enabled);
    end loop;

    feat := (public._plan_for(uid)).features;
    for k in select jsonb_object_keys(feat) loop
      if flags ? k and (feat ->> k) = 'false' then
        flags := flags || jsonb_build_object(k, false);
      end if;
    end loop;
  end if;

  home := jsonb_build_object(
    'sections', coalesce((
      select jsonb_agg(x - 'platforms' - 'countries' - 'from' - 'to')
      from jsonb_array_elements(snap -> 'home' -> 'sections') x
      where public.config_item_visible(x, p_platform, v_country, signed_in, now_ts)), '[]'::jsonb),
    'banners', coalesce((
      select jsonb_agg(x - 'platforms' - 'countries' - 'from' - 'to')
      from jsonb_array_elements(snap -> 'home' -> 'banners') x
      where public.config_item_visible(x, p_platform, v_country, signed_in, now_ts)), '[]'::jsonb),
    'top10', coalesce((
      select jsonb_agg(x)
      from jsonb_array_elements(snap -> 'home' -> 'top10') x
      where x ->> 'country' is null or x ->> 'country' = v_country), '[]'::jsonb)
  );

  return jsonb_build_object(
    'version', cv.version,
    'unchanged', false,
    'published_at', cv.published_at,
    'settings', snap -> 'settings',
    'flags', flags,
    'version_policy', coalesce(snap -> 'versions' -> p_platform, 'null'::jsonb),
    'maintenance', coalesce((
      select x from jsonb_array_elements(snap -> 'maintenance') x
      where (x -> 'platforms' = 'null'::jsonb or (x -> 'platforms') ? p_platform)
        and (x ->> 'from')::timestamptz <= now_ts
        and (x ->> 'to')::timestamptz > now_ts
      limit 1), 'null'::jsonb),
    'onboarding', coalesce((
      select jsonb_agg(x) from jsonb_array_elements(snap -> 'onboarding') x
      where x -> 'platforms' = 'null'::jsonb or (x -> 'platforms') ? p_platform),
      '[]'::jsonb),
    'theme', snap -> 'theme',
    'home', home
  );
end;
$$;

-- Export includes the plan (no payment data).
create or replace function public.account_export()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  return jsonb_build_object(
    'exported_at', now(),
    'account', (
      select jsonb_build_object(
        'id', u.id, 'email', u.email, 'created_at', u.created_at, 'last_sign_in_at', u.last_sign_in_at,
        'display_name', p.display_name, 'locale', p.locale, 'country', p.country, 'status', p.status)
      from auth.users u left join public.profiles p on p.id = u.id
      where u.id = uid),
    'kids_pin_set', exists (select 1 from public.account_parental_pins where user_id = uid and pin_hash is not null),
    'plan', public._entitlement_json(uid),
    'profiles', coalesce((
      select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'avatar', avatar, 'main', is_main,
                                          'kids', is_kids, 'locked', pin_locked, 'created_at', created_at)
                       order by is_main desc, sort_order, created_at)
      from public.account_profiles where user_id = uid), '[]'::jsonb),
    'library', coalesce((
      select jsonb_agg(jsonb_build_object(
               'profile', nullif(profile_key, ''), 'panel', panel_key, 'id', item_id, 'kind', kind,
               'title', title, 'my_list', in_my_list, 'rating', rating, 'progress', progress,
               'position_sec', position_sec, 'duration_sec', duration_sec, 'changed_at', changed_at)
             order by changed_at desc)
      from public.user_library where user_id = uid), '[]'::jsonb),
    'devices', coalesce((
      select jsonb_agg(to_jsonb(d) - 'user_id' - 'revoked_by' order by d.last_seen_at desc)
      from public.user_devices d where d.user_id = uid), '[]'::jsonb)
  );
end;
$$;

-- Live: plan change → the app refreshes entitlements + config.
drop trigger if exists live_user_entitlements_ins on public.user_entitlements;
drop trigger if exists live_user_entitlements_upd on public.user_entitlements;
drop trigger if exists live_user_entitlements_del on public.user_entitlements;
create trigger live_user_entitlements_ins after insert on public.user_entitlements
  referencing new table as changed for each statement
  execute function public._live_user_changed('entitlements');
create trigger live_user_entitlements_upd after update on public.user_entitlements
  referencing new table as changed for each statement
  execute function public._live_user_changed('entitlements');
create trigger live_user_entitlements_del after delete on public.user_entitlements
  referencing old table as changed for each statement
  execute function public._live_user_changed('entitlements');

-- ── Admin RPCs
create or replace function public.admin_list_plans()
returns setof public.plans
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.has_permission('subscriptions.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return query select * from public.plans order by sort_order, name;
end;
$$;

create or replace function public._clean_plan_features(p jsonb)
returns jsonb
language plpgsql
stable
set search_path = ''
as $$
declare
  out jsonb := '{}'::jsonb;
  k text;
  v jsonb;
begin
  if p is null or jsonb_typeof(p) <> 'object' then
    raise exception 'features must be an object' using errcode = '22023';
  end if;
  for k, v in select * from jsonb_each(p) loop
    if k !~ '^[a-z_]+$' then
      raise exception 'bad feature key' using errcode = '22023';
    end if;
    if not exists (select 1 from public.feature_flags f where f.key = k) then
      raise exception 'unknown feature %', k using errcode = '22023';
    end if;
    if v = 'false'::jsonb then
      out := out || jsonb_build_object(k, false);
    elsif v <> 'true'::jsonb and v <> 'null'::jsonb then
      raise exception 'feature values are true or false' using errcode = '22023';
    end if;
  end loop;
  return out;
end;
$$;
revoke all on function public._clean_plan_features(jsonb) from public, anon, authenticated;

create or replace function public.admin_save_plan(
  p_id uuid,
  p_key text,
  p_name text,
  p_description text,
  p_price_label text,
  p_duration_days int,
  p_max_devices int,
  p_max_profiles int,
  p_max_panels int,
  p_features jsonb,
  p_is_default boolean,
  p_is_visible boolean,
  p_is_active boolean,
  p_sort_order int
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_id uuid;
  before jsonb;
  feat jsonb;
begin
  if not public.has_permission('subscriptions.write') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  feat := public._clean_plan_features(coalesce(p_features, '{}'::jsonb));
  -- Unique default: clear the old one before writing the new one.
  if coalesce(p_is_default, false) then
    update public.plans set is_default = false where is_default and (p_id is null or id <> p_id);
  end if;
  if p_id is null then
    insert into public.plans (key, name, description, price_label, duration_days, max_devices, max_profiles, max_panels,
                              features, is_default, is_visible, is_active, sort_order)
    values (lower(btrim(p_key)), btrim(p_name), coalesce(p_description, ''), coalesce(p_price_label, ''),
            p_duration_days, p_max_devices, p_max_profiles, p_max_panels, feat,
            coalesce(p_is_default, false), coalesce(p_is_visible, true), coalesce(p_is_active, true),
            coalesce(p_sort_order, 0))
    returning id into new_id;
  else
    select to_jsonb(p) into before from public.plans p where p.id = p_id;
    if before is null then raise exception 'plan not found' using errcode = 'P0002'; end if;
    if (before ->> 'is_default')::boolean and not coalesce(p_is_default, false) then
      raise exception 'Pick another default plan first.' using errcode = 'P0001';
    end if;
    if (before ->> 'is_default')::boolean and not coalesce(p_is_active, true) then
      raise exception 'The default plan must stay active.' using errcode = 'P0001';
    end if;
    update public.plans set
      name = btrim(p_name),
      description = coalesce(p_description, ''),
      price_label = coalesce(p_price_label, ''),
      duration_days = p_duration_days,
      max_devices = p_max_devices,
      max_profiles = p_max_profiles,
      max_panels = p_max_panels,
      features = feat,
      is_default = coalesce(p_is_default, is_default),
      is_visible = coalesce(p_is_visible, is_visible),
      is_active = coalesce(p_is_active, is_active),
      sort_order = coalesce(p_sort_order, sort_order)
    where id = p_id
    returning id into new_id;
    -- key is immutable after create
  end if;
  perform public.log_audit(
    case when p_id is null then 'plan.create' else 'plan.update' end,
    'plans', new_id::text, before, (select to_jsonb(p) from public.plans p where p.id = new_id), null);
  return new_id;
end;
$$;

create or replace function public.admin_entitlement_counts()
returns table (plans int, grants int, active int, expired int)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.has_permission('subscriptions.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return query
    select (select count(*)::int from public.plans),
           (select count(*)::int from public.user_entitlements),
           (select count(*)::int from public.user_entitlements e
             where e.status = 'active' and (e.ends_at is null or e.ends_at > now())),
           (select count(*)::int from public.user_entitlements e
             where e.status = 'active' and e.ends_at is not null and e.ends_at <= now());
end;
$$;

create or replace function public.admin_list_entitlements(
  p_search text default null,
  p_before timestamptz default null,
  p_limit int default 25
)
returns table (
  user_id uuid, email text, plan_id uuid, plan_key text, plan_name text,
  status text, starts_at timestamptz, ends_at timestamptz, note text, updated_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  q text := nullif(btrim(coalesce(p_search, '')), '');
  lim int := least(greatest(coalesce(p_limit, 25), 1), 100);
begin
  if not public.has_permission('subscriptions.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return query
    select e.user_id, u.email::text, e.plan_id, p.key, p.name,
           case when e.status = 'revoked' then 'revoked'
                when e.ends_at is not null and e.ends_at <= now() then 'expired'
                else 'active' end,
           e.starts_at, e.ends_at, e.note, e.updated_at
      from public.user_entitlements e
      join public.plans p on p.id = e.plan_id
      join auth.users u on u.id = e.user_id
     where (q is null
            or u.email ilike '%' || replace(replace(q, '%', '\%'), '_', '\_') || '%'
            or p.key ilike '%' || replace(replace(q, '%', '\%'), '_', '\_') || '%'
            or p.name ilike '%' || replace(replace(q, '%', '\%'), '_', '\_') || '%')
       and (p_before is null or e.updated_at < p_before)
     order by e.updated_at desc
     limit lim;
end;
$$;

create or replace function public.admin_grant_entitlement(
  p_email text,
  p_plan uuid,
  p_days int default null,
  p_note text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid;
  pl public.plans;
  before jsonb;
  ends timestamptz;
  days int;
begin
  if not public.has_permission('subscriptions.write') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if char_length(coalesce(p_note, '')) > 500 then
    raise exception 'note too long' using errcode = '22023';
  end if;
  select id into uid from auth.users where lower(email) = lower(btrim(p_email)) limit 1;
  if uid is null then raise exception 'No user with that email.' using errcode = 'P0002'; end if;
  select * into pl from public.plans where id = p_plan and is_active;
  if pl.id is null then raise exception 'plan not found' using errcode = 'P0002'; end if;
  days := coalesce(p_days, pl.duration_days);
  if days is not null and days not between 1 and 3650 then
    raise exception 'days must be between 1 and 3650' using errcode = '22023';
  end if;
  ends := case when days is null then null else now() + make_interval(days => days) end;
  select to_jsonb(e) into before from public.user_entitlements e where e.user_id = uid;
  insert into public.user_entitlements as e (user_id, plan_id, status, starts_at, ends_at, granted_by, note)
  values (uid, pl.id, 'active', now(), ends, (select auth.uid()), nullif(btrim(coalesce(p_note, '')), ''))
  on conflict (user_id) do update set
    plan_id = excluded.plan_id, status = 'active', starts_at = now(), ends_at = excluded.ends_at,
    granted_by = excluded.granted_by, note = excluded.note;
  insert into public.entitlement_events (user_id, plan_id, action, actor_id, before, after, note)
  values (uid, pl.id, 'grant', (select auth.uid()), before,
          (select to_jsonb(e) from public.user_entitlements e where e.user_id = uid),
          nullif(btrim(coalesce(p_note, '')), ''));
  perform public.log_audit('entitlement.grant', 'user_entitlements', uid::text, before,
    (select to_jsonb(e) from public.user_entitlements e where e.user_id = uid),
    jsonb_build_object('email', lower(btrim(p_email)), 'plan', pl.key));
end;
$$;

create or replace function public.admin_extend_entitlement(p_user uuid, p_days int, p_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  before jsonb;
  base timestamptz;
begin
  if not public.has_permission('subscriptions.write') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_days is null or p_days not between 1 and 3650 then
    raise exception 'days must be between 1 and 3650' using errcode = '22023';
  end if;
  select to_jsonb(e) into before from public.user_entitlements e where e.user_id = p_user;
  if before is null then raise exception 'no grant to extend' using errcode = 'P0002'; end if;
  select greatest(coalesce(ends_at, now()), now()) into base from public.user_entitlements where user_id = p_user;
  update public.user_entitlements
     set status = 'active', ends_at = base + make_interval(days => p_days),
         note = coalesce(nullif(btrim(coalesce(p_note, '')), ''), note)
   where user_id = p_user;
  insert into public.entitlement_events (user_id, plan_id, action, actor_id, before, after, note)
  values (p_user, (before ->> 'plan_id')::uuid, 'extend', (select auth.uid()), before,
          (select to_jsonb(e) from public.user_entitlements e where e.user_id = p_user),
          nullif(btrim(coalesce(p_note, '')), ''));
  perform public.log_audit('entitlement.extend', 'user_entitlements', p_user::text, before,
    (select to_jsonb(e) from public.user_entitlements e where e.user_id = p_user),
    jsonb_build_object('days', p_days));
end;
$$;

create or replace function public.admin_revoke_entitlement(p_user uuid, p_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  before jsonb;
begin
  if not public.has_permission('subscriptions.write') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select to_jsonb(e) into before from public.user_entitlements e where e.user_id = p_user;
  if before is null then raise exception 'no grant to revoke' using errcode = 'P0002'; end if;
  update public.user_entitlements
     set status = 'revoked', ends_at = now(),
         note = coalesce(nullif(btrim(coalesce(p_note, '')), ''), note)
   where user_id = p_user;
  insert into public.entitlement_events (user_id, plan_id, action, actor_id, before, after, note)
  values (p_user, (before ->> 'plan_id')::uuid, 'revoke', (select auth.uid()), before,
          (select to_jsonb(e) from public.user_entitlements e where e.user_id = p_user),
          nullif(btrim(coalesce(p_note, '')), ''));
  perform public.log_audit('entitlement.revoke', 'user_entitlements', p_user::text, before,
    (select to_jsonb(e) from public.user_entitlements e where e.user_id = p_user), null);
end;
$$;

revoke all on function public.admin_list_plans() from public, anon;
revoke all on function public.admin_save_plan(uuid, text, text, text, text, int, int, int, int, jsonb, boolean, boolean, boolean, int) from public, anon;
revoke all on function public.admin_entitlement_counts() from public, anon;
revoke all on function public.admin_list_entitlements(text, timestamptz, int) from public, anon;
revoke all on function public.admin_grant_entitlement(text, uuid, int, text) from public, anon;
revoke all on function public.admin_extend_entitlement(uuid, int, text) from public, anon;
revoke all on function public.admin_revoke_entitlement(uuid, text) from public, anon;
grant execute on function public.admin_list_plans() to authenticated;
grant execute on function public.admin_save_plan(uuid, text, text, text, text, int, int, int, int, jsonb, boolean, boolean, boolean, int) to authenticated;
grant execute on function public.admin_entitlement_counts() to authenticated;
grant execute on function public.admin_list_entitlements(text, timestamptz, int) to authenticated;
grant execute on function public.admin_grant_entitlement(text, uuid, int, text) to authenticated;
grant execute on function public.admin_extend_entitlement(uuid, int, text) to authenticated;
grant execute on function public.admin_revoke_entitlement(uuid, text) to authenticated;
