-- 8.7 Live app: the database tells open apps that something changed, over Supabase
-- Realtime *broadcast* (no postgres_changes on user tables: DELETE events there are
-- not RLS-filtered). The message carries no data, only "what changed"; the app then
-- runs its normal cheap refresh (config ETag, library sync since checkpoint …).
--
--   topic 'app-config' (public)   ← a config publish, a feature override change
--   topic 'user:<uid>' (private)  ← own library / profiles / devices changed
--
-- Private topics: realtime.messages RLS lets a signed-in user read only their own
-- topic. Triggers are statement-level (one message per statement and user, never
-- per row). A failing Realtime send never fails the write.
-- Admin: App customization → Versions & cache → "Live updates" (app.live_updates).

insert into public.app_settings (key, category, value_type, value, default_value, validation, description) values
  ('app.live_updates', 'app', 'bool', 'true', 'true', '{}',
   'Apps apply published changes and account changes within seconds (Realtime). Off = periodic checks only')
on conflict (key) do nothing;

-- ── Send helper (never raises)
create or replace function public._live_send(p_topic text, p_event text, p_payload jsonb, p_private boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform realtime.send(p_payload, p_event, p_topic, p_private);
exception when others then
  raise warning 'live send to % failed: %', p_topic, sqlerrm;
end;
$$;
revoke all on function public._live_send(text, text, jsonb, boolean) from public, anon, authenticated;

-- ── Config: one public message per publish / override change
create or replace function public._live_config_changed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public._live_send('app-config', 'changed',
    jsonb_build_object('version', (select max(version) from public.config_versions)), false);
  return null;
end;
$$;

drop trigger if exists live_config_published on public.config_versions;
create trigger live_config_published after insert on public.config_versions
  for each statement execute function public._live_config_changed();
drop trigger if exists live_feature_overrides on public.feature_overrides;
create trigger live_feature_overrides after insert or update or delete on public.feature_overrides
  for each statement execute function public._live_config_changed();

-- ── Own rows: one private message per user per statement
-- TG_ARGV[0] = kind ('library' | 'profiles' | 'devices'). The transition table is
-- always named `changed` (new rows on insert/update, old rows on delete).
create or replace function public._live_user_changed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  u uuid;
begin
  for u in select distinct user_id from changed loop
    perform public._live_send('user:' || u::text, 'changed', jsonb_build_object('kind', TG_ARGV[0]), true);
  end loop;
  return null;
end;
$$;

-- Devices: a check-in only moves last_seen_at — that must NOT notify (every device
-- would check in again → loop). Notify on new devices, renames and sign-outs only.
create or replace function public._live_devices_updated()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  u uuid;
begin
  for u in
    select distinct n.user_id
      from new_rows n join old_rows o on o.user_id = n.user_id and o.device_id = n.device_id
     where n.revoked_at is distinct from o.revoked_at or n.name is distinct from o.name
  loop
    perform public._live_send('user:' || u::text, 'changed', jsonb_build_object('kind', 'devices'), true);
  end loop;
  return null;
end;
$$;

do $$
declare
  t record;
begin
  for t in select * from (values ('user_library', 'library'), ('account_profiles', 'profiles')) v(tbl, kind) loop
    execute format('drop trigger if exists live_%1$s_ins on public.%1$I', t.tbl);
    execute format('drop trigger if exists live_%1$s_upd on public.%1$I', t.tbl);
    execute format('drop trigger if exists live_%1$s_del on public.%1$I', t.tbl);
    execute format('create trigger live_%1$s_ins after insert on public.%1$I referencing new table as changed
                    for each statement execute function public._live_user_changed(%2$L)', t.tbl, t.kind);
    execute format('create trigger live_%1$s_upd after update on public.%1$I referencing new table as changed
                    for each statement execute function public._live_user_changed(%2$L)', t.tbl, t.kind);
    execute format('create trigger live_%1$s_del after delete on public.%1$I referencing old table as changed
                    for each statement execute function public._live_user_changed(%2$L)', t.tbl, t.kind);
  end loop;
end $$;

drop trigger if exists live_user_devices_ins on public.user_devices;
drop trigger if exists live_user_devices_upd on public.user_devices;
create trigger live_user_devices_ins after insert on public.user_devices referencing new table as changed
  for each statement execute function public._live_user_changed('devices');
create trigger live_user_devices_upd after update on public.user_devices referencing new table as new_rows old table as old_rows
  for each statement execute function public._live_devices_updated();

-- ── Who may listen to which private topic
drop policy if exists live_own_user_topic on realtime.messages;
create policy live_own_user_topic on realtime.messages
  for select to authenticated
  using (
    realtime.messages.extension = 'broadcast'
    and (select realtime.topic()) = 'user:' || (select auth.uid())::text
  );
