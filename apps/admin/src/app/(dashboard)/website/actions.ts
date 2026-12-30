"use server";

import { revalidatePath } from "next/cache";
import { z } from "zod";

import { actionGuard, type ActionResult } from "@/lib/auth";
import { dbMessage } from "@/lib/db-errors";
import { createClient } from "@/lib/supabase/server";
import { revalidateWebsite } from "@/lib/website";

const PERM = "website.write";
const hex = z.string().regex(/^#[0-9a-fA-F]{6}$/, "Colours must be #RRGGBB");
const httpsOrEmpty = (label: string) =>
  z.string().trim().max(500).refine((v) => v === "" || v.startsWith("https://"), `${label} must be an https URL`);
// Links: site paths (/download, /#faq), https, or mailto.
const href = z.string().trim().max(500).refine((v) => v === "" || /^(\/|https:\/\/|mailto:)/.test(v), "Links must start with /, https:// or mailto:");
const link = z.object({ label: z.string().trim().min(1, "Every link needs a label").max(40), href: href.refine((v) => v !== "", "Every link needs an address") });
const nullIfEmpty = (v: string) => (v.trim() === "" ? null : v.trim());

async function done(paths: string[]) {
  for (const p of paths) revalidatePath(p);
  await revalidateWebsite();
}

// ── Site settings (status, brand, theme, nav, footer, SEO, coming soon) ─────

const settingsSchema = z.object({
  status: z.enum(["live", "coming_soon", "maintenance"]),
  site_name: z.string().trim().min(1, "Give the site a name").max(60),
  tagline: z.string().trim().max(160),
  logo_url: httpsOrEmpty("Logo"),
  favicon_url: httpsOrEmpty("Favicon"),
  og_image_url: httpsOrEmpty("Share image"),
  contact_email: z.union([z.literal(""), z.email().max(254)]),
  theme: z.object({
    background: hex, surface: hex, surfaceElevated: hex, primary: hex, text: hex, muted: hex, border: hex,
  }),
  nav: z.array(link).max(10),
  footer: z.object({ disclaimer: z.string().trim().max(1200), links: z.array(link).max(12) }),
  socials: z.array(z.object({ platform: z.string().trim().min(1).max(30), url: httpsOrEmpty("Social link").refine((v) => v !== "", "Add the social link") })).max(10),
  seo: z.object({
    title: z.string().trim().max(70, "SEO title: 70 characters max"),
    description: z.string().trim().max(170, "SEO description: 170 characters max"),
    keywords: z.array(z.string().trim().min(1).max(40)).max(20),
  }),
  coming_soon: z.object({
    title: z.string().trim().max(120),
    text: z.string().trim().max(500),
    launch_at: z.string().trim().max(40),
    show_countdown: z.boolean(),
    show_waitlist: z.boolean(),
  }),
  announcement: z.object({ enabled: z.boolean(), text: z.string().trim().max(160), href }),
});

export type SiteSettingsInput = z.input<typeof settingsSchema>;

export async function saveSiteSettings(input: SiteSettingsInput): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  const parsed = settingsSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  const v = parsed.data;
  const launch = v.coming_soon.launch_at ? new Date(v.coming_soon.launch_at) : null;
  if (launch && Number.isNaN(launch.getTime())) return { ok: false, error: "Launch date is not a valid date." };
  if (v.announcement.enabled && !v.announcement.text) return { ok: false, error: "Write the announcement text or turn it off." };
  const supabase = await createClient();
  const { error, count } = await supabase
    .from("site_settings")
    .update(
      {
        status: v.status,
        site_name: v.site_name,
        tagline: nullIfEmpty(v.tagline),
        logo_url: nullIfEmpty(v.logo_url),
        favicon_url: nullIfEmpty(v.favicon_url),
        og_image_url: nullIfEmpty(v.og_image_url),
        contact_email: nullIfEmpty(v.contact_email),
        theme: v.theme,
        nav: v.nav,
        footer: v.footer,
        socials: v.socials,
        seo: v.seo,
        coming_soon: { ...v.coming_soon, launch_at: launch ? launch.toISOString() : null },
        announcement: v.announcement,
        updated_by: guard.admin.userId,
      },
      { count: "exact" },
    )
    .eq("id", 1);
  if (error) return { ok: false, error: dbMessage(error) };
  if (!count) return { ok: false, error: "Website settings row is missing." };
  await done(["/website", "/website/brand"]);
  return { ok: true };
}

