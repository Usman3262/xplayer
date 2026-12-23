-- 9.4 Coupons / referral codes. A signed-in account redeems a code and gets a
-- plan for N days. Clients never write these tables. Payments stay manual (9.2):
-- a coupon is a grant, not a checkout.
-- Same plan + still active → extend. A different active plan → refuse (admin
-- grant still switches plans). One auto referral code per account when enabled.

-- ── Settings (single row)
create table public.coupon_settings (
  id                       int primary key default 1 check (id = 1),
  referrals_enabled        boolean not null default false,
  referral_plan_id         uuid references public.plans (id),
  referral_days            int not null default 7 check (referral_days between 1 and 3650),
  referral_reward_days     int not null default 0 check (referral_reward_days between 0 and 3650),
  referral_max_redemptions int check (referral_max_redemptions is null or referral_max_redemptions between 1 and 100000),
  updated_at               timestamptz not null default now()
);
comment on table public.coupon_settings is '9.4 referral defaults. referrals_enabled off = no new personal codes.';
insert into public.coupon_settings (id) values (1);
create trigger coupon_settings_set_updated_at before update on public.coupon_settings
  for each row execute function public.set_updated_at();

alter table public.coupon_settings enable row level security;
revoke all on public.coupon_settings from anon, authenticated;

-- ── Codes
create table public.coupons (
  id               uuid primary key default gen_random_uuid(),
  code             text not null unique check (code ~ '^[A-Z0-9]{4,32}$'),
  kind             text not null check (kind in ('coupon', 'referral')),
  plan_id          uuid not null references public.plans (id),
  duration_days    int not null check (duration_days between 1 and 3650),
  max_redemptions  int check (max_redemptions is null or max_redemptions between 1 and 1000000),
  redeemed_count   int not null default 0 check (redeemed_count >= 0),
  max_per_user     int not null default 1 check (max_per_user between 1 and 20),
  owner_user_id    uuid references auth.users (id) on delete set null,
  reward_days      int not null default 0 check (reward_days between 0 and 3650),
  is_active        boolean not null default true,
  starts_at        timestamptz,
  ends_at          timestamptz,
  note             text check (note is null or char_length(note) <= 300),
  created_by       uuid references auth.users (id) on delete set null,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  check (ends_at is null or starts_at is null or ends_at > starts_at),
  check (kind <> 'referral' or owner_user_id is not null),
  check (kind <> 'coupon' or owner_user_id is null)
);
comment on table public.coupons is '9.4 coupon and referral codes. Redeemed only through redeem_coupon.';
create unique index coupons_one_referral_per_owner
  on public.coupons (owner_user_id) where kind = 'referral' and owner_user_id is not null;
create index coupons_created_idx on public.coupons (created_at desc);
create index coupons_plan_idx on public.coupons (plan_id);
create trigger coupons_set_updated_at before update on public.coupons
  for each row execute function public.set_updated_at();

alter table public.coupons enable row level security;
revoke all on public.coupons from anon, authenticated;
grant select on public.coupons to authenticated;
create policy coupons_admin_select on public.coupons
  for select to authenticated using ((select public.has_permission('subscriptions.read')));

-- ── Redemptions
create table public.coupon_redemptions (
  id          uuid primary key default gen_random_uuid(),
  coupon_id   uuid not null references public.coupons (id) on delete cascade,
  user_id     uuid not null references auth.users (id) on delete cascade,
  plan_id     uuid not null references public.plans (id),
  days        int not null check (days between 1 and 3650),
  created_at  timestamptz not null default now()
);
comment on table public.coupon_redemptions is '9.4 who redeemed which code.';
create index coupon_redemptions_coupon_idx on public.coupon_redemptions (coupon_id, created_at desc);
create index coupon_redemptions_user_idx on public.coupon_redemptions (user_id, coupon_id);

alter table public.coupon_redemptions enable row level security;
revoke all on public.coupon_redemptions from anon, authenticated;
grant select on public.coupon_redemptions to authenticated;
create policy coupon_redemptions_own_or_admin on public.coupon_redemptions
  for select to authenticated
  using (user_id = (select auth.uid()) or (select public.has_permission('subscriptions.read')));

insert into public.feature_flags (key, name, description, enabled)
values ('coupons', 'Coupons', 'Redeem a coupon or referral code for a plan', true)
on conflict (key) do nothing;

-- ── Helpers
create or replace function public._normalize_coupon_code(p text)
returns text
language sql
immutable
set search_path = ''
as $$
  select upper(regexp_replace(coalesce(p, ''), '[^A-Za-z0-9]', '', 'g'));
