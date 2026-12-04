"use server";

import { revalidatePath } from "next/cache";
import { z } from "zod";

import { actionGuard, type ActionResult } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";

const PLATFORMS = ["android", "ios", "android_tv"] as const;

const target = z.object({
  platforms: z.array(z.enum(PLATFORMS)).max(3),
  countries: z
    .string()
    .trim()
    .max(200)
    .transform((s) => s.split(/[\s,]+/).filter(Boolean).map((c) => c.toUpperCase()))
    .refine((list) => list.every((c) => /^[A-Z]{2}$/.test(c)) && list.length <= 50, "Use 2-letter country codes, e.g. GB, PK"),
  audience: z.enum(["all", "signed_in", "guests"]),
  userEmail: z.union([z.email().max(254), z.literal("")]),
});

const campaign = target.extend({
  title: z.string().trim().min(1, "Add a title").max(80),
  body: z.string().trim().min(1, "Add a message").max(300),
  link: z
    .string()
    .trim()
    .max(500)
    .refine((v) => v === "" || /^\/[A-Za-z0-9/_?=&.%-]{0,200}$/.test(v) || /^https:\/\/\S{4,500}$/.test(v), "An app page like /movies, or an https:// link"),
  imageUrl: z.union([z.url({ protocol: /^https$/ }).max(500), z.literal("")]),
  sendAt: z.union([z.iso.datetime({ offset: true }), z.literal("")]),
});

export type TargetInput = z.input<typeof target>;
export type CampaignInput = z.input<typeof campaign>;

const firstIssue = (e: z.ZodError) => e.issues[0]?.message ?? "Check the form.";

/** How many devices a targeting reaches right now. */
export async function estimatePush(raw: TargetInput): Promise<ActionResult<number>> {
  const guard = await actionGuard("notifications.read");
  if ("error" in guard) return guard.error;
  const p = target.safeParse(raw);
  if (!p.success) return { ok: false, error: firstIssue(p.error) };
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("admin_push_estimate", {
    p_platforms: p.data.platforms.length ? p.data.platforms : undefined,
    p_countries: p.data.countries.length ? p.data.countries : undefined,
    p_audience: p.data.audience,
    p_user_email: p.data.userEmail || undefined,
  });
  if (error) return { ok: false, error: "Could not count devices." };
  return { ok: true, data: data ?? 0 };
}

/**
 * Creates the campaign (DB re-checks notifications.write and writes the audit row).
 * "Now" also wakes the sender at once; scheduled ones are sent by the minute cron.
 */
export async function createPush(raw: CampaignInput): Promise<ActionResult<{ sent: boolean; note?: string }>> {
  const guard = await actionGuard("notifications.write");
  if ("error" in guard) return guard.error;
  const p = campaign.safeParse(raw);
  if (!p.success) return { ok: false, error: firstIssue(p.error) };
  const d = p.data;
  if (d.sendAt && new Date(d.sendAt).getTime() > Date.now() + 90 * 86_400_000) {
    return { ok: false, error: "Schedule within the next 90 days." };
  }

  const supabase = await createClient();
  const { data: id, error } = await supabase.rpc("admin_push_create", {
    p_title: d.title,
    p_body: d.body,
    p_link: d.link || undefined,
    p_image_url: d.imageUrl || undefined,
    p_platforms: d.platforms.length ? d.platforms : undefined,
    p_countries: d.countries.length ? d.countries : undefined,
    p_audience: d.audience,
    p_user_email: d.userEmail || undefined,
    p_send_at: d.sendAt || undefined,
  });
  if (error) {
    if (error.code === "42501") return { ok: false, error: "You don't have permission for this." };
    if (error.message.includes("user_not_found")) return { ok: false, error: "No account with that email." };
    return { ok: false, error: "Could not save the notification." };
  }

  let note: string | undefined;
  const now = !d.sendAt || new Date(d.sendAt).getTime() <= Date.now() + 30_000;
  if (now) {
    const { data: res, error: fnErr } = await supabase.functions.invoke("push-send", { body: { campaign_id: id } });
    if (fnErr) note = "Saved. The sender will pick it up within a minute.";
    else if (res && res.configured === false) note = "Saved, but Firebase is not set up yet, so nothing was delivered.";
  }
  revalidatePath("/notifications");
  return { ok: true, data: { sent: now, note } };
}

export async function cancelPush(id: string): Promise<ActionResult> {
  const guard = await actionGuard("notifications.write");
  if ("error" in guard) return guard.error;
  if (!z.uuid().safeParse(id).success) return { ok: false, error: "Invalid request." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_push_cancel", { p_id: id });
  if (error) {
    if (error.code === "42501") return { ok: false, error: "You don't have permission for this." };
    if (error.code === "P0002") return { ok: false, error: "This one is already sending or done." };
    return { ok: false, error: "Something went wrong. Please try again." };
  }
  revalidatePath("/notifications");
  return { ok: true };
}
