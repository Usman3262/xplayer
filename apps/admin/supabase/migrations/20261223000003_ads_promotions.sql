-- 9.3 Ads & promotions: own promo images in the existing home banner / rail slots.
-- No ad SDK. Apps read visible ads through get_ads (no publish step).
-- Frequency cap is applied on the device (no per-impression writes).
-- Impression / click analytics stay in Phase 10.

-- ── Placements (fixed slots the current home already has)
create table public.ad_placements (
  id          uuid primary key default gen_random_uuid(),
  key         text not null unique check (key in ('home_banner', 'home_rail')),
  name        text not null check (char_length(btrim(name)) between 1 and 60),
  description text not null default '' check (char_length(description) <= 200),
  is_enabled  boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
comment on table public.ad_placements is '9.3 home slots for own promos: home_banner (hero carousel), home_rail (poster rail).';
create trigger ad_placements_set_updated_at before update on public.ad_placements
  for each row execute function public.set_updated_at();

insert into public.ad_placements (key, name, description) values
  ('home_banner', 'Home banner', 'Slides in the existing home hero carousel'),
  ('home_rail',   'Home rail',   'Poster rail under the home banner');

-- ── Ads
create table public.ads (
  id              uuid primary key default gen_random_uuid(),
  placement_id    uuid not null references public.ad_placements (id) on delete restrict,
  name            text not null check (char_length(btrim(name)) between 1 and 100),
  image_url       text not null check (image_url ~ '^https://'),
  image_url_tv    text check (image_url_tv is null or image_url_tv ~ '^https://'),
  cta_label       text check (cta_label is null or char_length(cta_label) <= 30),
  action_type     text not null default 'none'
                    check (action_type in ('none', 'content', 'category', 'screen', 'url')),
  action_value    text check (action_value is null or char_length(action_value) <= 300),
  item_kind       text check (item_kind is null or item_kind in ('movie', 'series', 'live')),
  tmdb_id         int check (tmdb_id is null or tmdb_id > 0),
  panel_item_id   text check (panel_item_id is null or char_length(panel_item_id) <= 60),
  panel_key       text check (panel_key is null or panel_key ~ '^[a-z0-9_]{1,30}$'),
  sort_order      int not null default 0,
  priority        int not null default 0 check (priority between 0 and 100),
  frequency_cap   int not null default 0 check (frequency_cap between 0 and 100),
  plan_keys       text[],
  is_enabled      boolean not null default true,
  platforms       text[] check (platforms is null or platforms <@ array['android', 'ios', 'tv']),
  countries       text[],
  requires_login  boolean not null default false,
  starts_at       timestamptz,
  ends_at         timestamptz,
  updated_by      uuid references auth.users (id) on delete set null,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  check (action_type <> 'url' or action_value ~ '^https://'),
  check (action_type <> 'content' or tmdb_id is not null or panel_item_id is not null),
  check (action_type not in ('category', 'screen') or (action_value is not null and char_length(btrim(action_value)) > 0)),
  check (ends_at is null or starts_at is null or ends_at > starts_at),
  check (plan_keys is null or cardinality(plan_keys) between 1 and 20)
);
comment on table public.ads is '9.3 own promos. frequency_cap 0 = no cap; else max shows per device per day.';
comment on column public.ads.frequency_cap is 'Max times this device may show the ad today. 0 = unlimited. Counted on device.';
create index ads_placement_order_idx on public.ads (placement_id, priority desc, sort_order) where is_enabled;
create trigger ads_set_updated_at before update on public.ads
  for each row execute function public.set_updated_at();

alter table public.ad_placements enable row level security;
alter table public.ads enable row level security;
revoke all on public.ad_placements from anon, authenticated;
revoke all on public.ads from anon, authenticated;
grant select, update on public.ad_placements to authenticated;
grant select, insert, update, delete on public.ads to authenticated;

create policy ad_placements_select on public.ad_placements
  for select to authenticated using ((select public.has_permission('ads.read')));
create policy ad_placements_update on public.ad_placements
  for update to authenticated
  using ((select public.has_permission('ads.write')))
  with check ((select public.has_permission('ads.write')));

create policy ads_select on public.ads
  for select to authenticated using ((select public.has_permission('ads.read')));
create policy ads_insert on public.ads
  for insert to authenticated with check ((select public.has_permission('ads.write')));
create policy ads_update on public.ads
  for update to authenticated
  using ((select public.has_permission('ads.write')))
  with check ((select public.has_permission('ads.write')));
create policy ads_delete on public.ads
  for delete to authenticated using ((select public.has_permission('ads.write')));

-- Marketing managers upload promo art to app-assets/ads/ (customization.write stays as it is).
create policy app_assets_ads_read on storage.objects
  for select to authenticated
  using (bucket_id = 'app-assets' and (storage.foldername(name))[1] = 'ads'
         and (select public.has_permission('ads.read')));
create policy app_assets_ads_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'app-assets' and (storage.foldername(name))[1] = 'ads'
              and (select public.has_permission('ads.write')));