$$;
revoke all on function public._normalize_coupon_code(text) from public, anon, authenticated;

create or replace function public._new_coupon_code()
returns text
language plpgsql
set search_path = ''
as $$
declare
  alphabet text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  out text;
  i int;
  n int;
begin
  for n in 1..20 loop
    out := '';
    for i in 1..10 loop
      out := out || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
    end loop;
    if not exists (select 1 from public.coupons c where c.code = out) then
      return out;
    end if;
  end loop;
  raise exception 'could not allocate a code' using errcode = 'P0001';
end;
$$;
revoke all on function public._new_coupon_code() from public, anon, authenticated;

create or replace function public._coupons_flag_on()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  snap jsonb;
  published boolean;
  table_on boolean;
begin
  select cv.snapshot into snap from public.config_versions cv order by cv.version desc limit 1;
  if snap is not null then
    select (f ->> 'enabled')::boolean into published
      from jsonb_array_elements(coalesce(snap -> 'flags', '[]'::jsonb)) f
     where f ->> 'key' = 'coupons'
     limit 1;
    if published is not null then
      return published;
    end if;
  end if;
  select f.enabled into table_on from public.feature_flags f where f.key = 'coupons';
  return coalesce(table_on, true);
end;
$$;
revoke all on function public._coupons_flag_on() from public, anon, authenticated;

