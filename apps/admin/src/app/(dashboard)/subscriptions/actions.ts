"use server";

import { revalidatePath } from "next/cache";
import { z } from "zod";

import { actionGuard, type ActionResult } from "@/lib/auth";
import { dbMessage } from "@/lib/db-errors";
import type { Json } from "@/lib/supabase/database.types";
import { createClient } from "@/lib/supabase/server";

const planSchema = z.object({
  id: z.uuid().nullable(),
  key: z
    .string()
    .trim()
    .toLowerCase()
    .regex(/^[a-z][a-z0-9_]{0,39}$/, "Key: lowercase letters, numbers, underscore"),
  name: z.string().trim().min(1).max(60),
  description: z.string().trim().max(300),
  price_label: z.string().trim().max(40),
  duration_days: z.number().int().min(1).max(3650).nullable(),
  max_devices: z.number().int().min(1).max(50),
  max_profiles: z.number().int().min(1).max(10),
  max_panels: z.number().int().min(1).max(50),
  features: z.record(z.string(), z.boolean()),
  is_default: z.boolean(),
  is_visible: z.boolean(),
  is_active: z.boolean(),
  sort_order: z.number().int().min(0).max(1000),
});
export type PlanInput = z.input<typeof planSchema>;

export async function savePlan(input: PlanInput): Promise<ActionResult> {
  const guard = await actionGuard("subscriptions.write");
  if ("error" in guard) return guard.error;
  const parsed = planSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  const p = parsed.data;
  const features: Record<string, boolean> = {};
  for (const [k, v] of Object.entries(p.features)) {
    if (v === false) features[k] = false;
  }
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_save_plan", {
    p_id: (p.id ?? null) as unknown as string,
    p_key: p.key,
    p_name: p.name,
    p_description: p.description,
    p_price_label: p.price_label,
    p_duration_days: (p.duration_days ?? null) as unknown as number,
    p_max_devices: p.max_devices,
    p_max_profiles: p.max_profiles,
    p_max_panels: p.max_panels,
    p_features: features as Json,
    p_is_default: p.is_default,
    p_is_visible: p.is_visible,
    p_is_active: p.is_active,
    p_sort_order: p.sort_order,
  });
  if (error) return { ok: false, error: dbMessage(error) };
  revalidatePath("/subscriptions");
  return { ok: true };
}

const grantSchema = z.object({
  email: z.email().max(254),
  planId: z.uuid(),
  days: z.number().int().min(1).max(3650).nullable(),
  note: z.string().trim().max(500),
});

export async function grantEntitlement(input: z.input<typeof grantSchema>): Promise<ActionResult> {
  const guard = await actionGuard("subscriptions.write");
  if ("error" in guard) return guard.error;
  const parsed = grantSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_grant_entitlement", {
    p_email: parsed.data.email,
    p_plan: parsed.data.planId,
    p_days: parsed.data.days ?? undefined,
    p_note: parsed.data.note || undefined,
  });
  if (error) {
    if (error.code === "P0002") return { ok: false, error: error.message.includes("plan") ? "Plan not found." : "No user with that email." };
    return { ok: false, error: dbMessage(error) };
  }
  revalidatePath("/subscriptions");
  return { ok: true };
}

