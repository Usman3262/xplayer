// account-delete — a signed-in app user deletes their own account (8.5, GDPR /
// Play Store "account deletion"). POST JSON { password } with the user's access token.
//
// 1. The token must be a real user session; the password is checked again (a stolen
//    or left-open phone can't delete the account by itself).
// 2. Admin accounts are refused here (an admin is removed in the admin panel first).
// 3. The user's app logs are deleted, an audit row is written (no personal data),
//    then the auth user is deleted — every user table cascades (profiles, library,
//    devices, account profiles, Kids PIN). Panel logins were never stored.

import { createClient } from "npm:@supabase/supabase-js@2";

const URL_ = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;

const admin = createClient(URL_, SERVICE_KEY, { auth: { persistSession: false, autoRefreshToken: false } });

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "content-type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const token = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "").trim();
  if (!token) return json({ error: "sign_in_required" }, 401);
  const { data: who, error: whoErr } = await admin.auth.getUser(token);
  const user = who?.user;
  if (whoErr || !user?.email) return json({ error: "sign_in_required" }, 401);

  let password = "";
  try {
    password = String((await req.json())?.password ?? "");
  } catch {
    return json({ error: "bad_request" }, 400);
  }
  if (!password) return json({ error: "wrong_password" }, 403);

  // Password check through Auth itself (its own rate limits apply).
  const probe = createClient(URL_, ANON_KEY, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data: signIn, error: pwErr } = await probe.auth.signInWithPassword({ email: user.email, password });
  if (pwErr || signIn.user?.id !== user.id) {
    const limited = pwErr?.status === 429;
    return json({ error: limited ? "rate_limited" : "wrong_password" }, limited ? 429 : 403);
  }
  await probe.auth.signOut().catch(() => {});

  const { count: roles } = await admin
    .from("admin_user_roles")
    .select("user_id", { count: "exact", head: true })
    .eq("user_id", user.id);
  if ((roles ?? 0) > 0) return json({ error: "admin_account" }, 409);

  const { error: logsErr } = await admin.from("app_logs").delete().eq("user_id", user.id);
  if (logsErr) return json({ error: "failed" }, 500);
  await admin.from("audit_logs").insert({
    actor_id: null,
    action: "account_self_delete",
    entity: "auth_users",
    entity_id: user.id,
    meta: { source: "app" },
  });
  const { error: delErr } = await admin.auth.admin.deleteUser(user.id);
  if (delErr) return json({ error: "failed" }, 500);
  return json({ ok: true });
});
