"use client";

import { Pencil, Plus, Trash2 } from "lucide-react";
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

import { deleteDownload, saveDownload, type DownloadInput } from "../actions";

export type DownloadRow = {
  id: string;
  platform: DownloadInput["platform"];
  label: string;
  version: string | null;
  version_code: number | null;
  file_url: string | null;
  store_url: string | null;
  size_bytes: number | null;
  sha256: string | null;
  min_os: string | null;
  release_notes: string | null;
  is_published: boolean;
  is_primary: boolean;
};

const PLATFORMS: Record<DownloadInput["platform"], string> = {
  android: "Android phone",
  android_tv: "Android TV",
  ios: "iPhone & iPad",
  windows: "Windows",
  macos: "Mac",
  web: "Web",
};

export function DownloadsManager({ rows, canWrite }: { rows: DownloadRow[]; canWrite: boolean }) {
  const [editing, setEditing] = useState<{ row: DownloadRow | null } | null>(null);
  const [pending, start] = useTransition();
  return (
    <div className="space-y-4">
      <div className="flex justify-end">
        <Button className="rounded-full" disabled={!canWrite} onClick={() => setEditing({ row: null })}>
          <Plus className="size-4" /> Add download
        </Button>
      </div>
      {rows.length === 0 ? (
        <EmptyState title="No downloads yet" description="Add the Android APK (a file link) or a store link." />
      ) : (
        <ul className="space-y-3">
          {rows.map((r) => (
            <li key={r.id} className="panel flex flex-wrap items-center gap-4 p-4">
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2">
                  <p className="font-medium">{r.label}</p>
                  <Badge variant="secondary">{PLATFORMS[r.platform]}</Badge>
                  {r.version && <Badge variant="outline">v{r.version}</Badge>}
                  {!r.is_published && <Badge variant="outline">Hidden</Badge>}
                  {r.is_primary && <Badge>Highlighted</Badge>}
                </div>
                <p className="text-muted-foreground truncate text-sm">{r.file_url ?? r.store_url}</p>
              </div>
              <Button variant="outline" size="sm" disabled={!canWrite} onClick={() => setEditing({ row: r })}>
                <Pencil className="size-4" /> Edit
              </Button>
              <Button
                variant="ghost"
                size="icon"
                aria-label="Delete download"
                disabled={!canWrite || pending}
                onClick={() => {
                  if (!confirm(`Delete "${r.label}"?`)) return;
                  start(async () => {
                    const res = await deleteDownload(r.id);
                    if (res.ok) toast.success("Download deleted");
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
      {editing && <DownloadDialog row={editing.row} onClose={() => setEditing(null)} />}
    </div>
  );
}

function DownloadDialog({ row, onClose }: { row: DownloadRow | null; onClose: () => void }) {
  const [v, setV] = useState<DownloadInput>({
    platform: row?.platform ?? "android",
    label: row?.label ?? "Onn Player for Android",
    version: row?.version ?? "",
    version_code: row?.version_code ?? null,
    file_url: row?.file_url ?? "",
    store_url: row?.store_url ?? "",
    size_mb: row?.size_bytes ? Math.round((row.size_bytes / 1024 / 1024) * 10) / 10 : null,
    sha256: row?.sha256 ?? "",
    min_os: row?.min_os ?? "",
    release_notes: row?.release_notes ?? "",
    is_published: row?.is_published ?? true,
    is_primary: row?.is_primary ?? false,
  });
  const [pending, start] = useTransition();
  const set = <K extends keyof DownloadInput>(k: K, value: DownloadInput[K]) => setV((p) => ({ ...p, [k]: value }));
  const num = (s: string) => (s.trim() === "" ? null : Number(s));
  return (
    <Dialog open onOpenChange={(o) => !o && onClose()}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-2xl">
        <DialogHeader>
          <DialogTitle>{row ? "Edit download" : "Add download"}</DialogTitle>
          <DialogDescription>Shown on onnplayer.com/download and download.onnplayer.com. A file link (APK) and/or a store link.</DialogDescription>
        </DialogHeader>
        <div className="grid gap-4 md:grid-cols-2">
          <div className="space-y-1.5">
            <Label>Platform</Label>
            <select className="field w-full" value={v.platform} onChange={(e) => set("platform", e.target.value as DownloadInput["platform"])}>
              {Object.entries(PLATFORMS).map(([k, n]) => (
                <option key={k} value={k}>{n}</option>
              ))}
            </select>
          </div>
          <div className="space-y-1.5">
            <Label>Name</Label>
            <Input value={v.label} maxLength={60} onChange={(e) => set("label", e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label>Version</Label>
            <Input value={v.version} placeholder="6.0.41" maxLength={30} onChange={(e) => set("version", e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label>Build number</Label>
            <Input inputMode="numeric" value={v.version_code ?? ""} placeholder="150" onChange={(e) => set("version_code", num(e.target.value))} />
          </div>
          <div className="space-y-1.5 md:col-span-2">
            <Label>File link (APK)</Label>
            <Input value={v.file_url} placeholder="https://…/onn-player.apk" onChange={(e) => set("file_url", e.target.value)} />
          </div>
          <div className="space-y-1.5 md:col-span-2">
            <Label>Store link</Label>
            <Input value={v.store_url} placeholder="https://play.google.com/store/apps/details?id=…" onChange={(e) => set("store_url", e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label>Size (MB)</Label>
            <Input inputMode="decimal" value={v.size_mb ?? ""} onChange={(e) => set("size_mb", num(e.target.value))} />
          </div>
          <div className="space-y-1.5">
            <Label>Requires</Label>
            <Input value={v.min_os} placeholder="Android 7.0+" maxLength={40} onChange={(e) => set("min_os", e.target.value)} />
          </div>
          <div className="space-y-1.5 md:col-span-2">
            <Label>SHA-256 (optional)</Label>
            <Input className="font-mono text-xs" value={v.sha256} onChange={(e) => set("sha256", e.target.value)} />
          </div>
          <div className="space-y-1.5 md:col-span-2">
            <Label>What&apos;s new</Label>
            <Textarea rows={4} value={v.release_notes} maxLength={4000} onChange={(e) => set("release_notes", e.target.value)} />
          </div>
          <label className="flex items-center gap-2 text-sm">
            <Switch checked={v.is_published} onCheckedChange={(c) => set("is_published", c)} /> Shown on the website
          </label>
          <label className="flex items-center gap-2 text-sm">
            <Switch checked={v.is_primary} onCheckedChange={(c) => set("is_primary", c)} /> Highlight
          </label>
        </div>
        <DialogFooter>
          <Button variant="ghost" onClick={onClose}>Cancel</Button>
          <Button
            disabled={pending}
            onClick={() =>
              start(async () => {
                const res = await saveDownload(row?.id ?? null, v);
                if (res.ok) {
                  toast.success("Download saved");
                  onClose();
                } else toast.error(res.error);
              })
            }
          >
            {pending ? "Saving…" : "Save download"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
