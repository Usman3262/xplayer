-- Subscriptions page lists feature names when editing a plan.
-- Subscription managers can read flag keys/names; they still cannot change flags.
create policy feature_flags_subscriptions_select on public.feature_flags
  for select to authenticated
  using (public.has_permission('subscriptions.read'));
