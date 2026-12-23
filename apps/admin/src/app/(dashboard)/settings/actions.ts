"use server";

import { revalidatePath } from "next/cache";
import { z } from "zod";

import { getAdminGate, type ActionResult } from "@/lib/auth";
import { dbMessage } from "@/lib/db-errors";
import { createClient } from "@/lib/supabase/server";

const settingChange = z.object({
  key: z.string().regex(/^[a-z_]+(\.[a-z_]+)+$/),
  value: z.union([z.string().max(1000), z.number(), z.boolean(), z.array(z.string().max(100)).max(50)]),
});

/** Save settings from the Settings page. Security keys still need settings.write in the DB. */
export async function savePlatformSettings(
  changes: { key: string; value: string | number | boolean | string[] }[],
): Promise<ActionResult> {
  const gate = await getAdminGate();
  if (gate.status === "mfa_required") return { ok: false, error: "Enter your two-factor code first." };
  if (gate.status === "setup_2fa") return { ok: false, error: "Turn on two-factor sign-in first (My account)." };
  if (gate.status !== "ok") return { ok: false, error: "Please sign in again." };
  if (!gate.admin.can("settings.write") && !gate.admin.can("customization.write")) {
    return { ok: false, error: "You don't have permission for this." };
  }
  const parsed = z.array(settingChange).min(1).max(50).safeParse(changes);
  if (!parsed.success) return { ok: false, error: "Invalid settings." };

  const supabase = await createClient();
  const results = await Promise.all(
    parsed.data.map((c) => supabase.from("app_settings").update({ value: c.value }, { count: "exact" }).eq("key", c.key)),
  );
  const failed = results.find((r) => r.error);
  if (failed?.error) return { ok: false, error: dbMessage(failed.error) };
  if (results.some((r) => !r.count)) return { ok: false, error: "Some settings could not be saved (missing permission)." };
  revalidatePath("/settings");
  revalidatePath("/customization", "layout");
  return { ok: true };
}
