import type { MetadataRoute } from "next";

import { getSettings } from "@/lib/site";

export default async function manifest(): Promise<MetadataRoute.Manifest> {
  const s = await getSettings();
  return {
    name: s.site_name,
    short_name: s.site_name,
    description: s.seo?.description ?? s.tagline ?? undefined,
    start_url: "/",
    display: "standalone",
    background_color: s.theme?.background ?? "#000000",
    theme_color: s.theme?.background ?? "#000000",
    icons: [{ src: "/icon", sizes: "512x512", type: "image/png" }],
  };
}
