// push-send — sends push campaigns through Firebase Cloud Messaging (HTTP v1). 8.8.
//
// Called by:
//   * pg_cron (`_push_cron_tick`, header x-cron-secret = PUSH_CRON_SECRET) → all due campaigns;
//   * the admin panel "Send now" (Bearer = the admin's session, needs notifications.write)
//     with { campaign_id } → that campaign if it is still scheduled.
//
// Secrets (Supabase → Edge Functions → Secrets, never in git):
//   FCM_SERVICE_ACCOUNT  the Firebase service-account JSON (project_id, client_email, private_key)
//   PUSH_CRON_SECRET     shared with the Vault secret push_cron_secret
//
// Never logs tokens. Tokens Firebase calls dead (UNREGISTERED / invalid) are deleted.

import { createClient } from "npm:@supabase/supabase-js@2";

const URL_ = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const CRON_SECRET = Deno.env.get("PUSH_CRON_SECRET") ?? "";
const SA_RAW = Deno.env.get("FCM_SERVICE_ACCOUNT") ?? "";

const CONCURRENCY = 20;
const PAGE = 500;
const TIME_BUDGET_MS = 120_000;

const db = createClient(URL_, SERVICE_KEY, { auth: { persistSession: false, autoRefreshToken: false } });

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "content-type": "application/json" } });

type Campaign = { id: string; title: string; body: string; link: string | null; image_url: string | null };
type ServiceAccount = { project_id: string; client_email: string; private_key: string };

function timingSafeEqual(a: string, b: string) {
  if (!a || a.length !== b.length) return false;
  let r = 0;
  for (let i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}

// ── Google OAuth (service account → access token), cached while warm
let cachedToken: { value: string; exp: number } | null = null;

const b64url = (data: ArrayBuffer | string) => {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : new Uint8Array(data);
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};

async function accessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.exp - 60 > now) return cachedToken.value;
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey("pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claim}`));
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${header}.${claim}.${b64url(sig)}`,
    }),
  });
  if (!res.ok) throw new Error(`Google sign-in for Firebase failed (${res.status})`);
  const t = await res.json();
  cachedToken = { value: t.access_token, exp: now + (t.expires_in ?? 3600) };
  return cachedToken.value;
}

// ── One message
type SendResult = "sent" | "dead" | "failed";

function messageFor(c: Campaign, token: string) {
  const data: Record<string, string> = { type: "MESSAGE", campaign: c.id };
  if (c.link?.startsWith("/")) data.route = c.link;
  else if (c.link) data.url = c.link;
  return {
    message: {
      token,
      notification: { title: c.title, body: c.body, ...(c.image_url ? { image: c.image_url } : {}) },
      data,
      android: { priority: "HIGH", notification: { channel_id: "app_general" } },
      apns: { payload: { aps: { sound: "default" } } },
    },
  };
}

async function sendOne(sa: ServiceAccount, c: Campaign, token: string): Promise<SendResult> {
  for (let attempt = 0; attempt < 2; attempt++) {
    const res = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
      method: "POST",
      headers: { authorization: `Bearer ${await accessToken(sa)}`, "content-type": "application/json" },
      body: JSON.stringify(messageFor(c, token)),
    });
    if (res.ok) return "sent";
    const err = await res.json().catch(() => ({}));
    const code: string = err?.error?.details?.find((d: { errorCode?: string }) => d.errorCode)?.errorCode ?? err?.error?.status ?? "";
    if (res.status === 404 || code === "UNREGISTERED") return "dead";
    if (res.status === 400 && (code === "INVALID_ARGUMENT" || code === "SENDER_ID_MISMATCH")) return "dead";
    if (res.status === 401) cachedToken = null;
    if (res.status !== 429 && res.status < 500 && res.status !== 401) return "failed";
    await new Promise((r) => setTimeout(r, 800 * (attempt + 1)));
  }
  return "failed";
}

async function sendCampaign(sa: ServiceAccount | null, c: Campaign, deadline: number) {
  if (!sa) {
    await db.rpc("push_finish", {
      p_campaign: c.id, p_targeted: 0, p_sent: 0, p_failed: 0, p_dead_tokens: [],
      p_error: "Firebase is not set up yet (secret FCM_SERVICE_ACCOUNT).",
    });
    return { id: c.id, sent: 0, error: "not_configured" };
  }
  let after = "", targeted = 0, sent = 0, failed = 0, error: string | null = null;
  const dead: string[] = [];
  try {
    while (Date.now() < deadline) {
      const { data: page, error: e } = await db.rpc("push_targets", { p_campaign: c.id, p_after: after, p_limit: PAGE });
      if (e) throw new Error("could not read targets");
      if (!page?.length) break;
      targeted += page.length;
      after = page[page.length - 1].device_id;
      for (let i = 0; i < page.length; i += CONCURRENCY) {
        const chunk = page.slice(i, i + CONCURRENCY);
        const results = await Promise.all(chunk.map((t: { token: string }) => sendOne(sa, c, t.token).catch(() => "failed" as const)));
        results.forEach((r, j) => {
          if (r === "sent") sent++;
          else if (r === "dead") dead.push(chunk[j].token);
          else failed++;
        });
      }
      if (page.length < PAGE) break;
    }
    if (Date.now() >= deadline) error = "Stopped at the time limit; some devices were not reached.";
  } catch (e) {
    error = e instanceof Error ? e.message : "send failed";
  }
  await db.rpc("push_finish", {
    p_campaign: c.id, p_targeted: targeted, p_sent: sent, p_failed: failed, p_dead_tokens: dead, p_error: error,
  });
  return { id: c.id, targeted, sent, failed, removed: dead.length, error };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  let campaignId: string | null = null;
  const fromCron = timingSafeEqual(req.headers.get("x-cron-secret") ?? "", CRON_SECRET);
  if (!fromCron) {
    const auth = req.headers.get("authorization") ?? "";
    if (!/^Bearer\s+\S+/i.test(auth)) return json({ error: "not_allowed" }, 401);
    const asUser = createClient(URL_, ANON_KEY, {
      global: { headers: { Authorization: auth } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: ok } = await asUser.rpc("has_permission", { perm: "notifications.write" });
    if (ok !== true) return json({ error: "not_allowed" }, 403);
    try {
      campaignId = String((await req.json())?.campaign_id ?? "");
    } catch {
      return json({ error: "bad_request" }, 400);
    }
    if (!/^[0-9a-f-]{36}$/i.test(campaignId)) return json({ error: "bad_request" }, 400);
  }

  let sa: ServiceAccount | null = null;
  try {
    const parsed = SA_RAW ? JSON.parse(SA_RAW) : null;
    if (parsed?.project_id && parsed?.client_email && parsed?.private_key) sa = parsed;
  } catch {
    sa = null;
  }

  const { data: claimed, error } = await db.rpc("push_claim", { p_id: campaignId });
  if (error) return json({ error: "failed" }, 500);
  const deadline = Date.now() + TIME_BUDGET_MS;
  const results = [];
  for (const c of (claimed ?? []) as Campaign[]) results.push(await sendCampaign(sa, c, deadline));
  if (campaignId && results.length === 0) return json({ error: "not_scheduled" }, 409);
  return json({ ok: true, configured: sa !== null, results });
});