create policy app_assets_ads_update on storage.objects
  for update to authenticated
  using (bucket_id = 'app-assets' and (storage.foldername(name))[1] = 'ads'
         and (select public.has_permission('ads.write')))
  with check (bucket_id = 'app-assets' and (storage.foldername(name))[1] = 'ads'
              and (select public.has_permission('ads.write')));
create policy app_assets_ads_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'app-assets' and (storage.foldername(name))[1] = 'ads'
         and (select public.has_permission('ads.write')));

-- Feature flag (takes effect after the next config publish; apps default unknown flags to on).
insert into public.feature_flags (key, name, description, enabled)
values ('ads', 'Ads & promotions', 'Own promo images in the home banner and rail', true)
on conflict (key) do nothing;

-- Plan keys for targeting (marketing managers have ads.read, not subscriptions.read).
create or replace function public.admin_list_plan_keys()
returns table (key text, name text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not (public.has_permission('ads.read') or public.has_permission('subscriptions.read')) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return query
    select p.key, p.name from public.plans p where p.is_active order by p.sort_order, p.key;
end;
$$;
revoke all on function public.admin_list_plan_keys() from public, anon;
grant execute on function public.admin_list_plan_keys() to authenticated;

-- Visible ads for the app. Guests and signed-in users. Never returns disabled / out-of-schedule rows.
create or replace function public.get_ads(p_platform text, p_country text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  signed_in boolean := uid is not null;
  v_country text := nullif(upper(trim(coalesce(p_country, ''))), '');
  plan_key text;
  feat jsonb := '{}'::jsonb;
  snap jsonb;
  flag_on boolean := true;
  now_ts timestamptz := now();
begin
  if p_platform is null or p_platform not in ('android', 'ios', 'tv') then
    return '[]'::jsonb;
  end if;
  if v_country is not null and v_country !~ '^[A-Z]{2}$' then
    v_country := null;
  end if;

  select cv.snapshot into snap from public.config_versions cv order by cv.version desc limit 1;
  if snap is not null then
    select coalesce((
      select (f ->> 'enabled')::boolean
      from jsonb_array_elements(coalesce(snap -> 'flags', '[]'::jsonb)) f
      where f ->> 'key' = 'ads'
      limit 1), true) into flag_on;
  end if;
  if flag_on is not true then
    return '[]'::jsonb;
  end if;

  if signed_in then
    plan_key := (public._plan_for(uid)).key;
    feat := coalesce((public._plan_for(uid)).features, '{}'::jsonb);
    if (feat ->> 'ads') = 'false' then
      return '[]'::jsonb;
    end if;
  end if;

  return coalesce((
    select jsonb_agg(row_to_json(x)::jsonb order by x.priority desc, x.sort_order, x.created_at)
    from (
      select
        a.id,
        p.key as placement,
        a.name as title,
        a.image_url as image,
        a.image_url_tv as image_tv,
        a.cta_label as cta,
        a.action_type as action,
        a.action_value as value,
        a.item_kind as kind,
        a.tmdb_id as tmdb,
        a.panel_item_id as panel_id,
        a.panel_key as panel,
        a.priority,
        a.sort_order,
        a.frequency_cap,
        a.created_at
      from public.ads a
      join public.ad_placements p on p.id = a.placement_id
      where a.is_enabled
        and p.is_enabled
        and (a.platforms is null or p_platform = any (a.platforms))
        and (a.countries is null or (v_country is not null and v_country = any (a.countries)))
        and (a.requires_login = false or signed_in)
        and (a.starts_at is null or a.starts_at <= now_ts)
        and (a.ends_at is null or a.ends_at > now_ts)
        and (
          a.plan_keys is null
          or (signed_in and plan_key is not null and plan_key = any (a.plan_keys))
        )
      order by a.priority desc, a.sort_order, a.created_at
      limit 20
    ) x
  ), '[]'::jsonb);
end;
$$;
revoke all on function public.get_ads(text, text) from public;
grant execute on function public.get_ads(text, text) to anon, authenticated;

-- Tell open apps to refresh ads (same public channel as config; payload has no ad data).
create or replace function public._live_ads_changed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public._live_send('app-config', 'changed', jsonb_build_object('kind', 'ads'), false);
  return null;
end;
$$;
revoke all on function public._live_ads_changed() from public, anon, authenticated;

drop trigger if exists live_ads on public.ads;
create trigger live_ads after insert or update or delete on public.ads
  for each statement execute function public._live_ads_changed();
drop trigger if exists live_ad_placements on public.ad_placements;
create trigger live_ad_placements after insert or update or delete on public.ad_placements
  for each statement execute function public._live_ads_changed();

create trigger ads_audit after insert or update or delete on public.ads
  for each row execute function public.audit_row_change();
create trigger ad_placements_audit after insert or update or delete on public.ad_placements
  for each row execute function public.audit_row_change();
