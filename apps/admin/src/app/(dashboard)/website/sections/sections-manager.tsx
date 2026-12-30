"use client";

import { ArrowDown, ArrowUp, Pencil, Plus, Trash2 } from "lucide-react";
import { useState, useTransition } from "react";
import { toast } from "sonner";

import { ImageUpload } from "@/components/customization/image-upload";
import { EmptyState } from "@/components/states";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { Textarea } from "@/components/ui/textarea";

import { deleteSection, moveSection, saveSection, setSectionEnabled, type SectionInput } from "../actions";

type Item = { icon?: string; title?: string; text?: string; image?: string; value?: string };

export type SectionRow = {
  id: string;
  page: string;
  kind: SectionInput["kind"];
  is_enabled: boolean;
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

/** What each block is and which fields it uses. */
const KINDS: Record<SectionInput["kind"], { name: string; help: string; items?: { label: string; fields: (keyof Item)[] }; image?: boolean; body?: boolean; ctas?: boolean }> = {
  hero: { name: "Hero (top of page)", help: "Big title, text, two buttons and a phone picture.", image: true, body: true, ctas: true },
  features: { name: "Feature cards", help: "Grid of cards with an icon, title and text.", items: { label: "Cards", fields: ["icon", "title", "text", "image"] }, ctas: true },
  panels: { name: "Panel types", help: "The IPTV services the app supports.", items: { label: "Cards", fields: ["icon", "title", "text"] }, ctas: true },
  devices: { name: "Devices", help: "Platforms the app runs on.", items: { label: "Cards", fields: ["icon", "title", "text"] }, ctas: true },
  steps: { name: "Steps (how it works)", help: "Numbered steps.", items: { label: "Steps", fields: ["title", "text"] } },
  showcase: { name: "Screenshots", help: "A wide image and/or a sideways row of phone screenshots.", image: true, items: { label: "Screenshots", fields: ["image", "title"] } },
  stats: { name: "Numbers", help: "Big figures with a label (e.g. 10,000+ channels).", items: { label: "Figures", fields: ["title", "value"] } },
  faq: { name: "FAQ", help: "Questions that open on tap. Also sent to Google as FAQ data.", items: { label: "Questions", fields: ["title", "text"] } },
  cta: { name: "Call to action", help: "Highlighted box with buttons.", ctas: true },
  text: { name: "Text block", help: "Free text (Markdown).", body: true },
};

const ICONS = ["tv", "film", "download", "zap", "shield", "users", "server", "list", "router", "smartphone", "monitor", "play", "star", "globe", "sparkles"];
const FIELD_LABEL: Record<keyof Item, string> = { icon: "Icon", title: "Title", text: "Text", image: "Image", value: "Figure" };

function toInput(r: SectionRow | null, page: string): SectionInput {
  return {
    page: r?.page ?? page,
    kind: r?.kind ?? "features",
    eyebrow: r?.eyebrow ?? "",
    title: r?.title ?? "",
    subtitle: r?.subtitle ?? "",
    body: r?.body ?? "",
    image_url: r?.image_url ?? "",
    cta_label: r?.cta_label ?? "",
    cta_href: r?.cta_href ?? "",
    cta2_label: r?.cta2_label ?? "",
    cta2_href: r?.cta2_href ?? "",
    items: (r?.items ?? []).map((it) => ({ ...it })),
  };
}

export function SectionsManager({ rows, canWrite }: { rows: SectionRow[]; canWrite: boolean }) {
  const [editing, setEditing] = useState<{ row: SectionRow | null } | null>(null);
  const [pending, start] = useTransition();
  const run = (fn: () => Promise<{ ok: true } | { ok: false; error: string }>, okMsg?: string) =>
    start(async () => {
      const res = await fn();
      if (res.ok) {
        if (okMsg) toast.success(okMsg);
      } else toast.error(res.error);
    });

  return (
    <div className="space-y-4">
      <div className="flex justify-end">
        <Button className="rounded-full" disabled={!canWrite} onClick={() => setEditing({ row: null })}>
          <Plus className="size-4" /> Add block
        </Button>
      </div>
      {rows.length === 0 ? (
        <EmptyState title="No blocks yet" description="Add a hero and some feature cards to build the home page." />
      ) : (
        <ol className="space-y-3">
          {rows.map((r, i) => (
            <li key={r.id} className="panel flex flex-wrap items-center gap-4 p-4">
              <div className="flex flex-col">
                <Button variant="ghost" size="icon" aria-label="Move up" disabled={!canWrite || pending || i === 0} onClick={() => run(() => moveSection(r.id, "up"))}>
                  <ArrowUp className="size-4" />
                </Button>
                <Button variant="ghost" size="icon" aria-label="Move down" disabled={!canWrite || pending || i === rows.length - 1} onClick={() => run(() => moveSection(r.id, "down"))}>
                  <ArrowDown className="size-4" />
                </Button>
              </div>
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2">
                  <Badge variant="secondary">{KINDS[r.kind]?.name ?? r.kind}</Badge>
                  {!r.is_enabled && <Badge variant="outline">Hidden</Badge>}
                  {r.items.length > 0 && <span className="text-muted-foreground text-xs">{r.items.length} items</span>}
                </div>
                <p className="mt-1 truncate font-medium">{r.title || <span className="text-muted-foreground italic">No title</span>}</p>
                {r.subtitle && <p className="text-muted-foreground truncate text-sm">{r.subtitle}</p>}
              </div>
              <label className="flex items-center gap-2 text-sm">
                <Switch checked={r.is_enabled} disabled={!canWrite || pending} onCheckedChange={(c) => run(() => setSectionEnabled(r.id, c), c ? "Block shown" : "Block hidden")} />
                Shown
              </label>
              <Button variant="outline" size="sm" disabled={!canWrite} onClick={() => setEditing({ row: r })}>
                <Pencil className="size-4" /> Edit
              </Button>
              <Button
                variant="ghost"
                size="icon"
                aria-label="Delete block"
                disabled={!canWrite || pending}
                onClick={() => {
                  if (confirm("Delete this block from the website?")) run(() => deleteSection(r.id), "Block deleted");
                }}
              >
                <Trash2 className="size-4" />
              </Button>
            </li>
          ))}
        </ol>
      )}
      {editing && <SectionDialog row={editing.row} onClose={() => setEditing(null)} />}
    </div>
  );
}

function SectionDialog({ row, onClose }: { row: SectionRow | null; onClose: () => void }) {
  const [v, setV] = useState<SectionInput>(toInput(row, "home"));
  const [pending, start] = useTransition();
  const meta = KINDS[v.kind];
  const set = <K extends keyof SectionInput>(k: K, value: SectionInput[K]) => setV((p) => ({ ...p, [k]: value }));
  const items = (v.items ?? []) as Item[];
  const setItem = (i: number, patch: Partial<Item>) => set("items", items.map((it, j) => (j === i ? { ...it, ...patch } : it)));

  return (
    <Dialog open onOpenChange={(o) => !o && onClose()}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-3xl">
        <DialogHeader>
          <DialogTitle>{row ? "Edit block" : "Add block"}</DialogTitle>
          <DialogDescription>{meta.help}</DialogDescription>
        </DialogHeader>
        <div className="space-y-4">
          <div className="grid gap-4 md:grid-cols-2">
            <div className="space-y-1.5">
              <Label>Block type</Label>
              <select className="field w-full" value={v.kind} onChange={(e) => set("kind", e.target.value as SectionInput["kind"])}>
                {Object.entries(KINDS).map(([k, m]) => (
                  <option key={k} value={k}>{m.name}</option>
                ))}
              </select>
            </div>
            <div className="space-y-1.5">
              <Label>Small label above the title</Label>
              <Input value={v.eyebrow} maxLength={60} onChange={(e) => set("eyebrow", e.target.value)} />
            </div>
          </div>
          <div className="space-y-1.5">
            <Label>Title</Label>
            <Input value={v.title} maxLength={160} onChange={(e) => set("title", e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label>Text under the title</Label>
            <Textarea rows={2} value={v.subtitle} maxLength={600} onChange={(e) => set("subtitle", e.target.value)} />
          </div>
          {meta.body && (
            <div className="space-y-1.5">
              <Label>{v.kind === "hero" ? "Small note under the buttons" : "Text (Markdown)"}</Label>
              <Textarea rows={v.kind === "hero" ? 2 : 8} value={v.body} onChange={(e) => set("body", e.target.value)} />
            </div>
          )}
          {meta.image && (
            <div className="space-y-1.5">
              <Label>{v.kind === "hero" ? "Phone screenshot (optional — empty = drawn phone)" : "Wide image (optional)"}</Label>
              <ImageUpload folder="site" aspect={v.kind === "hero" ? "aspect-[9/19.5] max-w-40" : "aspect-video"} value={v.image_url || null} onChange={(u) => set("image_url", u ?? "")} />
            </div>
          )}
          {meta.ctas && (
            <div className="grid gap-4 md:grid-cols-2">
              <div className="space-y-1.5">
                <Label>Main button</Label>
                <Input placeholder="Label" value={v.cta_label} maxLength={40} onChange={(e) => set("cta_label", e.target.value)} />
                <Input placeholder="/download" value={v.cta_href} onChange={(e) => set("cta_href", e.target.value)} />
              </div>
              <div className="space-y-1.5">
                <Label>Second button</Label>
                <Input placeholder="Label" value={v.cta2_label} maxLength={40} onChange={(e) => set("cta2_label", e.target.value)} />
                <Input placeholder="/#features" value={v.cta2_href} onChange={(e) => set("cta2_href", e.target.value)} />
              </div>
            </div>
          )}
          {meta.items && (
            <div className="space-y-3">
              <Label>{meta.items.label}</Label>
              {items.map((it, i) => (
                <div key={i} className="space-y-2 rounded-xl border p-3">
                  <div className="flex items-center justify-between">
                    <span className="text-muted-foreground text-xs">#{i + 1}</span>
                    <div className="flex gap-1">
                      <Button variant="ghost" size="icon" aria-label="Move up" disabled={i === 0} onClick={() => set("items", items.map((x, j) => (j === i - 1 ? items[i] : j === i ? items[i - 1] : x)))}>
                        <ArrowUp className="size-4" />
                      </Button>
                      <Button variant="ghost" size="icon" aria-label="Remove" onClick={() => set("items", items.filter((_, j) => j !== i))}>
                        <Trash2 className="size-4" />
                      </Button>
                    </div>
                  </div>
                  <div className="grid gap-2 md:grid-cols-2">
                    {meta.items!.fields.map((f) =>
                      f === "icon" ? (
                        <select key={f} className="field w-full" value={it.icon ?? ""} onChange={(e) => setItem(i, { icon: e.target.value })}>
                          <option value="">Icon: check</option>
                          {ICONS.map((n) => (
                            <option key={n} value={n}>Icon: {n}</option>
                          ))}
                        </select>
                      ) : f === "text" ? (
                        <Textarea key={f} rows={2} className="md:col-span-2" placeholder={FIELD_LABEL[f]} value={it.text ?? ""} onChange={(e) => setItem(i, { text: e.target.value })} />
                      ) : f === "image" ? (
                        <div key={f} className="md:col-span-2">
                          <ImageUpload folder="site" aspect={v.kind === "showcase" ? "aspect-[9/19.5] max-w-32" : "aspect-video max-w-60"} value={it.image || null} onChange={(u) => setItem(i, { image: u ?? "" })} label="Upload image (optional)" />
                        </div>
                      ) : (
                        <Input key={f} placeholder={FIELD_LABEL[f]} value={(it[f] as string) ?? ""} onChange={(e) => setItem(i, { [f]: e.target.value })} />
                      ),
                    )}
                  </div>
                </div>
              ))}
              <Button variant="outline" size="sm" disabled={items.length >= 60} onClick={() => set("items", [...items, {}])}>
                <Plus className="size-4" /> Add
              </Button>
            </div>
          )}
        </div>
        <DialogFooter>
          <Button variant="ghost" onClick={onClose}>Cancel</Button>
          <Button
            disabled={pending}
            onClick={() =>
              start(async () => {
                const res = await saveSection(row?.id ?? null, v);
                if (res.ok) {
                  toast.success("Saved. The website updates within a few seconds.");
                  onClose();
                } else toast.error(res.error);
              })
            }
          >
            {pending ? "Saving…" : "Save block"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
