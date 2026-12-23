-- 10.2 Support tickets. The existing Help & Support form writes here.
-- Device info and the last scrubbed log lines may be attached. Never
-- credentials, panel passwords or stream URLs.

create table public.support_tickets (
  id            uuid primary key default gen_random_uuid(),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  user_id       uuid references auth.users (id) on delete set null,
  contact       text not null check (char_length(contact) between 3 and 80),
  message       text not null check (char_length(message) between 3 and 2000),
  kind          text not null default 'help' check (kind in ('help', 'title_report')),
  status        text not null default 'open' check (status in ('open', 'replied', 'closed')),
  platform      text check (platform is null or platform in ('android', 'ios', 'android_tv', 'web')),
  app_version   text check (app_version is null or char_length(app_version) <= 40),
  device_id     text check (device_id is null or device_id ~ '^[a-z0-9]{8,64}$'),
  device_model  text check (device_model is null or char_length(device_model) <= 80),
  panel_type    text check (panel_type is null or panel_type in ('xtream', 'm3u', 'stalker')),
  language      text check (language is null or char_length(language) <= 8),
  item_id       text check (item_id is null or char_length(item_id) <= 80),
  item_kind     text check (item_kind is null or item_kind in ('movie', 'series', 'live', 'episode')),
  item_title    text check (item_title is null or char_length(item_title) <= 200),
  log_lines     jsonb not null default '[]'::jsonb check (jsonb_typeof(log_lines) = 'array')
);
comment on table public.support_tickets is '10.2 help requests and title reports. No credentials.';
create index support_tickets_status_idx on public.support_tickets (status, created_at desc);
create index support_tickets_device_idx on public.support_tickets (device_id, created_at desc);
create index support_tickets_created_idx on public.support_tickets (created_at desc);

create table public.support_replies (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  ticket_id   uuid not null references public.support_tickets (id) on delete cascade,
  admin_id    uuid references auth.users (id) on delete set null,
  body        text not null check (char_length(body) between 1 and 2000)
);
comment on table public.support_replies is '10.2 admin replies on a support ticket.';
create index support_replies_ticket_idx on public.support_replies (ticket_id, created_at);

alter table public.support_tickets enable row level security;
alter table public.support_replies enable row level security;
revoke all on public.support_tickets from anon, authenticated;
revoke all on public.support_replies from anon, authenticated;
grant select on public.support_tickets to authenticated;
grant select on public.support_replies to authenticated;
create policy support_tickets_admin on public.support_tickets
  for select to authenticated using ((select public.has_permission('support.read')));
create policy support_replies_admin on public.support_replies
  for select to authenticated using ((select public.has_permission('support.read')));

create trigger support_tickets_set_updated_at
  before update on public.support_tickets
  for each row execute function public.set_updated_at();

create or replace function public._support_clean_text(p_text text, p_max int)
returns text
language sql
immutable
set search_path = ''
as $$
  select left(regexp_replace(trim(coalesce(p_text, '')), '\s+', ' ', 'g'), p_max);
$$;
revoke all on function public._support_clean_text(text, int) from public, anon, authenticated;

