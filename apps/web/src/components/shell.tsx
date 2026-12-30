import type { ReactNode } from "react";

import { getPages, getSettings } from "@/lib/site";

import { Announcement, Footer, Header } from "./chrome";
import { ComingSoon } from "./coming-soon";

/**
 * Page frame. While the admin has the site on "coming soon" / "maintenance",
 * every page shows that screen instead — except [alwaysOpen] pages (privacy,
 * terms, contact: store listings must reach them).
 */
export async function Shell({ children, alwaysOpen = false }: { children: ReactNode; alwaysOpen?: boolean }) {
  const [settings, pages] = await Promise.all([getSettings(), getPages()]);
  if (settings.status !== "live" && !alwaysOpen) return <ComingSoon settings={settings} />;
  return (
    <>
      <Announcement settings={settings} />
      <Header settings={settings} />
      <main id="content">{children}</main>
      <Footer settings={settings} pages={pages} />
    </>
  );
}
