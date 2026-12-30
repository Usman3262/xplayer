import type { MetadataRoute } from "next";

import { getPages, getSettings, siteUrl } from "@/lib/site";

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const [settings, pages] = await Promise.all([getSettings(), getPages()]);
  const base = siteUrl();
  const open = settings.status === "live";
  return [
    ...(open
      ? [
          { url: `${base}/`, changeFrequency: "weekly" as const, priority: 1 },
          { url: `${base}/download`, changeFrequency: "weekly" as const, priority: 0.9 },
        ]
      : []),
    ...pages.map((p) => ({ url: `${base}/${p.slug}`, lastModified: new Date(p.updated_at), changeFrequency: "monthly" as const, priority: 0.4 })),
  ];
}