// ── Sections ────────────────────────────────────────────────────────────────

const KINDS = ["hero", "features", "panels", "devices", "steps", "showcase", "stats", "faq", "cta", "text"] as const;
const itemSchema = z.object({
  icon: z.string().trim().max(30).optional(),
  title: z.string().trim().max(160).optional(),
  text: z.string().trim().max(1200).optional(),
  image: httpsOrEmpty("Card image").optional(),
  value: z.string().trim().max(40).optional(),
});
const sectionSchema = z.object({
  page: z.string().regex(/^[a-z0-9-]{1,40}$/),
  kind: z.enum(KINDS),
  eyebrow: z.string().trim().max(60),
  title: z.string().trim().max(160),
  subtitle: z.string().trim().max(600),
  body: z.string().max(20000),
  image_url: httpsOrEmpty("Image"),
  cta_label: z.string().trim().max(40),
  cta_href: href,
  cta2_label: z.string().trim().max(40),
  cta2_href: href,
  items: z.array(itemSchema).max(60),
});
export type SectionInput = z.input<typeof sectionSchema>;
const uuid = z.uuid();

export async function saveSection(id: string | null, input: SectionInput): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  if (id && !uuid.safeParse(id).success) return { ok: false, error: "Invalid section." };
  const parsed = sectionSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  const v = parsed.data;
  const row = {
    page: v.page,
    kind: v.kind,
    eyebrow: nullIfEmpty(v.eyebrow),
    title: nullIfEmpty(v.title),
    subtitle: nullIfEmpty(v.subtitle),
    body: nullIfEmpty(v.body),
    image_url: nullIfEmpty(v.image_url),
    cta_label: nullIfEmpty(v.cta_label),
    cta_href: nullIfEmpty(v.cta_href),
    cta2_label: nullIfEmpty(v.cta2_label),
    cta2_href: nullIfEmpty(v.cta2_href),
    items: v.items.map((it) => Object.fromEntries(Object.entries(it).filter(([, x]) => x !== undefined && x !== ""))),
    updated_by: guard.admin.userId,
  };
  const supabase = await createClient();
  if (id) {
    const { error, count } = await supabase.from("site_sections").update(row, { count: "exact" }).eq("id", id);
    if (error) return { ok: false, error: dbMessage(error) };
    if (!count) return { ok: false, error: "Section not found." };
  } else {
    const { data: last } = await supabase.from("site_sections").select("sort_order").eq("page", v.page).order("sort_order", { ascending: false }).limit(1);
    const { error } = await supabase.from("site_sections").insert({ ...row, sort_order: (last?.[0]?.sort_order ?? 0) + 10 });
    if (error) return { ok: false, error: dbMessage(error) };
  }
  await done(["/website/sections"]);
  return { ok: true };
}

export async function setSectionEnabled(id: string, enabled: boolean): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  if (!uuid.safeParse(id).success) return { ok: false, error: "Invalid section." };
  const { error } = await (await createClient()).from("site_sections").update({ is_enabled: enabled, updated_by: guard.admin.userId }).eq("id", id);
  if (error) return { ok: false, error: dbMessage(error) };
  await done(["/website/sections"]);
  return { ok: true };
}

export async function deleteSection(id: string): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  if (!uuid.safeParse(id).success) return { ok: false, error: "Invalid section." };
  const { error } = await (await createClient()).from("site_sections").delete().eq("id", id);
  if (error) return { ok: false, error: dbMessage(error) };
  await done(["/website/sections"]);
  return { ok: true };
}

