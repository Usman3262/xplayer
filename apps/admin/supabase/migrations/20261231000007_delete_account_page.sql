-- Public "Delete account" page (Google Play account-deletion link), user 2026-12-31.
-- Editable in admin → Website → Website pages.
insert into public.site_pages (slug, title, body, seo_title, seo_description, is_published, in_footer, sort_order)
values ('delete-account', 'Delete your account', $md$You can delete your Onn Player account and everything saved in it at any time.

## In the app (instant)

1. Open **Onn Player** and sign in.
2. Go to **Settings → Account → Onn Player account**.
3. Tap **Delete account**, enter your password and confirm with **Delete for good**.

Your account is deleted right away.

## Without the app

Send an e-mail to **[support@onnplayer.com](mailto:support@onnplayer.com?subject=Delete%20my%20account)** from the e-mail address of your account, with the subject **Delete my account**. We delete it within 30 days and reply when it is done.

## What is deleted

- Your account (e-mail and password)
- Profiles, favourites, watch history and continue watching
- Your devices list and app settings saved in the account
- Diagnostic logs linked to your account

A record that *an* account was deleted (with no personal data) is kept for security. Nothing else is kept.

## Using the app without an account

Without an account nothing personal is stored on our servers. Your panel logins always stay on your device; uninstalling the app removes them. Anonymous diagnostic logs are deleted automatically after a few days.$md$,
  'Delete your account – Onn Player', 'How to delete your Onn Player account and the data saved in it.', true, true, 25)
on conflict (slug) do nothing;
