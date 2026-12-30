"use server";

import { createClient } from "@supabase/supabase-js";
import { z } from "zod";

export type WaitlistState = { ok: boolean; message: string } | null;

const email = z.email().max(254);

/** Coming-soon sign-up: goes only through the rate-limited join_waitlist RPC. */
export async function joinWaitlist(_prev: WaitlistState, form: FormData): Promise<WaitlistState> {
  const parsed = email.safeParse(String(form.get("email") ?? "").trim());
  if (!parsed.success) return { ok: false, message: "Enter a valid e-mail address." };
  // Honeypot: bots fill every field.
  if (String(form.get("company") ?? "") !== "") return { ok: true, message: "Thanks! We'll let you know." };
  const db = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { error } = await db.rpc("join_waitlist", { p_email: parsed.data, p_source: "coming_soon" });
  if (error) return { ok: false, message: "Could not save that right now. Please try again in a moment." };
  return { ok: true, message: "Thanks! We'll let you know the day it launches." };
}