/** Swaps the section with its neighbour (up / down) on the same page. */
export async function moveSection(id: string, dir: "up" | "down"): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  if (!uuid.safeParse(id).success) return { ok: false, error: "Invalid section." };
  const supabase = await createClient();
  const { data: me } = await supabase.from("site_sections").select("id,page,sort_order").eq("id", id).maybeSingle();
  if (!me) return { ok: false, error: "Section not found." };
  const q = supabase.from("site_sections").select("id,sort_order").eq("page", me.page);
  const { data: other } = await (dir === "up"
    ? q.lt("sort_order", me.sort_order).order("sort_order", { ascending: false })
    : q.gt("sort_order", me.sort_order).order("sort_order")
  ).limit(1);
  const n = other?.[0];
  if (!n) return { ok: true };
  const a = await supabase.from("site_sections").update({ sort_order: n.sort_order }).eq("id", me.id);
  const b = await supabase.from("site_sections").update({ sort_order: me.sort_order }).eq("id", n.id);
  if (a.error || b.error) return { ok: false, error: dbMessage((a.error ?? b.error)!) };
  await done(["/website/sections"]);
  return { ok: true };
}

// ── Text pages ──────────────────────────────────────────────────────────────

const pageSchema = z.object({
  slug: z.string().trim().regex(/^[a-z0-9-]{1,60}$/, "Address: lowercase letters, numbers and dashes"),
  title: z.string().trim().min(1, "Give the page a title").max(120),
  body: z.string().max(100000),
  seo_title: z.string().trim().max(70),
  seo_description: z.string().trim().max(200),
  is_published: z.boolean(),
  in_footer: z.boolean(),
});
export type PageInput = z.input<typeof pageSchema>;
const RESERVED = new Set(["download", "api", "sitemap.xml", "robots.txt", "icon", "apple-icon", "opengraph-image", "manifest.webmanifest"]);

export async function savePage(originalSlug: string | null, input: PageInput): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  const parsed = pageSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  const v = parsed.data;
  if (RESERVED.has(v.slug)) return { ok: false, error: `"${v.slug}" is used by the site itself. Pick another address.` };
  const row = {
    slug: v.slug,
    title: v.title,
    body: v.body,
    seo_title: nullIfEmpty(v.seo_title),
    seo_description: nullIfEmpty(v.seo_description),
    is_published: v.is_published,
    in_footer: v.in_footer,
    updated_by: guard.admin.userId,
  };
  const supabase = await createClient();
  if (originalSlug) {
    const { error, count } = await supabase.from("site_pages").update(row, { count: "exact" }).eq("slug", originalSlug);
    if (error) return { ok: false, error: dbMessage(error) };
    if (!count) return { ok: false, error: "Page not found." };
  } else {
    const { data: last } = await supabase.from("site_pages").select("sort_order").order("sort_order", { ascending: false }).limit(1);
    const { error } = await supabase.from("site_pages").insert({ ...row, sort_order: (last?.[0]?.sort_order ?? 0) + 10 });
    if (error) return { ok: false, error: error.code === "23505" ? "A page with that address already exists." : dbMessage(error) };
  }
  await done(["/website/pages"]);
  return { ok: true };
}

export async function deletePage(slug: string): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  if (!/^[a-z0-9-]{1,60}$/.test(slug)) return { ok: false, error: "Invalid page." };
  const { error } = await (await createClient()).from("site_pages").delete().eq("slug", slug);
  if (error) return { ok: false, error: dbMessage(error) };
  await done(["/website/pages"]);
  return { ok: true };
}

// ── App downloads ───────────────────────────────────────────────────────────

const downloadSchema = z
  .object({
    platform: z.enum(["android", "android_tv", "ios", "windows", "macos", "web"]),
    label: z.string().trim().min(1, "Give the download a name").max(60),
    version: z.string().trim().max(30),
    version_code: z.number().int().positive().nullable(),
    file_url: httpsOrEmpty("File link"),
    store_url: httpsOrEmpty("Store link"),
    size_mb: z.number().positive().max(10000).nullable(),
    sha256: z.string().trim().toLowerCase().refine((v) => v === "" || /^[0-9a-f]{64}$/.test(v), "SHA-256: 64 hex characters"),
    min_os: z.string().trim().max(40),
    release_notes: z.string().trim().max(4000),
    is_published: z.boolean(),
    is_primary: z.boolean(),
  })
  .refine((v) => v.file_url !== "" || v.store_url !== "", { message: "Add a file link or a store link." });
