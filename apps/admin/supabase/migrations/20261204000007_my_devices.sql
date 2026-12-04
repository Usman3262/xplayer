-- 8.6 "My devices" for app accounts: rename one of my devices, sign out all my
-- other devices. Writes stay RPC-only (user_devices has no write policies).
-- A signed-out device notices at its next check-in (start / resume / 8.7 live).

create or replace function public.device_rename_mine(p_device text, p_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  n text := nullif(btrim(coalesce(p_name, '')), '');
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  if n is not null and char_length(n) > 40 then raise exception 'name_invalid' using errcode = '22023'; end if;
  update public.user_devices set name = n
   where user_id = uid and device_id = p_device and revoked_at is null;
  if not found then raise exception 'device_not_found' using errcode = 'P0002'; end if;
end;
$$;

create or replace function public.device_revoke_others_mine(p_keep text)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  n int;
begin
  if uid is null then raise exception 'sign in first' using errcode = '42501'; end if;
  update public.user_devices set revoked_at = now(), revoked_by = uid
   where user_id = uid and device_id <> coalesce(p_keep, '') and revoked_at is null;
  get diagnostics n = row_count;
  return n;
end;
$$;

revoke all on function public.device_rename_mine(text, text) from public, anon;
revoke all on function public.device_revoke_others_mine(text) from public, anon;
grant execute on function public.device_rename_mine(text, text) to authenticated;
grant execute on function public.device_revoke_others_mine(text) to authenticated;