-- Apply a coupon grant for one user. Same active plan → extend; other active plan → error.
create or replace function public._apply_coupon_grant(p_user uuid, p_plan uuid, p_days int, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  pl public.plans;
  ent public.user_entitlements;
  before jsonb;
  base timestamptz;
begin
  select * into pl from public.plans where id = p_plan and is_active;
  if pl.id is null then
    raise exception 'plan not found' using errcode = 'P0002';
  end if;
  select * into ent from public.user_entitlements where user_id = p_user;
  before := case when ent.user_id is null then null else to_jsonb(ent) end;

  if ent.user_id is not null
     and ent.status = 'active'
     and (ent.ends_at is null or ent.ends_at > now())
     and ent.plan_id <> pl.id then
    raise exception 'You already have an active plan.' using errcode = 'P0001';
  end if;

  if ent.user_id is not null
     and ent.status = 'active'
     and ent.plan_id = pl.id
     and (ent.ends_at is null or ent.ends_at > now()) then
    if ent.ends_at is null then
      raise exception 'You already have an active plan.' using errcode = 'P0001';
    end if;
    base := greatest(ent.ends_at, now());
    update public.user_entitlements
       set status = 'active', ends_at = base + make_interval(days => p_days), note = p_note
     where user_id = p_user;
    insert into public.entitlement_events (user_id, plan_id, action, actor_id, before, after, note)
    values (p_user, pl.id, 'extend', p_user, before,
            (select to_jsonb(e) from public.user_entitlements e where e.user_id = p_user), p_note);
  else
    insert into public.user_entitlements as e (user_id, plan_id, status, starts_at, ends_at, granted_by, note)
    values (p_user, pl.id, 'active', now(), now() + make_interval(days => p_days), null, p_note)
    on conflict (user_id) do update set
      plan_id = excluded.plan_id, status = 'active', starts_at = now(), ends_at = excluded.ends_at,
      granted_by = null, note = excluded.note;
    insert into public.entitlement_events (user_id, plan_id, action, actor_id, before, after, note)
    values (p_user, pl.id, 'grant', p_user, before,
            (select to_jsonb(e) from public.user_entitlements e where e.user_id = p_user), p_note);
  end if;
end;
$$;
revoke all on function public._apply_coupon_grant(uuid, uuid, int, text) from public, anon, authenticated;

-- ── App
create or replace function public.redeem_coupon(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  v_code text := public._normalize_coupon_code(p_code);
  c public.coupons;
  used int;
  feat jsonb;
  note text;
begin
  if uid is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if not public._coupons_flag_on() then
    raise exception 'Coupons are turned off.' using errcode = 'P0001';
  end if;
  feat := coalesce((public._plan_for(uid)).features, '{}'::jsonb);
  if (feat ->> 'coupons') = 'false' then
    raise exception 'Coupons are turned off.' using errcode = 'P0001';
  end if;
  if v_code !~ '^[A-Z0-9]{4,32}$' then
    raise exception 'That code is not valid.' using errcode = '22023';
  end if;

  perform pg_advisory_xact_lock(hashtext('coupon_user:' || uid::text));

  select * into c from public.coupons cpn where cpn.code = v_code for update;
  if c.id is null or not c.is_active then
    raise exception 'That code is not valid.' using errcode = '22023';
  end if;
  if c.starts_at is not null and c.starts_at > now() then
    raise exception 'That code is not valid.' using errcode = '22023';
  end if;
  if c.ends_at is not null and c.ends_at <= now() then
    raise exception 'That code has expired.' using errcode = 'P0001';
  end if;
  if c.kind = 'referral' and c.owner_user_id = uid then
    raise exception 'You cannot redeem your own referral code.' using errcode = 'P0001';
  end if;
  if c.max_redemptions is not null and c.redeemed_count >= c.max_redemptions then
    raise exception 'That code has reached its usage limit.' using errcode = 'P0001';
  end if;

  select count(*) into used from public.coupon_redemptions r
   where r.coupon_id = c.id and r.user_id = uid;
  if used >= c.max_per_user then
    raise exception 'You already used this code.' using errcode = 'P0001';
  end if;

  note := case when c.kind = 'referral' then 'referral ' else 'coupon ' end || c.code;
  perform public._apply_coupon_grant(uid, c.plan_id, c.duration_days, note);

  insert into public.coupon_redemptions (coupon_id, user_id, plan_id, days)
  values (c.id, uid, c.plan_id, c.duration_days);
  update public.coupons set redeemed_count = redeemed_count + 1 where id = c.id;

  if c.kind = 'referral' and c.owner_user_id is not null and c.reward_days > 0 then
    begin
      perform public._apply_coupon_grant(
        c.owner_user_id, c.plan_id, c.reward_days, 'referral reward ' || c.code);
    exception when others then
      null; -- owner already on a different active plan: skip the reward, keep the redeem
    end;
  end if;

  return public._entitlement_json(uid);
end;
$$;
revoke all on function public.redeem_coupon(text) from public, anon;
grant execute on function public.redeem_coupon(text) to authenticated;

create or replace function public.get_my_referral_code()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  s public.coupon_settings;
  c public.coupons;
  pl public.plans;
begin
  if uid is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  select * into s from public.coupon_settings where id = 1;
  if s.referrals_enabled is not true or s.referral_plan_id is null then
    return jsonb_build_object('enabled', false);
  end if;
  if not public._coupons_flag_on() then
    return jsonb_build_object('enabled', false);
  end if;

  perform pg_advisory_xact_lock(hashtext('referral:' || uid::text));
  select * into c from public.coupons
   where kind = 'referral' and owner_user_id = uid;
  if c.id is null then
    select * into pl from public.plans where id = s.referral_plan_id and is_active;
    if pl.id is null then
      return jsonb_build_object('enabled', false);
    end if;
    insert into public.coupons (
      code, kind, plan_id, duration_days, max_redemptions, max_per_user,
      owner_user_id, reward_days, is_active, created_by
    ) values (
      public._new_coupon_code(), 'referral', pl.id, s.referral_days, s.referral_max_redemptions, 1,
      uid, s.referral_reward_days, true, uid
    )
    returning * into c;
  end if;

  select * into pl from public.plans where id = c.plan_id;
  return jsonb_build_object(
    'enabled', true,
    'code', c.code,
    'plan_name', pl.name,
    'duration_days', c.duration_days,
    'reward_days', c.reward_days,
    'redeemed_count', c.redeemed_count,
    'max_redemptions', c.max_redemptions,
    'is_active', c.is_active
  );
end;
$$;
revoke all on function public.get_my_referral_code() from public, anon;
grant execute on function public.get_my_referral_code() to authenticated;

-- ── Admin
create or replace function public.admin_get_coupon_settings()
returns public.coupon_settings
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  s public.coupon_settings;
begin
  if not public.has_permission('subscriptions.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select * into s from public.coupon_settings where id = 1;
  return s;
end;
$$;

create or replace function public.admin_save_coupon_settings(
  p_referrals_enabled boolean,
  p_referral_plan uuid,
  p_referral_days int,
  p_referral_reward_days int,
  p_referral_max_redemptions int
)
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
  if p_referral_days is null or p_referral_days not between 1 and 3650 then
    raise exception 'days must be between 1 and 3650' using errcode = '22023';
  end if;
  if p_referral_reward_days is null or p_referral_reward_days not between 0 and 3650 then
    raise exception 'reward days must be between 0 and 3650' using errcode = '22023';
  end if;
  if p_referral_max_redemptions is not null and p_referral_max_redemptions not between 1 and 100000 then
    raise exception 'usage limit must be between 1 and 100000' using errcode = '22023';
  end if;
  if coalesce(p_referrals_enabled, false) then
    if p_referral_plan is null or not exists (
      select 1 from public.plans p where p.id = p_referral_plan and p.is_active
    ) then
      raise exception 'Pick an active plan for referrals.' using errcode = '22023';
    end if;
  end if;
  select to_jsonb(s) into before from public.coupon_settings s where s.id = 1;
  update public.coupon_settings set
    referrals_enabled = coalesce(p_referrals_enabled, false),
    referral_plan_id = p_referral_plan,
    referral_days = p_referral_days,
    referral_reward_days = p_referral_reward_days,
    referral_max_redemptions = p_referral_max_redemptions
  where id = 1;
  perform public.log_audit('coupon.settings', 'coupon_settings', '1', before,
    (select to_jsonb(s) from public.coupon_settings s where s.id = 1), null);
end;
$$;

create or replace function public.admin_list_coupons(
  p_search text default null,
  p_before timestamptz default null,
  p_limit int default 25
)
returns table (
  id uuid, code text, kind text, plan_id uuid, plan_key text, plan_name text,
  duration_days int, max_redemptions int, redeemed_count int, max_per_user int,
  owner_email text, reward_days int, is_active boolean,
  starts_at timestamptz, ends_at timestamptz, note text, created_at timestamptz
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
    select c.id, c.code, c.kind, c.plan_id, p.key, p.name,
           c.duration_days, c.max_redemptions, c.redeemed_count, c.max_per_user,
           u.email::text, c.reward_days, c.is_active,
           c.starts_at, c.ends_at, c.note, c.created_at
      from public.coupons c
      join public.plans p on p.id = c.plan_id
      left join auth.users u on u.id = c.owner_user_id
     where (q is null
            or c.code ilike '%' || replace(replace(q, '%', '\%'), '_', '\_') || '%'
            or p.key ilike '%' || replace(replace(q, '%', '\%'), '_', '\_') || '%'
            or p.name ilike '%' || replace(replace(q, '%', '\%'), '_', '\_') || '%'
            or coalesce(u.email, '') ilike '%' || replace(replace(q, '%', '\%'), '_', '\_') || '%')
       and (p_before is null or c.created_at < p_before)
     order by c.created_at desc
     limit lim;
end;
$$;

create or replace function public.admin_save_coupon(
  p_id uuid,
  p_code text,
  p_kind text,
  p_plan uuid,
  p_duration_days int,
  p_max_redemptions int,
  p_max_per_user int,
  p_owner_email text,
  p_reward_days int,
  p_is_active boolean,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_note text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_id uuid;
  before jsonb;
  v_code text;
  owner uuid;
  kind text := lower(btrim(coalesce(p_kind, 'coupon')));
begin
  if not public.has_permission('subscriptions.write') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if kind not in ('coupon', 'referral') then
    raise exception 'kind must be coupon or referral' using errcode = '22023';
  end if;
  if p_duration_days is null or p_duration_days not between 1 and 3650 then
    raise exception 'days must be between 1 and 3650' using errcode = '22023';
  end if;
  if p_max_redemptions is not null and p_max_redemptions not between 1 and 1000000 then
    raise exception 'usage limit must be between 1 and 1000000' using errcode = '22023';
  end if;
  if coalesce(p_max_per_user, 1) not between 1 and 20 then
    raise exception 'per-account limit must be between 1 and 20' using errcode = '22023';
  end if;
  if coalesce(p_reward_days, 0) not between 0 and 3650 then
    raise exception 'reward days must be between 0 and 3650' using errcode = '22023';
  end if;
  if char_length(coalesce(p_note, '')) > 300 then
    raise exception 'note too long' using errcode = '22023';
  end if;
  if p_ends_at is not null and p_starts_at is not null and p_ends_at <= p_starts_at then
    raise exception 'end must be after start' using errcode = '22023';
  end if;
  if not exists (select 1 from public.plans p where p.id = p_plan and p.is_active) then
    raise exception 'plan not found' using errcode = 'P0002';
  end if;

  if kind = 'referral' then
    select u.id into owner from auth.users u where lower(u.email) = lower(btrim(coalesce(p_owner_email, ''))) limit 1;
    if owner is null then
      raise exception 'No user with that email.' using errcode = 'P0002';
    end if;
  end if;

  v_code := public._normalize_coupon_code(p_code);
  if v_code = '' then
    v_code := public._new_coupon_code();
  elsif v_code !~ '^[A-Z0-9]{4,32}$' then
    raise exception 'Code: 4–32 letters or numbers' using errcode = '22023';
  end if;

  if p_id is null then
    insert into public.coupons (
      code, kind, plan_id, duration_days, max_redemptions, max_per_user,
      owner_user_id, reward_days, is_active, starts_at, ends_at, note, created_by
    ) values (
      v_code, kind, p_plan, p_duration_days, p_max_redemptions, coalesce(p_max_per_user, 1),
      owner, case when kind = 'referral' then coalesce(p_reward_days, 0) else 0 end,
      coalesce(p_is_active, true), p_starts_at, p_ends_at,
      nullif(btrim(coalesce(p_note, '')), ''), (select auth.uid())
    )
    returning id into new_id;
  else
    select to_jsonb(c) into before from public.coupons c where c.id = p_id;
    if before is null then raise exception 'coupon not found' using errcode = 'P0002'; end if;
    -- code and kind stay as created
    update public.coupons set
      plan_id = p_plan,
      duration_days = p_duration_days,
      max_redemptions = p_max_redemptions,
      max_per_user = coalesce(p_max_per_user, max_per_user),
      reward_days = case when coupons.kind = 'referral' then coalesce(p_reward_days, 0) else 0 end,
      is_active = coalesce(p_is_active, is_active),
      starts_at = p_starts_at,
      ends_at = p_ends_at,
      note = nullif(btrim(coalesce(p_note, '')), '')
    where id = p_id
    returning id into new_id;
  end if;

  perform public.log_audit(
    case when p_id is null then 'coupon.create' else 'coupon.update' end,
    'coupons', new_id::text, before,
    (select to_jsonb(c) from public.coupons c where c.id = new_id), null);
  return new_id;
end;
$$;

create or replace function public.admin_set_coupon_active(p_id uuid, p_active boolean)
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
  select to_jsonb(c) into before from public.coupons c where c.id = p_id;
  if before is null then raise exception 'coupon not found' using errcode = 'P0002'; end if;
  update public.coupons set is_active = coalesce(p_active, false) where id = p_id;
  perform public.log_audit(
    case when coalesce(p_active, false) then 'coupon.enable' else 'coupon.disable' end,
    'coupons', p_id::text, before,
    (select to_jsonb(c) from public.coupons c where c.id = p_id), null);
end;
$$;

create or replace function public.admin_list_coupon_redemptions(
  p_coupon uuid default null,
  p_limit int default 25
)
returns table (
  id uuid, coupon_id uuid, code text, email text, plan_name text, days int, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  lim int := least(greatest(coalesce(p_limit, 25), 1), 100);
begin
  if not public.has_permission('subscriptions.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return query
    select r.id, r.coupon_id, c.code, u.email::text, p.name, r.days, r.created_at
      from public.coupon_redemptions r
      join public.coupons c on c.id = r.coupon_id
      join public.plans p on p.id = r.plan_id
      join auth.users u on u.id = r.user_id
     where p_coupon is null or r.coupon_id = p_coupon
     order by r.created_at desc
     limit lim;
end;
$$;

revoke all on function public.admin_get_coupon_settings() from public, anon;
revoke all on function public.admin_save_coupon_settings(boolean, uuid, int, int, int) from public, anon;
revoke all on function public.admin_list_coupons(text, timestamptz, int) from public, anon;
revoke all on function public.admin_save_coupon(uuid, text, text, uuid, int, int, int, text, int, boolean, timestamptz, timestamptz, text) from public, anon;
revoke all on function public.admin_set_coupon_active(uuid, boolean) from public, anon;
revoke all on function public.admin_list_coupon_redemptions(uuid, int) from public, anon;
grant execute on function public.admin_get_coupon_settings() to authenticated;
grant execute on function public.admin_save_coupon_settings(boolean, uuid, int, int, int) to authenticated;
grant execute on function public.admin_list_coupons(text, timestamptz, int) to authenticated;
grant execute on function public.admin_save_coupon(uuid, text, text, uuid, int, int, int, text, int, boolean, timestamptz, timestamptz, text) to authenticated;
grant execute on function public.admin_set_coupon_active(uuid, boolean) to authenticated;
grant execute on function public.admin_list_coupon_redemptions(uuid, int) to authenticated;
