-- 8.5 Data export (GDPR / Play Store): everything the account stores, as JSON, for
-- the signed-in user only. Never the Kids PIN hash or anything about the panels
-- (we never store panel logins). Deleting the account is done by the Edge Function
-- `account-delete` (auth user delete → every user table cascades).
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
revoke all on function public.account_export() from public, anon;
grant execute on function public.account_export() to authenticated;
