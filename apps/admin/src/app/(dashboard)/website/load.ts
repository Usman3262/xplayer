import "server-only";

import { createClient } from "@/lib/supabase/server";

import type { SiteSettingsInput } from "./actions";

type Json = Record<string, unknown>;
const str = (v: unknown) => (typeof v === "string" ? v : "");
const arr = <T,>(v: unknown): T[] => (Array.isArray(v) ? (v as T[]) : []);
const obj = (v: unknown): Json => (v && typeof v === "object" && !Array.isArray(v) ? (v as Json) : {});

const THEME = { background: "#000000", surface: "#141414", surfaceElevated: "#262626", primary: "#E3121F", text: "#FFFFFF", muted: "#A6A6A6", border: "#2E2E2E" };

/** site_settings row → the editor's full input (every field filled). */
export async function loadSiteSettings(): Promise<SiteSettingsInput | null> {
  const { data, error } = await (await createClient())
    .from("site_settings")
    .select("status,site_name,tagline,logo_url,favicon_url,og_image_url,contact_email,theme,nav,footer,socials,seo,coming_soon,announcement")
    .eq("id", 1)
    .maybeSingle();
  if (error || !data) return null;
  const theme = obj(data.theme);
  const footer = obj(data.footer);
  const seo = obj(data.seo);
  const cs = obj(data.coming_soon);
  const an = obj(data.announcement);
  return {
    status: data.status as SiteSettingsInput["status"],
    site_name: data.site_name,
    tagline: str(data.tagline),
    logo_url: str(data.logo_url),
    favicon_url: str(data.favicon_url),
    og_image_url: str(data.og_image_url),
    contact_email: str(data.contact_email),
    theme: Object.fromEntries(Object.entries(THEME).map(([k, d]) => [k, /^#[0-9a-fA-F]{6}$/.test(str(theme[k])) ? str(theme[k]) : d])) as SiteSettingsInput["theme"],
    nav: arr<{ label: string; href: string }>(data.nav),
    footer: { disclaimer: str(footer.disclaimer), links: arr<{ label: string; href: string }>(footer.links) },
    socials: arr<{ platform: string; url: string }>(data.socials),
    seo: { title: str(seo.title), description: str(seo.description), keywords: arr<string>(seo.keywords).filter((k) => typeof k === "string") },
    coming_soon: {
      title: str(cs.title),
      text: str(cs.text),
      launch_at: str(cs.launch_at),
      show_countdown: cs.show_countdown === true,
      show_waitlist: cs.show_waitlist !== false,
    },
    announcement: { enabled: an.enabled === true, text: str(an.text), href: str(an.href) },
  };
}
