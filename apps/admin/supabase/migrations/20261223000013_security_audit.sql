-- 10.5 Security audit: tighter anon grants, hide internal helpers, rate-limit
-- public write RPCs that had no cap.

-- Internal trigger / helper functions are not a public API.
revoke all on function public._live_config_changed() from public, anon, authenticated;
revoke all on function public._live_devices_updated() from public, anon, authenticated;
revoke all on function public._live_user_changed() from public, anon, authenticated;
revoke all on function public.config_item_visible(jsonb, text, text, boolean, timestamptz) from public, anon, authenticated;

-- Sensitive tables: anon must not even hold table privileges. RLS stays on.
revoke all on public.account_parental_pins from anon;
revoke all on public.account_profiles from anon;
revoke all on public.entitlement_events from anon;
revoke all on public.plans from anon;
revoke all on public.push_campaigns from anon;
revoke all on public.push_tokens from anon;
revoke all on public.user_devices from anon;
revoke all on public.user_entitlements from anon;
revoke all on public.user_library from anon;

create table if not exists public.rpc_hits (
  bucket       text not null,
  hit_key      text not null,
  window_start timestamptz not null,
  hits         int not null default 0 check (hits >= 0),
  primary key (bucket, hit_key, window_start)
);
comment on table public.rpc_hits is '10.5 short-window counters for public write RPCs.';
alter table public.rpc_hits enable row level security;
revoke all on public.rpc_hits from anon, authenticated;

create or replace function public._rpc_rate_ok(p_bucket text, p_key text, p_max int, p_window interval)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_start timestamptz := date_trunc('minute', now());
  v_hits int;
begin
  if p_key is null or p_key = '' or p_max < 1 then
    return false;
  end if;
  -- Minute buckets; p_window is kept for the caller contract.
  insert into public.rpc_hits (bucket, hit_key, window_start, hits)
  values (p_bucket, left(p_key, 80), v_start, 1)
  on conflict (bucket, hit_key, window_start)
  do update set hits = public.rpc_hits.hits + 1
  returning hits into v_hits;
  delete from public.rpc_hits where window_start < now() - interval '2 hours';
  return v_hits <= p_max;
end;
$$;
revoke all on function public._rpc_rate_ok(text, text, int, interval) from public, anon, authenticated;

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
  if not public._rpc_rate_ok('push_register', did, 20, interval '1 hour') then
    raise exception 'too many requests' using errcode = '54000';
  end if;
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
  if not public._rpc_rate_ok('redeem_coupon', uid::text, 10, interval '1 hour') then
    raise exception 'Too many attempts. Try again later.' using errcode = '54000';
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
      null;
    end;
  end if;

  return public._entitlement_json(uid);
end;
$$;
revoke all on function public.redeem_coupon(text) from public, anon;
grant execute on function public.redeem_coupon(text) to authenticated;
revoke all on function public.push_register(text, text, text, text, text, text) from public;
grant execute on function public.push_register(text, text, text, text, text, text) to anon, authenticated;
