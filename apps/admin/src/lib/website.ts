import "server-only";

/**
 * Tells the public website (apps/web) to drop its cached content so a save
 * shows within seconds. Server to server with a shared secret; without the
 * env vars the site still refreshes by itself within ~5 minutes.
 */
export async function revalidateWebsite(): Promise<void> {
  const url = process.env.WEBSITE_URL;
  const secret = process.env.WEBSITE_REVALIDATE_SECRET;
  if (!url || !secret) return;
  try {
    await fetch(`${url.replace(/\/$/, "")}/api/revalidate`, {
      method: "POST",
      headers: { authorization: `Bearer ${secret}` },
      signal: AbortSignal.timeout(5000),
      cache: "no-store",
    });
  } catch {
    // The site refreshes on its own schedule; never fail an admin save for this.
  }
}

export const WEBSITE_URL = process.env.WEBSITE_URL ?? "https://onnplayer.com";
