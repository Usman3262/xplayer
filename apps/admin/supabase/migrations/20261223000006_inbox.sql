-- 9.5 In-app inbox. Sent (or due) admin campaigns from 8.8 show in the existing
-- inbox. Push delivery stays behind Firebase + the push flag; the inbox works
-- without FCM. Read state is per signed-in account. Guests keep an empty inbox
-- until they sign in (same as today).

create table public.notification_reads (
  user_id     uuid not null references auth.users (id) on delete cascade,
  campaign_id uuid not null references public.push_campaigns (id) on delete cascade,
  read_at     timestamptz not null default now(),
  primary key (user_id, campaign_id)
);
comment on table public.notification_reads is '9.5 inbox read state. One row per account + campaign.';
create index notification_reads_user_idx on public.notification_reads (user_id, read_at desc);

alter table public.notification_reads enable row level security;
revoke all on public.notification_reads from anon, authenticated;
grant select on public.notification_reads to authenticated;
create policy notification_reads_own on public.notification_reads
  for select to authenticated using (user_id = (select auth.uid()));

create or replace function public._inbox_matches(
  c public.push_campaigns, p_user uuid, p_platform text, p_country text)
returns boolean
language sql
stable
set search_path = ''
as $$
  select c.status <> 'cancelled'
     and c.send_at <= now()
     and c.audience <> 'guests'
     and (c.user_id is null or c.user_id = p_user)
     and (c.platforms is null or cardinality(c.platforms) = 0 or p_platform = any (c.platforms))
     and (c.countries is null or cardinality(c.countries) = 0
          or (p_country is not null and p_country = any (c.countries)));
$$;
revoke all on function public._inbox_matches(public.push_campaigns, uuid, text, text) from public, anon, authenticated;

create or replace function public.get_my_notifications(
  p_platform text default 'android',
  p_country text default null,
  p_limit int default 40
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  plat text := case when p_platform in ('android', 'ios', 'android_tv') then p_platform else 'android' end;
  ctry text := case when upper(coalesce(p_country, '')) ~ '^[A-Z]{2}$' then upper(p_country) end;
  lim int := least(greatest(coalesce(p_limit, 40), 1), 100);
  items jsonb;
  unread int;
begin
  if uid is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;

  select coalesce(jsonb_agg(x.item order by x.send_at desc), '[]'::jsonb),
         count(*) filter (where x.read_at is null)
    into items, unread
    from (
      select c.send_at, r.read_at,
             jsonb_build_object(
               'id', c.id,
               'kind', 'MESSAGE',
               'title', c.title,
               'body', c.body,
               'linkUrl', c.link,
               'imageUrl', c.image_url,
               'createdAt', c.send_at,
               'readAt', r.read_at
             ) as item
        from public.push_campaigns c
        left join public.notification_reads r
          on r.campaign_id = c.id and r.user_id = uid
       where public._inbox_matches(c, uid, plat, ctry)
       order by c.send_at desc
       limit lim
    ) x;

  -- Unread count is across the visible inbox, not only this page.
  select count(*) into unread
    from public.push_campaigns c
    left join public.notification_reads r
      on r.campaign_id = c.id and r.user_id = uid
   where public._inbox_matches(c, uid, plat, ctry)
     and r.campaign_id is null;

  return jsonb_build_object('unreadCount', unread, 'items', items);
end;
$$;
revoke all on function public.get_my_notifications(text, text, int) from public, anon;
grant execute on function public.get_my_notifications(text, text, int) to authenticated;

create or replace function public.mark_notification_read(p_id uuid)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
begin
  if uid is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.push_campaigns c
     where c.id = p_id
       and c.status <> 'cancelled'
       and c.send_at <= now()
       and c.audience <> 'guests'
       and (c.user_id is null or c.user_id = uid)
  ) then
    raise exception 'not found' using errcode = 'P0002';
  end if;
  insert into public.notification_reads (user_id, campaign_id)
  values (uid, p_id)
  on conflict do nothing;
  return (
    select count(*)::int
      from public.push_campaigns c
      left join public.notification_reads r on r.campaign_id = c.id and r.user_id = uid
     where c.status <> 'cancelled' and c.send_at <= now()
       and c.audience <> 'guests'
       and (c.user_id is null or c.user_id = uid)
       and r.campaign_id is null
  );
end;
$$;
revoke all on function public.mark_notification_read(uuid) from public, anon;
grant execute on function public.mark_notification_read(uuid) to authenticated;

create or replace function public.mark_all_notifications_read(
  p_platform text default 'android',
  p_country text default null
)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  plat text := case when p_platform in ('android', 'ios', 'android_tv') then p_platform else 'android' end;
  ctry text := case when upper(coalesce(p_country, '')) ~ '^[A-Z]{2}$' then upper(p_country) end;
begin
  if uid is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  insert into public.notification_reads (user_id, campaign_id)
  select uid, c.id
    from public.push_campaigns c
   where public._inbox_matches(c, uid, plat, ctry)
  on conflict do nothing;
  return 0;
end;
$$;
revoke all on function public.mark_all_notifications_read(text, text) from public, anon;
grant execute on function public.mark_all_notifications_read(text, text) to authenticated;
