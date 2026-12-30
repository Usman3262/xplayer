"use client";

import { ExternalLink, Plus, Trash2 } from "lucide-react";
import { useState, useTransition } from "react";
import { toast } from "sonner";

import { ImageUpload } from "@/components/customization/image-upload";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { Textarea } from "@/components/ui/textarea";
import { toLocalInput } from "@/lib/dates";
import { cn } from "@/lib/utils";

import { saveSiteSettings, type SiteSettingsInput } from "./actions";

type LinkRow = { label: string; href: string };

const THEME_FIELDS: { key: keyof SiteSettingsInput["theme"]; label: string }[] = [
  { key: "background", label: "Page background" },
  { key: "surface", label: "Cards" },
  { key: "surfaceElevated", label: "Raised cards" },
  { key: "primary", label: "Accent (buttons)" },
  { key: "text", label: "Text" },
  { key: "muted", label: "Secondary text" },
  { key: "border", label: "Borders" },
];

const STATUS: { value: SiteSettingsInput["status"]; title: string; text: string }[] = [
  { value: "live", title: "Live", text: "The full website is public and indexed by search engines." },
  { value: "coming_soon", title: "Coming soon", text: "Every page shows the coming-soon screen (privacy, terms and contact stay open). Not indexed." },
  { value: "maintenance", title: "Maintenance", text: "Every page shows “We'll be right back”. Not indexed." },
];

function Card({ title, description, children }: { title: string; description?: string; children: React.ReactNode }) {
  return (
    <section className="panel space-y-5 p-6">
      <div>
        <h2 className="text-lg font-semibold tracking-tight">{title}</h2>
        {description ? <p className="text-muted-foreground text-sm">{description}</p> : null}
      </div>
      {children}
    </section>
  );
}

function Field({ label, hint, children, className }: { label: string; hint?: string; children: React.ReactNode; className?: string }) {
  return (
    <div className={cn("space-y-1.5", className)}>
      <Label>{label}</Label>
      {children}
      {hint ? <p className="text-muted-foreground text-xs">{hint}</p> : null}
    </div>
  );
}

function Links({ value, onChange, disabled, max }: { value: LinkRow[]; onChange: (v: LinkRow[]) => void; disabled: boolean; max: number }) {
  return (
    <div className="space-y-2">
      {value.map((l, i) => (
        <div key={i} className="flex gap-2">
          <Input placeholder="Label" value={l.label} disabled={disabled} onChange={(e) => onChange(value.map((x, j) => (j === i ? { ...x, label: e.target.value } : x)))} />
          <Input placeholder="/download, /#faq or https://…" value={l.href} disabled={disabled} onChange={(e) => onChange(value.map((x, j) => (j === i ? { ...x, href: e.target.value } : x)))} />
          <Button variant="ghost" size="icon" disabled={disabled} aria-label="Remove link" onClick={() => onChange(value.filter((_, j) => j !== i))}>
            <Trash2 className="size-4" />
          </Button>
        </div>
      ))}
      <Button variant="outline" size="sm" disabled={disabled || value.length >= max} onClick={() => onChange([...value, { label: "", href: "" }])}>
        <Plus className="size-4" /> Add link
      </Button>
    </div>
  );
}

/**
 * Website settings (one row). `mode` picks which part shows; Save always
 * sends the whole row, validated on the server.
 */