export type DownloadInput = z.input<typeof downloadSchema>;

export async function saveDownload(id: string | null, input: DownloadInput): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  if (id && !uuid.safeParse(id).success) return { ok: false, error: "Invalid download." };
  const parsed = downloadSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  const v = parsed.data;
  const row = {
    platform: v.platform,
    label: v.label,
    version: nullIfEmpty(v.version),
    version_code: v.version_code,
    file_url: nullIfEmpty(v.file_url),
    store_url: nullIfEmpty(v.store_url),
    size_bytes: v.size_mb ? Math.round(v.size_mb * 1024 * 1024) : null,
    sha256: nullIfEmpty(v.sha256),
    min_os: nullIfEmpty(v.min_os),
    release_notes: nullIfEmpty(v.release_notes),
    is_published: v.is_published,
    is_primary: v.is_primary,
    updated_by: guard.admin.userId,
  };
  const supabase = await createClient();
  if (id) {
    const { error, count } = await supabase.from("app_downloads").update(row, { count: "exact" }).eq("id", id);
    if (error) return { ok: false, error: dbMessage(error) };
    if (!count) return { ok: false, error: "Download not found." };
  } else {
    const { data: last } = await supabase.from("app_downloads").select("sort_order").order("sort_order", { ascending: false }).limit(1);
    const { error } = await supabase.from("app_downloads").insert({ ...row, sort_order: (last?.[0]?.sort_order ?? 0) + 10 });
    if (error) return { ok: false, error: dbMessage(error) };
  }
  await done(["/website/downloads"]);
  return { ok: true };
}

export async function deleteDownload(id: string): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  if (!uuid.safeParse(id).success) return { ok: false, error: "Invalid download." };
  const { error } = await (await createClient()).from("app_downloads").delete().eq("id", id);
  if (error) return { ok: false, error: dbMessage(error) };
  await done(["/website/downloads"]);
  return { ok: true };
}

// ── Downloader code (Fire TV / Android TV installs) ─────────────────────────

const downloaderSchema = z.object({
  enabled: z.boolean(),
  code: z.string().trim().regex(/^\d{0,10}$/, "The Downloader code is digits only"),
  url: z.string().trim().max(200).refine((v) => v === "" || /^https?:\/\//.test(v), "Short link must start with http:// or https://"),
});
export type DownloaderInput = z.input<typeof downloaderSchema>;

export async function saveDownloader(input: DownloaderInput): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  const parsed = downloaderSchema.safeParse(input);
  if (!parsed.success) return { ok: false, error: parsed.error.issues[0]?.message ?? "Check the form." };
  if (parsed.data.enabled && !parsed.data.code) return { ok: false, error: "Enter the code or turn the box off." };
  const { error, count } = await (await createClient())
    .from("site_settings")
    .update({ downloader: parsed.data, updated_by: guard.admin.userId }, { count: "exact" })
    .eq("id", 1);
  if (error) return { ok: false, error: dbMessage(error) };
  if (!count) return { ok: false, error: "Website settings row is missing." };
  await done(["/website/downloads"]);
  return { ok: true };
}

// ── Waitlist ────────────────────────────────────────────────────────────────

export async function deleteWaitlistEntry(id: number): Promise<ActionResult> {
  const guard = await actionGuard(PERM);
  if ("error" in guard) return guard.error;
  if (!Number.isInteger(id) || id <= 0) return { ok: false, error: "Invalid entry." };
  const { error } = await (await createClient()).from("site_waitlist").delete().eq("id", id);
  if (error) return { ok: false, error: dbMessage(error) };
  revalidatePath("/website/waitlist");
  return { ok: true };
}
