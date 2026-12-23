"use server";

import { revalidatePath } from "next/cache";
import { z } from "zod";

import { actionGuard, type ActionResult } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";

const replyInput = z.object({
  id: z.uuid(),
  body: z.string().trim().min(1, "Write a reply").max(2000),
});
const statusInput = z.object({
  id: z.uuid(),
  status: z.enum(["open", "replied", "closed"]),
});

export async function replySupportTicket(raw: { id: string; body: string }): Promise<ActionResult> {
  const guard = await actionGuard("support.write");
  if ("error" in guard) return guard.error;
  const parsed = replyInput.safeParse(raw);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the reply." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_reply_support_ticket", { p_id: parsed.data.id, p_body: parsed.data.body });
  if (error) return { ok: false, error: "The reply could not be saved. Try again." };
  revalidatePath("/support");
  return { ok: true };
}

export async function setSupportStatus(raw: { id: string; status: string }): Promise<ActionResult> {
  const guard = await actionGuard("support.write");
  if ("error" in guard) return guard.error;
  const parsed = statusInput.safeParse(raw);
  if (!parsed.success) return { ok: false, error: "Invalid status." };
  const supabase = await createClient();
  const { error } = await supabase.rpc("admin_set_support_status", { p_id: parsed.data.id, p_status: parsed.data.status });
  if (error) return { ok: false, error: "The status could not be saved. Try again." };
  revalidatePath("/support");
  return { ok: true };
}
