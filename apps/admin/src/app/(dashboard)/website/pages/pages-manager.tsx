"use client";

import { ExternalLink, Pencil, Plus, Trash2 } from "lucide-react";
import { useState, useTransition } from "react";
import { toast } from "sonner";

import { EmptyState } from "@/components/states";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { Textarea } from "@/components/ui/textarea";

import { deletePage, savePage, type PageInput } from "../actions";

export type PageRow = {
  slug: string;
  title: string;
  body: string;
  seo_title: string | null;
  seo_description: string | null;
  is_published: boolean;
  in_footer: boolean;
};

export function PagesManager({ rows, canWrite, siteUrl }: { rows: PageRow[]; canWrite: boolean; siteUrl: string }) {
  const [editing, setEditing] = useState<{ row: PageRow | null } | null>(null);
  const [pending, start] = useTransition();
  return (
    <div className="space-y-4">
      <div className="flex justify-end">
        <Button className="rounded-full" disabled={!canWrite} onClick={() => setEditing({ row: null })}>
          <Plus className="size-4" /> New page
        </Button>
      </div>
      {rows.length === 0 ? (
        <EmptyState title="No pages" description="Add privacy, terms or any other page." />
      ) : (
        <ul className="space-y-3">
          {rows.map((r) => (
            <li key={r.slug} className="panel flex flex-wrap items-center gap-4 p-4">
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2">
                  <p className="font-medium">{r.title}</p>
                  {!r.is_published && <Badge variant="outline">Draft</Badge>}
                  {r.in_footer && <Badge variant="secondary">In footer</Badge>}
                </div>
                <a href={`${siteUrl}/${r.slug}`} target="_blank" rel="noopener noreferrer" className="text-muted-foreground inline-flex items-center gap-1 text-sm hover:underline">
                  /{r.slug} <ExternalLink className="size-3" />
                </a>
              </div>
              <Button variant="outline" size="sm" disabled={!canWrite} onClick={() => setEditing({ row: r })}>
                <Pencil className="size-4" /> Edit
              </Button>
              <Button
                variant="ghost"
                size="icon"
                aria-label="Delete page"
                disabled={!canWrite || pending}
                onClick={() => {
                  if (!confirm(`Delete the page /${r.slug}?`)) return;
                  start(async () => {
                    const res = await deletePage(r.slug);
                    if (res.ok) toast.success("Page deleted");
                    else toast.error(res.error);
                  });
                }}
              >
                <Trash2 className="size-4" />
              </Button>
            </li>
          ))}
        </ul>
      )}
      {editing && <PageDialog row={editing.row} onClose={() => setEditing(null)} />}
    </div>
  );
}

function PageDialog({ row, onClose }: { row: PageRow | null; onClose: () => void }) {
  const [v, setV] = useState<PageInput>({
    slug: row?.slug ?? "",
    title: row?.title ?? "",
    body: row?.body ?? "",
    seo_title: row?.seo_title ?? "",
    seo_description: row?.seo_description ?? "",
    is_published: row?.is_published ?? true,
    in_footer: row?.in_footer ?? true,
  });
  const [pending, start] = useTransition();
  const set = <K extends keyof PageInput>(k: K, value: PageInput[K]) => setV((p) => ({ ...p, [k]: value }));
  return (
    <Dialog open onOpenChange={(o) => !o && onClose()}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-3xl">
        <DialogHeader>
          <DialogTitle>{row ? "Edit page" : "New page"}</DialogTitle>
          <DialogDescription>Written in Markdown: ## for headings, - for lists, **bold**, [text](link).</DialogDescription>
        </DialogHeader>
        <div className="space-y-4">
          <div className="grid gap-4 md:grid-cols-2">
            <div className="space-y-1.5">
              <Label>Title</Label>
              <Input value={v.title} maxLength={120} onChange={(e) => set("title", e.target.value)} />
            </div>
            <div className="space-y-1.5">
              <Label>Address</Label>
              <Input value={v.slug} placeholder="about-us" maxLength={60} onChange={(e) => set("slug", e.target.value.toLowerCase().replace(/[^a-z0-9-]/g, "-"))} />
            </div>
          </div>
          <div className="space-y-1.5">
            <Label>Content</Label>
            <Textarea rows={16} className="font-mono text-sm" value={v.body} onChange={(e) => set("body", e.target.value)} />
          </div>
          <div className="grid gap-4 md:grid-cols-2">
            <div className="space-y-1.5">
              <Label>SEO title ({(v.seo_title ?? "").length}/70)</Label>
              <Input value={v.seo_title} maxLength={70} onChange={(e) => set("seo_title", e.target.value)} />
            </div>
            <div className="space-y-1.5">
              <Label>SEO description ({(v.seo_description ?? "").length}/200)</Label>
              <Input value={v.seo_description} maxLength={200} onChange={(e) => set("seo_description", e.target.value)} />
            </div>
          </div>
          <div className="flex flex-wrap gap-6">
            <label className="flex items-center gap-2 text-sm">
              <Switch checked={v.is_published} onCheckedChange={(c) => set("is_published", c)} /> Published
            </label>
            <label className="flex items-center gap-2 text-sm">
              <Switch checked={v.in_footer} onCheckedChange={(c) => set("in_footer", c)} /> Link in the footer
            </label>
          </div>
        </div>
        <DialogFooter>
          <Button variant="ghost" onClick={onClose}>Cancel</Button>
          <Button
            disabled={pending}
            onClick={() =>
              start(async () => {
                const res = await savePage(row?.slug ?? null, v);
                if (res.ok) {
                  toast.success("Page saved");
                  onClose();
                } else toast.error(res.error);
              })
            }
          >
            {pending ? "Saving…" : "Save page"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
