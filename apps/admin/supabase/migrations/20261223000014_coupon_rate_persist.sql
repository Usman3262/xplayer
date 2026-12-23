-- 10.5 follow-up: coupon attempt counts must survive a rejected redeem.
-- Raising rolled the counter back, so the cap never triggered.
-- The app already shows the returned error text.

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
    return jsonb_build_object('error', 'sign in first');
  end if;
  if not public._rpc_rate_ok('redeem_coupon', uid::text, 10, interval '1 hour') then
    return jsonb_build_object('error', 'Too many attempts. Try again later.');
  end if;
  if not public._coupons_flag_on() then
    return jsonb_build_object('error', 'Coupons are turned off.');
  end if;
  feat := coalesce((public._plan_for(uid)).features, '{}'::jsonb);
  if (feat ->> 'coupons') = 'false' then
    return jsonb_build_object('error', 'Coupons are turned off.');
  end if;
  if v_code !~ '^[A-Z0-9]{4,32}$' then
    return jsonb_build_object('error', 'That code is not valid.');
  end if;

  perform pg_advisory_xact_lock(hashtext('coupon_user:' || uid::text));

  select * into c from public.coupons cpn where cpn.code = v_code for update;
  if c.id is null or not c.is_active then
    return jsonb_build_object('error', 'That code is not valid.');
  end if;
  if c.starts_at is not null and c.starts_at > now() then
    return jsonb_build_object('error', 'That code is not valid.');
  end if;
  if c.ends_at is not null and c.ends_at <= now() then
    return jsonb_build_object('error', 'That code has expired.');
  end if;
  if c.kind = 'referral' and c.owner_user_id = uid then
    return jsonb_build_object('error', 'You cannot redeem your own referral code.');
  end if;
  if c.max_redemptions is not null and c.redeemed_count >= c.max_redemptions then
    return jsonb_build_object('error', 'That code has reached its usage limit.');
  end if;

  select count(*) into used from public.coupon_redemptions r
   where r.coupon_id = c.id and r.user_id = uid;
  if used >= c.max_per_user then
    return jsonb_build_object('error', 'You already used this code.');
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