create or replace function public.submit_support_ticket(
  p_contact text,
  p_message text,
  p_kind text default 'help',
  p_platform text default null,
  p_version text default null,
  p_device text default null,
  p_model text default null,
  p_panel text default null,
  p_language text default null,
  p_item_id text default null,
  p_item_kind text default null,
  p_item_title text default null,
  p_logs jsonb default '[]'::jsonb
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_contact text := public._support_clean_text(regexp_replace(coalesce(p_contact, ''), 'https?://[^[:space:]]+', '', 'gi'), 80);
  v_message text := left(trim(regexp_replace(coalesce(p_message, ''), 'https?://[^[:space:]]+', '[link removed]', 'gi')), 2000);
  v_kind text := case when p_kind = 'title_report' then 'title_report' else 'help' end;
  v_platform text := case when p_platform in ('android', 'ios', 'android_tv', 'web') then p_platform end;
  v_device text := case when p_device ~ '^[a-z0-9]{8,64}$' then p_device end;
  v_panel text := case when p_panel in ('xtream', 'm3u', 'stalker') then p_panel end;
  v_item_kind text := case when p_item_kind in ('movie', 'series', 'live', 'episode') then p_item_kind end;
  v_item_id text := left(trim(coalesce(p_item_id, '')), 80);
  v_item_title text := public._support_clean_text(p_item_title, 200);
  v_logs jsonb := '[]'::jsonb;
  v_line text;
  v_recent int;
  v_id uuid;
begin
  if char_length(v_contact) < 3 or char_length(v_message) < 3 then
    raise exception 'contact and message required' using errcode = '22023';
  end if;
  if v_contact ~* 'https?://' or v_message ~* '(password|passwd)\s*[:=]' then
    raise exception 'contact and message required' using errcode = '22023';
  end if;
  if v_item_id = '' or v_item_id ~* 'https?://' then v_item_id := null; end if;
  if v_item_title = '' or v_item_title ~* 'https?://' then v_item_title := null; end if;

  if v_device is not null then
    select count(*) into v_recent from public.support_tickets
     where device_id = v_device and created_at > now() - interval '1 hour';
  else
    select count(*) into v_recent from public.support_tickets
     where device_id is null and contact = v_contact and created_at > now() - interval '1 hour';
  end if;
  if v_recent >= 5 then
    raise exception 'too many requests' using errcode = '54000';
  end if;

  if jsonb_typeof(p_logs) = 'array' then
    for v_line in select jsonb_array_elements_text(p_logs) loop
      continue when v_line is null or length(trim(v_line)) = 0;
      continue when v_line ~* 'https?://' or v_line ~* '(password|passwd|token)\s*[:=]';
      v_logs := v_logs || jsonb_build_array(left(v_line, 300));
      exit when jsonb_array_length(v_logs) >= 20;
    end loop;
  end if;

  insert into public.support_tickets (
    user_id, contact, message, kind, platform, app_version, device_id, device_model,
    panel_type, language, item_id, item_kind, item_title, log_lines)
  values (
    (select auth.uid()), v_contact, v_message, v_kind, v_platform, left(p_version, 40),
    v_device, left(p_model, 80), v_panel, left(p_language, 8),
    v_item_id, v_item_kind, v_item_title, v_logs)
  returning id into v_id;
  return v_id;
end;
$$;
revoke all on function public.submit_support_ticket(text, text, text, text, text, text, text, text, text, text, text, text, jsonb) from public;
grant execute on function public.submit_support_ticket(text, text, text, text, text, text, text, text, text, text, text, text, jsonb) to anon, authenticated;

create or replace function public.admin_list_support_tickets(
  p_status text default null,
  p_search text default null,
  p_limit int default 26,
  p_before timestamptz default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_status text := case when p_status in ('open', 'replied', 'closed') then p_status end;
  v_search text := nullif(trim(coalesce(p_search, '')), '');
  v_limit int := least(greatest(coalesce(p_limit, 26), 1), 50);
  v_rows jsonb;
begin
  if not public.has_permission('support.read') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  select coalesce(jsonb_agg(x.row order by x.created_at desc), '[]'::jsonb)
    into v_rows
    from (
      select t.created_at,
             jsonb_build_object(
               'id', t.id,
               'created_at', t.created_at,
               'updated_at', t.updated_at,
               'contact', t.contact,
               'message', t.message,
               'kind', t.kind,
               'status', t.status,
               'platform', t.platform,
               'app_version', t.app_version,
               'device_id', t.device_id,
               'device_model', t.device_model,
               'panel_type', t.panel_type,
               'item_id', t.item_id,
               'item_kind', t.item_kind,
               'item_title', t.item_title,
               'log_lines', t.log_lines,
               'user_id', t.user_id,
               'replies', coalesce((
                 select jsonb_agg(jsonb_build_object('id', r.id, 'created_at', r.created_at, 'body', r.body) order by r.created_at)
                   from public.support_replies r where r.ticket_id = t.id
               ), '[]'::jsonb)
             ) as row
        from public.support_tickets t
       where (v_status is null or t.status = v_status)
         and (p_before is null or t.created_at < p_before)
         and (v_search is null
              or t.contact ilike '%' || v_search || '%'
              or t.message ilike '%' || v_search || '%'
              or coalesce(t.item_title, '') ilike '%' || v_search || '%')
       order by t.created_at desc
       limit v_limit
    ) x;
  return v_rows;
end;
$$;
revoke all on function public.admin_list_support_tickets(text, text, int, timestamptz) from public, anon;
grant execute on function public.admin_list_support_tickets(text, text, int, timestamptz) to authenticated;

create or replace function public.admin_reply_support_ticket(p_id uuid, p_body text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_body text := left(trim(coalesce(p_body, '')), 2000);
  v_id uuid;
begin
  if not public.has_permission('support.write') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if char_length(v_body) < 1 then
    raise exception 'reply required' using errcode = '22023';
  end if;
  if not exists (select 1 from public.support_tickets where id = p_id) then
    raise exception 'not found' using errcode = 'P0002';
  end if;
  insert into public.support_replies (ticket_id, admin_id, body)
  values (p_id, (select auth.uid()), v_body)
  returning id into v_id;
  update public.support_tickets set status = 'replied' where id = p_id and status <> 'closed';
  perform public.log_audit('support.reply', 'support_tickets', p_id::text, null, jsonb_build_object('reply_id', v_id), null);
  return v_id;
end;
$$;
revoke all on function public.admin_reply_support_ticket(uuid, text) from public, anon;
grant execute on function public.admin_reply_support_ticket(uuid, text) to authenticated;

create or replace function public.admin_set_support_status(p_id uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_before text;
begin
  if not public.has_permission('support.write') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_status not in ('open', 'replied', 'closed') then
    raise exception 'bad status' using errcode = '22023';
  end if;
  select status into v_before from public.support_tickets where id = p_id;
  if v_before is null then
    raise exception 'not found' using errcode = 'P0002';
  end if;
  update public.support_tickets set status = p_status where id = p_id;
  perform public.log_audit('support.status', 'support_tickets', p_id::text,
    jsonb_build_object('status', v_before), jsonb_build_object('status', p_status), null);
end;
$$;
revoke all on function public.admin_set_support_status(uuid, text) from public, anon;
grant execute on function public.admin_set_support_status(uuid, text) to authenticated;
