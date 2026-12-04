-- 8.4 Profiles per account (kids, avatar, lock) + Kids PIN + library per profile.
--
-- * account_profiles: own rows readable; every write goes through the RPCs below
--   (limit from `account.max_profiles`, the main profile can't be deleted).
-- * The main profile is created automatically; its library is the existing one
--   (user_library.profile_key = ''), so nothing moves for current users and older
--   app versions keep working. Other profiles use their id as profile_key.
-- * Kids PIN: one per account, stored only as a bcrypt hash in a table with no
--   policies (RPC-only). Setting / removing it needs the account password.
--   5 wrong PINs or passwords → locked for 15 minutes (no brute force through here).

-- ── Setting: how many profiles an account may have (plans override this in 9.1).
insert into public.app_settings (key, category, value_type, value, default_value, validation, description) values
  ('account.max_profiles', 'auth', 'int', '5', '5', '{"min":1,"max":10}',
   'Most profiles per account (main profile included)')
on conflict (key) do nothing;

-- ── Profiles
create table public.account_profiles (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  name        text not null check (char_length(btrim(name)) between 1 and 30),
  avatar      text check (avatar is null or avatar ~ '^app:avatar/[A-Za-z0-9_.-]{1,60}$'),
  is_main     boolean not null default false,
  is_kids     boolean not null default false,
  pin_locked  boolean not null default false,
  sort_order  int not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
comment on table public.account_profiles is 'Viewing profiles of an app account (8.4). Own rows only; writes via RPCs.';
create unique index account_profiles_one_main on public.account_profiles (user_id) where is_main;
create index account_profiles_user_idx on public.account_profiles (user_id, sort_order, created_at);
create trigger account_profiles_set_updated_at before update on public.account_profiles
  for each row execute function public.set_updated_at();

alter table public.account_profiles enable row level security;
create policy account_profiles_own_select on public.account_profiles
  for select to authenticated using (user_id = (select auth.uid()));
-- No insert / update / delete policies: the RPCs are the only way to write.

-- ── Kids PIN (hash only, no policies → nobody reads it directly)
create table public.account_parental_pins (
  user_id          uuid primary key references auth.users (id) on delete cascade,
  pin_hash         text,
  failed_attempts  int not null default 0,
  locked_until     timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
comment on table public.account_parental_pins is 'Kids PIN per account (bcrypt hash) + wrong-attempt lock. RPC-only.';
create trigger account_parental_pins_set_updated_at before update on public.account_parental_pins
  for each row execute function public.set_updated_at();
alter table public.account_parental_pins enable row level security;

-- ── Library per profile
alter table public.user_library
  add column profile_key text not null default ''
    check (profile_key = '' or profile_key ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
alter table public.user_library drop constraint user_library_pkey;
alter table public.user_library add primary key (user_id, profile_key, panel_key, item_id);
drop index if exists public.user_library_changed_idx;
create index user_library_changed_idx on public.user_library (user_id, profile_key, panel_key, changed_at desc);

-- ── Helpers
create or replace function public._profile_json(p public.account_profiles)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object('id', p.id, 'name', p.name, 'avatar', p.avatar, 'main', p.is_main,
                            'kids', p.is_kids, 'locked', p.pin_locked, 'order', p.sort_order);
$$;
revoke all on function public._profile_json(public.account_profiles) from public, anon, authenticated;

create or replace function public._max_profiles()
returns int
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select (value #>> '{}')::int from public.app_settings where key = 'account.max_profiles'), 5);
$$;
revoke all on function public._max_profiles() from public, anon, authenticated;

-- ── Profile RPCs
-- All profiles of the signed-in account; creates the main profile the first time.
create or replace function public.profiles_list()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  nm text;
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  if not exists (select 1 from public.account_profiles where user_id = uid and is_main) then
    select left(btrim(coalesce(nullif(u.raw_user_meta_data ->> 'display_name', ''), split_part(u.email, '@', 1), 'Me')), 30)
      into nm from auth.users u where u.id = uid;
    insert into public.account_profiles (user_id, name, is_main, sort_order)
    values (uid, coalesce(nullif(nm, ''), 'Me'), true, 0)
    on conflict do nothing;
  end if;
  return coalesce((
    select jsonb_agg(public._profile_json(p) order by p.is_main desc, p.sort_order, p.created_at)
    from public.account_profiles p where p.user_id = uid), '[]'::jsonb);
end;
$$;

create or replace function public.profile_create(p_name text, p_kids boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  n int;
  rec public.account_profiles;
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  if char_length(btrim(coalesce(p_name, ''))) not between 1 and 30 then
    raise exception 'name_invalid' using errcode = '22023';
  end if;
  perform public.profiles_list(); -- main profile first
  -- One account at a time (two phones adding at once can't pass the limit).
  perform pg_advisory_xact_lock(hashtext('account_profiles:' || uid::text));
  select count(*) into n from public.account_profiles where user_id = uid;
  if n >= public._max_profiles() then
    raise exception 'profile_limit' using errcode = 'P0001', hint = public._max_profiles()::text;
  end if;
  insert into public.account_profiles (user_id, name, is_kids, sort_order)
  values (uid, btrim(p_name), coalesce(p_kids, false), n)
  returning * into rec;
  return public._profile_json(rec);
end;
$$;

-- Only the fields given change (null = keep). p_clear_avatar → back to initials.
create or replace function public.profile_update(
  p_id uuid, p_name text default null, p_avatar text default null, p_clear_avatar boolean default false,
  p_kids boolean default null, p_locked boolean default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  rec public.account_profiles;
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  if p_name is not null and char_length(btrim(p_name)) not between 1 and 30 then
    raise exception 'name_invalid' using errcode = '22023';
  end if;
  if coalesce(p_locked, false) and not exists (
    select 1 from public.account_parental_pins where user_id = uid and pin_hash is not null) then
    raise exception 'pin_required' using errcode = 'P0001';
  end if;
  update public.account_profiles set
    name = coalesce(btrim(p_name), name),
    avatar = case when p_clear_avatar then null else coalesce(p_avatar, avatar) end,
    is_kids = coalesce(p_kids, is_kids),
    pin_locked = coalesce(p_locked, pin_locked)
  where id = p_id and user_id = uid
  returning * into rec;
  if rec.id is null then raise exception 'profile_not_found' using errcode = 'P0002'; end if;
  return public._profile_json(rec);
end;
$$;

-- Deletes a profile and its library. The main profile stays.
create or replace function public.profile_delete(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  is_main_p boolean;
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  select is_main into is_main_p from public.account_profiles where id = p_id and user_id = uid;
  if is_main_p is null then raise exception 'profile_not_found' using errcode = 'P0002'; end if;
  if is_main_p then raise exception 'main_profile' using errcode = 'P0001'; end if;
  delete from public.user_library where user_id = uid and profile_key = p_id::text;
  delete from public.account_profiles where id = p_id and user_id = uid;
end;
$$;

-- ── Kids PIN RPCs
create or replace function public.parental_pin_status()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.account_parental_pins
                 where user_id = (select auth.uid()) and pin_hash is not null);
$$;

-- Wrong-attempt bookkeeping shared by PIN and password checks.
create or replace function public._pin_failed(uid uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.account_parental_pins set
    failed_attempts = case when failed_attempts + 1 >= 5 then 0 else failed_attempts + 1 end,
    locked_until = case when failed_attempts + 1 >= 5 then now() + interval '15 minutes' else locked_until end
  where user_id = uid;
$$;
revoke all on function public._pin_failed(uuid) from public, anon, authenticated;

-- 'ok' | 'wrong' | 'locked' | 'none' (no PIN set). The result is returned, not raised,
-- so a wrong attempt is still counted (a raised error would roll it back).
create or replace function public.parental_pin_verify(p_pin text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  h text;
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  insert into public.account_parental_pins (user_id) values (uid) on conflict (user_id) do nothing;
  if exists (select 1 from public.account_parental_pins where user_id = uid and locked_until > now()) then
    return 'locked';
  end if;
  select pin_hash into h from public.account_parental_pins where user_id = uid;
  if h is null then return 'none'; end if;
  if coalesce(p_pin, '') ~ '^\d{4}$' and extensions.crypt(p_pin, h) = h then
    update public.account_parental_pins set failed_attempts = 0, locked_until = null where user_id = uid;
    return 'ok';
  end if;
  perform public._pin_failed(uid);
  return case when exists (select 1 from public.account_parental_pins where user_id = uid and locked_until > now())
              then 'locked' else 'wrong' end;
end;
$$;

-- Set / change / reset ("forgot PIN") or remove (p_pin null) with the account password.
-- 'ok' | 'wrong_password' | 'locked' | 'pin_invalid'.
create or replace function public.parental_pin_set(p_pin text, p_password text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  enc text;
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  if p_pin is not null and p_pin !~ '^\d{4}$' then return 'pin_invalid'; end if;
  insert into public.account_parental_pins (user_id) values (uid) on conflict (user_id) do nothing;
  if exists (select 1 from public.account_parental_pins where user_id = uid and locked_until > now()) then
    return 'locked';
  end if;
  select encrypted_password into enc from auth.users where id = uid;
  if enc is null or enc = '' or coalesce(p_password, '') = '' or extensions.crypt(p_password, enc) <> enc then
    perform public._pin_failed(uid);
    return 'wrong_password';
  end if;
  update public.account_parental_pins set
    pin_hash = case when p_pin is null then null else extensions.crypt(p_pin, extensions.gen_salt('bf', 8)) end,
    failed_attempts = 0, locked_until = null
  where user_id = uid;
  -- No PIN → no locked profiles.
  if p_pin is null then
    update public.account_profiles set pin_locked = false where user_id = uid and pin_locked;
  end if;
  return 'ok';
end;
$$;

-- ── Library RPCs with the profile (p_profile '' = main profile, as before)
drop function if exists public.library_push(text, jsonb);
drop function if exists public.library_pull(text, timestamptz);

create or replace function public._library_profile_ok(p_profile text)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(p_profile, '') = '' or exists (
    select 1 from public.account_profiles
    where id::text = p_profile and user_id = (select auth.uid()) and not is_main);
$$;

create or replace function public.library_push(p_panel text, p_items jsonb, p_profile text default '')
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  n int;
  prof text := coalesce(p_profile, '');
begin
  if (select auth.uid()) is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if not public._library_profile_ok(prof) then
    raise exception 'profile_not_found' using errcode = 'P0002';
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) > 300 then
    raise exception 'items must be an array of at most 300' using errcode = '22023';
  end if;
  insert into public.user_library as l
    (user_id, profile_key, panel_key, item_id, kind, title, poster_url, series_id, extra,
     in_my_list, rating, progress, position_sec, duration_sec, changed_at)
  select (select auth.uid()), prof, p_panel, i->>'id', coalesce(i->>'kind', 'movie'),
         left(coalesce(i->>'title', ''), 300), left(i->>'poster', 1000), left(i->>'series', 200),
         coalesce(i->'extra', '{}'::jsonb),
         coalesce((i->>'my_list')::boolean, false), coalesce((i->>'rating')::smallint, 0),
         least(greatest(coalesce((i->>'progress')::real, 0), 0), 1),
         (i->>'pos')::int, (i->>'dur')::int,
         least(coalesce((i->>'at')::timestamptz, now()), now() + interval '5 minutes')
  from jsonb_array_elements(p_items) i
  where coalesce(i->>'id', '') <> ''
  on conflict (user_id, profile_key, panel_key, item_id) do update set
    kind = excluded.kind, title = case when excluded.title <> '' then excluded.title else l.title end,
    poster_url = coalesce(excluded.poster_url, l.poster_url), series_id = coalesce(excluded.series_id, l.series_id),
    extra = excluded.extra, in_my_list = excluded.in_my_list, rating = excluded.rating,
    progress = excluded.progress, position_sec = excluded.position_sec, duration_sec = excluded.duration_sec,
    changed_at = excluded.changed_at
  where excluded.changed_at > l.changed_at;
  get diagnostics n = row_count;
  return n;
end;
$$;

create or replace function public.library_pull(p_panel text, p_since timestamptz default null, p_profile text default '')
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', item_id, 'kind', kind, 'title', title, 'poster', poster_url, 'series', series_id,
           'extra', extra, 'my_list', in_my_list, 'rating', rating, 'progress', progress,
           'pos', position_sec, 'dur', duration_sec, 'at', changed_at) order by changed_at desc), '[]'::jsonb)
  from (
    select * from public.user_library
    where user_id = (select auth.uid()) and profile_key = coalesce(p_profile, '') and panel_key = p_panel
      and (p_since is null or changed_at > p_since)
    order by changed_at desc
    limit 1000
  ) x;
$$;

-- ── Grants: signed-in users only
revoke all on function public.profiles_list() from public, anon;
revoke all on function public.profile_create(text, boolean) from public, anon;
revoke all on function public.profile_update(uuid, text, text, boolean, boolean, boolean) from public, anon;
revoke all on function public.profile_delete(uuid) from public, anon;
revoke all on function public.parental_pin_status() from public, anon;
revoke all on function public.parental_pin_verify(text) from public, anon;
revoke all on function public.parental_pin_set(text, text) from public, anon;
revoke all on function public._library_profile_ok(text) from public, anon;
revoke all on function public.library_push(text, jsonb, text) from public, anon;
revoke all on function public.library_pull(text, timestamptz, text) from public, anon;
grant execute on function public.profiles_list() to authenticated;
grant execute on function public.profile_create(text, boolean) to authenticated;
grant execute on function public.profile_update(uuid, text, text, boolean, boolean, boolean) to authenticated;
grant execute on function public.profile_delete(uuid) to authenticated;
grant execute on function public.parental_pin_status() to authenticated;
grant execute on function public.parental_pin_verify(text) to authenticated;
grant execute on function public.parental_pin_set(text, text) to authenticated;
grant execute on function public._library_profile_ok(text) to authenticated;
grant execute on function public.library_push(text, jsonb, text) to authenticated;
grant execute on function public.library_pull(text, timestamptz, text) to authenticated;
