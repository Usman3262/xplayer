import { revalidateTag } from "next/cache";
import { type NextRequest, NextResponse } from "next/server";

import { SITE_TAG } from "@/lib/site";

/**
 * Called by the admin panel after each website save (server to server, with
 * the shared secret) so changes show within seconds.
 */
export async function POST(req: NextRequest) {
  const secret = process.env.REVALIDATE_SECRET;
  if (!secret || req.headers.get("authorization") !== `Bearer ${secret}`) {
    return NextResponse.json({ ok: false }, { status: 401 });
  }
  revalidateTag(SITE_TAG, { expire: 0 });
  return NextResponse.json({ ok: true });
}
