-- Guest inbox (user 2026-12-31: push arrived but no bell for guests).
-- Guests (no account) read the broadcasts meant for them: campaigns already
-- sent, audience 'all' or 'guests', never per-user ones, last 60 days.
-- Read / unread is kept on the device (no account to store it on).
create or replace function public.get_public_notifications(
  p_platform text default 'android',
  p_country text default null,
  p_limit int default 40
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(x.item order by x.send_at desc), '[]'::jsonb)
    from (
      select c.send_at,
             jsonb_build_object(
               'id', c.id,
               'kind', 'MESSAGE',
               'title', c.title,
               'body', c.body,
               'linkUrl', c.link,
               'imageUrl', c.image_url,
               'createdAt', c.send_at,
               'readAt', null
             ) as item
        from public.push_campaigns c
       where c.status in ('sending', 'sent')
         and c.send_at <= now()
         and c.send_at > now() - interval '60 days'
         and c.audience in ('all', 'guests')
         and c.user_id is null
         and (c.platforms is null or cardinality(c.platforms) = 0
              or (case when p_platform in ('android', 'ios', 'android_tv') then p_platform else 'android' end) = any (c.platforms))
         and (c.countries is null or cardinality(c.countries) = 0
              or (upper(coalesce(p_country, '')) ~ '^[A-Z]{2}$' and upper(p_country) = any (c.countries)))
       order by c.send_at desc
       limit least(greatest(coalesce(p_limit, 40), 1), 100)
    ) x;
$$;
revoke all on function public.get_public_notifications(text, text, int) from public;
grant execute on function public.get_public_notifications(text, text, int) to anon, authenticated;
