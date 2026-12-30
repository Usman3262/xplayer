"use client";

import { useState, useTransition } from "react";
import { toast } from "sonner";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";

import { saveDownloader, type DownloaderInput } from "../actions";

/** The "Install on your TV with Downloader" box on the Download page. */
export function DownloaderCard({ initial, canWrite }: { initial: DownloaderInput; canWrite: boolean }) {
  const [v, setV] = useState<DownloaderInput>(initial);
  const [pending, start] = useTransition();
  const dirty = JSON.stringify(v) !== JSON.stringify(initial);
  const off = !canWrite || pending;
  return (
    <section className="panel space-y-5 p-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-lg font-semibold tracking-tight">TV install (Downloader app)</h2>
          <p className="text-muted-foreground text-sm">Fire TV / Android TV users type this code in the AFTVnews Downloader app. Create the code at aftvnews.com pointing to onnplayer.com/download.</p>
        </div>
        <Button
          className="rounded-full"
          disabled={!dirty || off}
          onClick={() =>
            start(async () => {
              const res = await saveDownloader(v);
              if (res.ok) toast.success("Saved. The Download page updates within a few seconds.");
              else toast.error(res.error);
            })
          }
        >
          {pending ? "Saving…" : "Save"}
        </Button>
      </div>
      <label className="flex items-center gap-3 text-sm">
        <Switch checked={v.enabled} disabled={off} onCheckedChange={(c) => setV({ ...v, enabled: c })} />
        Show the Downloader box on the Download page
      </label>
      <div className="grid gap-4 md:grid-cols-2">
        <div className="space-y-1.5">
          <Label>Downloader code</Label>
          <Input inputMode="numeric" value={v.code} disabled={off} maxLength={10} onChange={(e) => setV({ ...v, code: e.target.value.replace(/\D/g, "") })} />
        </div>
        <div className="space-y-1.5">
          <Label>Short link (optional)</Label>
          <Input value={v.url} placeholder="http://aftv.news/1234567" disabled={off} onChange={(e) => setV({ ...v, url: e.target.value })} />
        </div>
      </div>
    </section>
  );
}
