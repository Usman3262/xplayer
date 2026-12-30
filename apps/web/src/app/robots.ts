import type { MetadataRoute } from "next";

import { getSettings, siteUrl } from "@/lib/site";

export default async function robots(): Promise<MetadataRoute.Robots> {
  const s = await getSettings();
  return {
    // Coming soon / maintenance: keep search engines out until launch.
    rules: s.status === "live" ? { userAgent: "*", allow: "/", disallow: ["/api/"] } : { userAgent: "*", disallow: "/" },
    sitemap: `${siteUrl()}/sitemap.xml`,
    host: siteUrl(),
  };
}