export async function extendEntitlement(userId: string, days: number, note?: string): Promise<ActionResult> {
  const guard = await actionGuard("subscriptions.write");
  if ("error" in guard) return guard.error;
  if (!z.uuid().safeParse(userId).success) return { ok: false, error: "Invalid request." };
  if (!Number.isInteger(days) || days < 1 || days > 3650) return { ok: false, error: "Days must be between 1 and 3650." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_extend_entitlement", { p_user: userId, p_days: days, p_note: note || undefined });
  if (error) {
    if (error.code === "P0002") return { ok: false, error: "There is no grant to extend." };
    return { ok: false, error: dbMessage(error) };
  }
  revalidatePath("/subscriptions");
  return { ok: true };
}

const couponSchema = z.object({
  id: z.uuid().nullable(),
  code: z.string().trim().max(40),
  kind: z.enum(["coupon", "referral"]),
  planId: z.uuid(),
  days: z.number().int().min(1).max(3650),
  maxRedemptions: z.number().int().min(1).max(1_000_000).nullable(),
  maxPerUser: z.number().int().min(1).max(20),
  ownerEmail: z.string().trim().max(254),
  rewardDays: z.number().int().min(0).max(3650),
  active: z.boolean(),
  startsAt: z.string().nullable(),
  endsAt: z.string().nullable(),
  note: z.string().trim().max(300),
});
export type CouponInput = z.input<typeof couponSchema>;

export async function saveCoupon(input: CouponInput): Promise<ActionResult> {
  const guard = await actionGuard("subscriptions.write");
  if ("error" in guard) return guard.error;
  const parsed = couponSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  const p = parsed.data;
  if (p.kind === "referral" && !p.ownerEmail) return { ok: false, error: "Referral codes need the owner’s email." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_save_coupon", {
    p_id: (p.id ?? null) as unknown as string,
    p_code: p.code,
    p_kind: p.kind,
    p_plan: p.planId,
    p_duration_days: p.days,
    p_max_redemptions: (p.maxRedemptions ?? null) as unknown as number,
    p_max_per_user: p.maxPerUser,
    p_owner_email: p.ownerEmail,
    p_reward_days: p.rewardDays,
    p_is_active: p.active,
    p_starts_at: (p.startsAt ?? null) as unknown as string,
    p_ends_at: (p.endsAt ?? null) as unknown as string,
    p_note: p.note,
  });
  if (error) {
    if (error.code === "P0002") return { ok: false, error: error.message.includes("plan") ? "Plan not found." : "No user with that email." };
    if (error.code === "23505") return { ok: false, error: "That code already exists, or this account already has a referral code." };
    return { ok: false, error: dbMessage(error) };
  }
  revalidatePath("/subscriptions");
  return { ok: true };
}

export async function setCouponActive(id: string, active: boolean): Promise<ActionResult> {
  const guard = await actionGuard("subscriptions.write");
  if ("error" in guard) return guard.error;
  if (!z.uuid().safeParse(id).success) return { ok: false, error: "Invalid request." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_set_coupon_active", { p_id: id, p_active: active });
  if (error) {
    if (error.code === "P0002") return { ok: false, error: "Coupon not found." };
    return { ok: false, error: dbMessage(error) };
  }
  revalidatePath("/subscriptions");
  return { ok: true };
}

const referralSettingsSchema = z.object({
  enabled: z.boolean(),
  planId: z.uuid().nullable(),
  days: z.number().int().min(1).max(3650),
  rewardDays: z.number().int().min(0).max(3650),
  maxRedemptions: z.number().int().min(1).max(100_000).nullable(),
});

export async function saveReferralSettings(input: z.input<typeof referralSettingsSchema>): Promise<ActionResult> {
  const guard = await actionGuard("subscriptions.write");
  if ("error" in guard) return guard.error;
  const parsed = referralSettingsSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  const p = parsed.data;
  if (p.enabled && !p.planId) return { ok: false, error: "Pick a plan for referrals." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_save_coupon_settings", {
    p_referrals_enabled: p.enabled,
    p_referral_plan: (p.planId ?? null) as unknown as string,
    p_referral_days: p.days,
    p_referral_reward_days: p.rewardDays,
    p_referral_max_redemptions: (p.maxRedemptions ?? null) as unknown as number,
  });
  if (error) return { ok: false, error: dbMessage(error) };
  revalidatePath("/subscriptions");
  return { ok: true };
}

export async function revokeEntitlement(userId: string, note?: string): Promise<ActionResult> {
  const guard = await actionGuard("subscriptions.write");
  if ("error" in guard) return guard.error;
  if (!z.uuid().safeParse(userId).success) return { ok: false, error: "Invalid request." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_revoke_entitlement", { p_user: userId, p_note: note || undefined });
  if (error) {
    if (error.code === "P0002") return { ok: false, error: "There is no grant to revoke." };
    return { ok: false, error: dbMessage(error) };
  }
  revalidatePath("/subscriptions");
  return { ok: true };
}
