import "server-only";

import { createClient } from "@supabase/supabase-js";
import { cacheLife, cacheTag } from "next/cache";

/**
 * Everything on the website comes from Supabase (admin → Website). Reads use
 * the public key: RLS returns only published rows. Results are cached under
 * the "site" tag; the admin calls /api/revalidate after each save, so edits
 * appear within seconds (and at the latest after the cache life below).
 */

export type Link = { label: string; href: string };
export type Item = { icon?: string; title?: string; text?: string; image?: string; value?: string };

export type SiteSettings = {
  status: "live" | "coming_soon" | "maintenance";
  site_name: string;
  tagline: string | null;
  logo_url: string | null;
  favicon_url: string | null;
  og_image_url: string | null;
  contact_email: string | null;
  theme: Partial<Record<"background" | "surface" | "surfaceElevated" | "primary" | "text" | "muted" | "border", string>>;
  nav: Link[];
  footer: { disclaimer?: string; links?: Link[] };
  socials: { platform: string; url: string }[];
  seo: { title?: string; description?: string; keywords?: string[] };
  coming_soon: { title?: string; text?: string; launch_at?: string | null; show_countdown?: boolean; show_waitlist?: boolean };
  announcement: { enabled?: boolean; text?: string; href?: string };
  /** AFTVnews "Downloader" app code for Fire TV / Android TV installs. */
  downloader: { enabled?: boolean; code?: string; url?: string };
};

export type SectionKind = "hero" | "features" | "panels" | "devices" | "steps" | "showcase" | "stats" | "faq" | "cta" | "text";

export type Section = {
  id: string;
  kind: SectionKind;
  eyebrow: string | null;
  title: string | null;
  subtitle: string | null;
  body: string | null;
  image_url: string | null;
  cta_label: string | null;
  cta_href: string | null;
  cta2_label: string | null;
  cta2_href: string | null;
  items: Item[];
};

export type SitePage = {
  slug: string;
  title: string;
  body: string;
  seo_title: string | null;
  seo_description: string | null;
  in_footer: boolean;
  updated_at: string;
};

export type AppDownload = {
  id: string;
  platform: "android" | "android_tv" | "ios" | "windows" | "macos" | "web";
  label: string;
  version: string | null;
  file_url: string | null;
  store_url: string | null;
  size_bytes: number | null;
  sha256: string | null;
  min_os: string | null;
  release_notes: string | null;
  is_primary: boolean;
  updated_at: string;
};

/** Built-in fallback so the site never breaks if a field is empty. */
export const DEFAULT_SETTINGS: SiteSettings = {
  status: "live",
  site_name: "Onn Player",
  tagline: "Your panel. Every screen.",
  logo_url: null,
  favicon_url: null,
  og_image_url: null,
  contact_email: null,
  theme: {},
  nav: [],
  footer: {},
  socials: [],
  seo: {},
  coming_soon: {},
  announcement: {},
  downloader: {},
};

function db() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) throw new Error("NEXT_PUBLIC_SUPABASE_URL / NEXT_PUBLIC_SUPABASE_ANON_KEY are not set");
  return createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
}

export const SITE_TAG = "site";

function cached() {
  cacheTag(SITE_TAG);
  // Fresh for 5 min, then refreshed in the background; admin saves refresh at once.
  cacheLife({ stale: 60, revalidate: 300, expire: 86400 });
}

export async function getSettings(): Promise<SiteSettings> {
  "use cache";
  cached();
  const { data, error } = await db()
    .from("site_settings")
    .select("status,site_name,tagline,logo_url,favicon_url,og_image_url,contact_email,theme,nav,footer,socials,seo,coming_soon,announcement,downloader")
    .eq("id", 1)
    .maybeSingle();
  if (error || !data) return DEFAULT_SETTINGS;
  return { ...DEFAULT_SETTINGS, ...(data as Partial<SiteSettings>) } as SiteSettings;
}

export async function getSections(page = "home"): Promise<Section[]> {
  "use cache";
  cached();
  const { data } = await db()
    .from("site_sections")
    .select("id,kind,eyebrow,title,subtitle,body,image_url,cta_label,cta_href,cta2_label,cta2_href,items")
    .eq("page", page)
    .eq("is_enabled", true)
    .order("sort_order");
  return (data ?? []) as Section[];
}

export async function getPages(): Promise<SitePage[]> {
  "use cache";
  cached();
  const { data } = await db()
    .from("site_pages")
    .select("slug,title,body,seo_title,seo_description,in_footer,updated_at")
    .eq("is_published", true)
    .order("sort_order");
  return (data ?? []) as SitePage[];
}

export async function getPage(slug: string): Promise<SitePage | null> {
  return (await getPages()).find((p) => p.slug === slug) ?? null;
}

export async function getDownloads(): Promise<AppDownload[]> {
  "use cache";
  cached();
  const { data } = await db()
    .from("app_downloads")
    .select("id,platform,label,version,file_url,store_url,size_bytes,sha256,min_os,release_notes,is_primary,updated_at")
    .eq("is_published", true)
    .order("sort_order");
  return (data ?? []) as AppDownload[];
}

/** Absolute site URL for SEO (canonical, sitemap, OpenGraph). */
export function siteUrl(): string {
  return (process.env.NEXT_PUBLIC_SITE_URL ?? "https://onnplayer.com").replace(/\/$/, "");
}

/** Pages that stay reachable while the site is "coming soon" (store listings link to them). */
export const ALWAYS_OPEN = new Set(["privacy", "terms", "contact", "delete-account"]);

export function formatBytes(n: number | null): string | null {
  if (!n) return null;
  const mb = n / (1024 * 1024);
  return mb >= 1 ? `${mb.toFixed(mb >= 100 ? 0 : 1)} MB` : `${Math.round(n / 1024)} KB`;
}

/** Copyright year (cached for a day: Cache Components forbids a bare clock in prerendered code). */
export async function currentYear(): Promise<number> {
  "use cache";
  cacheLife("days");
  return new Date().getFullYear();
}