export function SettingsEditor({ initial, canWrite, mode, siteUrl }: { initial: SiteSettingsInput; canWrite: boolean; mode: "status" | "brand"; siteUrl: string }) {
  const [v, setV] = useState<SiteSettingsInput>(initial);
  const [pending, start] = useTransition();
  const dirty = JSON.stringify(v) !== JSON.stringify(initial);
  const off = !canWrite || pending;
  const set = <K extends keyof SiteSettingsInput>(k: K, value: SiteSettingsInput[K]) => setV((p) => ({ ...p, [k]: value }));

  const save = () =>
    start(async () => {
      const res = await saveSiteSettings(v);
      if (res.ok) toast.success("Saved. The website updates within a few seconds.");
      else toast.error(res.error);
    });

  const saveBar = (
    <div className="bg-background/90 sticky bottom-0 z-10 flex flex-wrap items-center justify-between gap-3 border-t py-4 backdrop-blur">
      <a href={siteUrl} target="_blank" rel="noopener noreferrer" className="text-muted-foreground inline-flex items-center gap-1.5 text-sm hover:underline">
        Open the website <ExternalLink className="size-3.5" />
      </a>
      <div className="flex gap-2">
        <Button variant="ghost" disabled={!dirty || pending} onClick={() => setV(initial)}>
          Undo changes
        </Button>
        <Button className="rounded-full" disabled={!dirty || off} onClick={save}>
          {pending ? "Saving…" : "Save"}
        </Button>
      </div>
    </div>
  );

  if (mode === "status") {
    return (
      <div className="space-y-6">
        <Card title="Website status" description="What visitors see on onnplayer.com.">
          <div className="grid gap-3 md:grid-cols-3">
            {STATUS.map((s) => (
              <button
                key={s.value}
                type="button"
                disabled={off}
                onClick={() => set("status", s.value)}
                className={cn("rounded-xl border p-4 text-left transition", v.status === s.value ? "border-primary bg-primary/5 ring-primary/30 ring-2" : "hover:bg-muted/40")}
              >
                <p className="font-semibold">{s.title}</p>
                <p className="text-muted-foreground mt-1 text-xs">{s.text}</p>
              </button>
            ))}
          </div>
        </Card>
        <Card title="Coming-soon screen" description="Shown while the status is “Coming soon”.">
          <div className="grid gap-4 md:grid-cols-2">
            <Field label="Title">
              <Input value={v.coming_soon.title} disabled={off} maxLength={120} onChange={(e) => set("coming_soon", { ...v.coming_soon, title: e.target.value })} />
            </Field>
            <Field label="Launch date (optional)" hint="Shown as a countdown when turned on below.">
              <Input
                type="datetime-local"
                value={v.coming_soon.launch_at ? toLocalInput(v.coming_soon.launch_at) : ""}
                disabled={off}
                onChange={(e) => set("coming_soon", { ...v.coming_soon, launch_at: e.target.value ? new Date(e.target.value).toISOString() : "" })}
              />
            </Field>
            <Field label="Text" className="md:col-span-2">
              <Textarea rows={3} value={v.coming_soon.text} disabled={off} maxLength={500} onChange={(e) => set("coming_soon", { ...v.coming_soon, text: e.target.value })} />
            </Field>
            <label className="flex items-center gap-3 text-sm">
              <Switch checked={v.coming_soon.show_countdown} disabled={off} onCheckedChange={(c) => set("coming_soon", { ...v.coming_soon, show_countdown: c })} />
              Show the countdown
            </label>
            <label className="flex items-center gap-3 text-sm">
              <Switch checked={v.coming_soon.show_waitlist} disabled={off} onCheckedChange={(c) => set("coming_soon", { ...v.coming_soon, show_waitlist: c })} />
              Collect e-mails (“Notify me”)
            </label>
          </div>
        </Card>
        <Card title="Announcement bar" description="A thin red bar above the menu on every page (e.g. “Version 6.1 is out”).">
          <label className="flex items-center gap-3 text-sm">
            <Switch checked={v.announcement.enabled} disabled={off} onCheckedChange={(c) => set("announcement", { ...v.announcement, enabled: c })} />
            Show the announcement
          </label>
          <div className="grid gap-4 md:grid-cols-2">
            <Field label="Text">
              <Input value={v.announcement.text} disabled={off} maxLength={160} onChange={(e) => set("announcement", { ...v.announcement, text: e.target.value })} />
            </Field>
            <Field label="Link (optional)">
              <Input value={v.announcement.href} placeholder="/download" disabled={off} onChange={(e) => set("announcement", { ...v.announcement, href: e.target.value })} />
            </Field>
          </div>
        </Card>
        {saveBar}
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <Card title="Brand" description="Name, logo and images used across the website.">
        <div className="grid gap-4 md:grid-cols-2">
          <Field label="Site name">
            <Input value={v.site_name} disabled={off} maxLength={60} onChange={(e) => set("site_name", e.target.value)} />
          </Field>
          <Field label="Tagline">
            <Input value={v.tagline} disabled={off} maxLength={160} onChange={(e) => set("tagline", e.target.value)} />
          </Field>
          <Field label="Contact e-mail (footer)">
            <Input type="email" value={v.contact_email} disabled={off} onChange={(e) => set("contact_email", e.target.value)} />
          </Field>
        </div>
        <div className="grid gap-6 md:grid-cols-3">
          <Field label="Logo" hint="Empty = the built-in Onn mark + name.">
            <ImageUpload folder="site" aspect="aspect-[3/1]" value={v.logo_url || null} onChange={(u) => set("logo_url", u ?? "")} />
          </Field>
          <Field label="Favicon / app icon" hint="Square, 512×512 PNG. Empty = built-in.">
            <ImageUpload folder="site" aspect="aspect-square" value={v.favicon_url || null} onChange={(u) => set("favicon_url", u ?? "")} />
          </Field>
          <Field label="Share image" hint="1200×630, shown when the link is shared. Empty = generated.">
            <ImageUpload folder="site" aspect="aspect-[1200/630]" value={v.og_image_url || null} onChange={(u) => set("og_image_url", u ?? "")} />
          </Field>
        </div>
      </Card>

      <Card title="Colours" description="The website's theme. Defaults match the app.">
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {THEME_FIELDS.map((f) => (
            <Field key={f.key} label={f.label}>
              <div className="flex gap-2">
                <input
                  type="color"
                  aria-label={f.label}
                  value={v.theme[f.key]}
                  disabled={off}
                  onChange={(e) => set("theme", { ...v.theme, [f.key]: e.target.value.toUpperCase() })}
                  className="h-9 w-12 cursor-pointer rounded border"
                />
                <Input value={v.theme[f.key]} disabled={off} maxLength={7} onChange={(e) => set("theme", { ...v.theme, [f.key]: e.target.value })} />
              </div>
            </Field>
          ))}
        </div>
      </Card>

      <Card title="Menu" description="Links in the top menu (a “Get the app” button is always added).">
        <Links value={v.nav} onChange={(n) => set("nav", n)} disabled={off} max={10} />
      </Card>

      <Card title="Footer">
        <Field label="Disclaimer" hint="Small print at the bottom of every page.">
          <Textarea rows={3} value={v.footer.disclaimer} disabled={off} maxLength={1200} onChange={(e) => set("footer", { ...v.footer, disclaimer: e.target.value })} />
        </Field>
        <Field label="Footer links" hint="Published pages marked “in footer” are added automatically.">
          <Links value={v.footer.links} onChange={(n) => set("footer", { ...v.footer, links: n })} disabled={off} max={12} />
        </Field>
        <Field label="Social links">
          <div className="space-y-2">
            {v.socials.map((s, i) => (
              <div key={i} className="flex gap-2">
                <Input placeholder="Telegram, YouTube…" value={s.platform} disabled={off} onChange={(e) => set("socials", v.socials.map((x, j) => (j === i ? { ...x, platform: e.target.value } : x)))} />
                <Input placeholder="https://…" value={s.url} disabled={off} onChange={(e) => set("socials", v.socials.map((x, j) => (j === i ? { ...x, url: e.target.value } : x)))} />
                <Button variant="ghost" size="icon" disabled={off} aria-label="Remove" onClick={() => set("socials", v.socials.filter((_, j) => j !== i))}>
                  <Trash2 className="size-4" />
                </Button>
              </div>
            ))}
            <Button variant="outline" size="sm" disabled={off || v.socials.length >= 10} onClick={() => set("socials", [...v.socials, { platform: "", url: "" }])}>
              <Plus className="size-4" /> Add social link
            </Button>
          </div>
        </Field>
      </Card>

      <Card title="SEO" description="How the site appears in Google and when shared.">
        <Field label={`Title (${v.seo.title.length}/70)`} hint="Empty = “Site name – tagline”.">
          <Input value={v.seo.title} disabled={off} maxLength={70} onChange={(e) => set("seo", { ...v.seo, title: e.target.value })} />
        </Field>
        <Field label={`Description (${v.seo.description.length}/170)`}>
          <Textarea rows={2} value={v.seo.description} disabled={off} maxLength={170} onChange={(e) => set("seo", { ...v.seo, description: e.target.value })} />
        </Field>
        <Field label="Keywords" hint="Comma separated.">
          <Input
            value={v.seo.keywords.join(", ")}
            disabled={off}
            onChange={(e) => set("seo", { ...v.seo, keywords: e.target.value.split(",").map((k) => k.trim()).filter(Boolean).slice(0, 20) })}
          />
        </Field>
        <div className="bg-muted/30 rounded-xl border p-4">
          <p className="text-muted-foreground text-xs">Google preview</p>
          <p className="mt-1 truncate text-[#8ab4f8]">{v.seo.title || `${v.site_name} – ${v.tagline}`}</p>
          <p className="text-muted-foreground line-clamp-2 text-sm">{v.seo.description || v.tagline}</p>
        </div>
      </Card>
      {saveBar}
    </div>
  );
}
