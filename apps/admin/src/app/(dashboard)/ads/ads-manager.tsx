"use client";

import { ArrowDown, ArrowUp, CalendarClock, Pencil, Plus, Trash2 } from "lucide-react";
import { useState, useTransition } from "react";
import { toast } from "sonner";

import { ImageUpload } from "@/components/customization/image-upload";
import { TargetingFields, type Targeting } from "@/components/customization/targeting-fields";
import { EmptyState } from "@/components/states";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { toLocalInput } from "@/lib/dates";
import { cn } from "@/lib/utils";

import { deleteAd, moveAd, saveAd, setAdEnabled, setPlacementEnabled, type AdInput } from "./actions";

export type PlacementRow = {
  id: string;
  key: "home_banner" | "home_rail";
  name: string;
  description: string;
  is_enabled: boolean;
};

export type AdRow = {
  id: string;
  placement_id: string;
  name: string;
  image_url: string;
  image_url_tv: string | null;
  cta_label: string | null;
  action_type: AdInput["action_type"];
  action_value: string | null;
  item_kind: "movie" | "series" | "live" | null;
  tmdb_id: number | null;
  panel_item_id: string | null;
  panel_key: string | null;
  priority: number;
  frequency_cap: number;
  plan_keys: string[] | null;
  platforms: string[] | null;
  countries: string[] | null;
  requires_login: boolean;
  starts_at: string | null;
  ends_at: string | null;
  is_enabled: boolean;
  sort_order: number;
};

export type PlanOpt = { key: string; name: string };

const ACTIONS: Record<AdInput["action_type"], string> = {
  none: "Nothing (image only)",
  content: "Open a title",
  category: "Open a category",
  screen: "Open an app screen",
  url: "Open a web link",
};
const selectCls = "field w-full";

function draftOf(r: AdRow | null, placementId: string): AdInput {
  return {
    placement_id: r?.placement_id ?? placementId,
    name: r?.name ?? "",
    image_url: r?.image_url ?? "",
    image_url_tv: r?.image_url_tv ?? "",
    cta_label: r?.cta_label ?? "Open",
    action_type: r?.action_type ?? "url",
    action_value: r?.action_value ?? "",
    item_kind: r?.item_kind ?? "movie",
    tmdb_id: r?.tmdb_id ?? null,
    panel_item_id: r?.panel_item_id ?? "",
    panel_key: r?.panel_key ?? "",
    priority: r?.priority ?? 0,
    frequency_cap: r?.frequency_cap ?? 0,
    plan_keys: r?.plan_keys ?? [],
    targeting: {
      platforms: (r?.platforms ?? []) as Targeting["platforms"],
      countries: r?.countries ?? [],
      requires_login: r?.requires_login ?? false,
      starts_at: toLocalInput(r?.starts_at),
      ends_at: toLocalInput(r?.ends_at),
    },
  };
}

export function AdsManager({
  placements,
  ads,
  plans,
  canWrite,
}: {
  placements: PlacementRow[];
  ads: AdRow[];
  plans: PlanOpt[];
  canWrite: boolean;
}) {
  const [pending, start] = useTransition();
  const [editing, setEditing] = useState<{ row: AdRow | null; placementId: string } | null>(null);
  const run = (fn: () => Promise<{ ok: boolean; error?: string }>, ok?: string) =>
    start(async () => {
      const res = await fn();
      if (res.ok) {
        if (ok) toast.success(ok);
      } else toast.error(res.error ?? "Failed");
    });

  return (
    <div className="flex flex-col gap-8">
      {placements.map((p) => {
        const rows = ads.filter((a) => a.placement_id === p.id);
        return (
          <section key={p.id} className="flex flex-col gap-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <h2 className="text-lg font-semibold">{p.name}</h2>
                <p className="text-muted-foreground text-sm">{p.description}</p>
              </div>
              <div className="flex items-center gap-3">
                <label className="flex items-center gap-2 text-sm">
                  <span className="text-muted-foreground">{p.is_enabled ? "Slot on" : "Slot off"}</span>
                  <Switch
                    checked={p.is_enabled}
                    disabled={!canWrite || pending}
                    aria-label={`${p.name} ${p.is_enabled ? "on" : "off"}`}
                    onCheckedChange={(v) => run(() => setPlacementEnabled(p.id, v), v ? "Slot on" : "Slot off")}
                  />
                </label>
                {canWrite ? (
                  <Button className="rounded-full" onClick={() => setEditing({ row: null, placementId: p.id })}>
                    <Plus /> Add promo
                  </Button>
                ) : null}
              </div>
            </div>
            {rows.length === 0 ? (
              <EmptyState title="No promos in this slot" description="Add an image to show it on the home screen." />
            ) : (
              <ul className="grid gap-4 lg:grid-cols-2">
                {rows.map((b, i) => (
                  <li key={b.id} className={cn("panel overflow-hidden", !b.is_enabled && "opacity-55")}>
                    <div className={cn("relative bg-black", p.key === "home_rail" ? "aspect-[2/3] max-h-64" : "aspect-[21/9]")}>
                      {/* eslint-disable-next-line @next/next/no-img-element -- Storage URL preview */}
                      <img src={b.image_url} alt="" className="size-full object-cover" />
                      <div className="absolute inset-0 bg-gradient-to-t from-black/80 via-black/10 to-transparent" />
                      <div className="absolute bottom-3 left-4 right-4">
                        <p className="truncate font-semibold text-white">{b.name}</p>
                      </div>
                    </div>
                    <div className="flex flex-wrap items-center gap-2 p-4">
                      <Badge className="bg-secondary text-foreground rounded-full font-normal">{ACTIONS[b.action_type]}</Badge>
                      {b.frequency_cap > 0 ? (
                        <Badge className="bg-secondary text-muted-foreground rounded-full font-normal">{b.frequency_cap}/day</Badge>
                      ) : null}
                      {b.plan_keys?.length ? (
                        <Badge className="bg-secondary text-muted-foreground rounded-full font-normal">{b.plan_keys.join(", ")}</Badge>
                      ) : null}
                      {b.platforms?.length ? (
                        <Badge className="bg-secondary text-muted-foreground rounded-full font-normal">{b.platforms.join(", ")}</Badge>
                      ) : null}
                      {b.countries?.length ? (
                        <Badge className="bg-secondary text-muted-foreground rounded-full font-normal">{b.countries.join(", ")}</Badge>
                      ) : null}
                      {b.starts_at || b.ends_at ? (
                        <Badge className="gap-1 rounded-full bg-amber-500/15 font-normal text-amber-300">
                          <CalendarClock className="size-3" /> scheduled
                        </Badge>
                      ) : null}
                      <span className="ml-auto flex items-center gap-1">
                        {canWrite ? (
                          <>
                            <Button size="icon" variant="ghost" className="rounded-full" disabled={pending || i === 0} aria-label={`Move ${b.name} up`} onClick={() => run(() => moveAd(b.id, "up"))}>
                              <ArrowUp />
                            </Button>
                            <Button
                              size="icon"
                              variant="ghost"
                              className="rounded-full"
                              disabled={pending || i === rows.length - 1}
                              aria-label={`Move ${b.name} down`}
                              onClick={() => run(() => moveAd(b.id, "down"))}
                            >
                              <ArrowDown />
                            </Button>
                            <Button size="icon" variant="ghost" className="rounded-full" aria-label={`Edit ${b.name}`} onClick={() => setEditing({ row: b, placementId: p.id })}>
                              <Pencil />
                            </Button>
                            <Button
                              size="icon"
                              variant="ghost"
                              className="text-destructive hover:text-destructive rounded-full"
                              aria-label={`Delete ${b.name}`}
                              onClick={() => window.confirm(`Delete “${b.name}”?`) && run(() => deleteAd(b.id), "Deleted")}
                            >
                              <Trash2 />
                            </Button>
                          </>
                        ) : null}
                        <Switch
                          checked={b.is_enabled}
                          disabled={!canWrite || pending}
                          aria-label={`${b.name} ${b.is_enabled ? "shown" : "hidden"}`}
                          onCheckedChange={(v) => run(() => setAdEnabled(b.id, v), v ? "Shown" : "Hidden")}
                        />
                      </span>
                    </div>
                  </li>
                ))}
              </ul>
            )}
          </section>
        );
      })}
      {editing ? (
        <AdDialog
          key={editing.row?.id ?? `new-${editing.placementId}`}
          row={editing.row}
          placementId={editing.placementId}
          plans={plans}
          onClose={() => setEditing(null)}
        />
      ) : null}
    </div>
  );
}

function AdDialog({
  row,
  placementId,
  plans,
  onClose,
}: {
  row: AdRow | null;
  placementId: string;
  plans: PlanOpt[];
  onClose: () => void;
}) {
  const [d, setD] = useState<AdInput>(draftOf(row, placementId));
  const [error, setError] = useState<string | null>(null);
  const [pending, start] = useTransition();
  return (
    <Dialog open onOpenChange={(o) => !o && onClose()}>
      <DialogContent className="max-h-[92vh] overflow-y-auto rounded-3xl sm:max-w-2xl">
        <DialogHeader>
          <DialogTitle>{row ? "Edit promo" : "Add promo"}</DialogTitle>
          <DialogDescription>Phone image for the home slot. TV image is optional and falls back to the phone image.</DialogDescription>
        </DialogHeader>
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-2">
            <Label>Phone image *</Label>
            <ImageUpload value={d.image_url || null} onChange={(url) => setD({ ...d, image_url: url ?? "" })} folder="ads" />
          </div>
          <div className="space-y-2">
            <Label>TV image</Label>
            <ImageUpload value={d.image_url_tv || null} onChange={(url) => setD({ ...d, image_url_tv: url ?? "" })} folder="ads" aspect="aspect-[21/9]" />
          </div>
          <div className="space-y-2 sm:col-span-2">
            <Label>Name *</Label>
            <Input value={d.name} maxLength={100} onChange={(e) => setD({ ...d, name: e.target.value })} />
          </div>
          <div className="space-y-2">
            <Label>When tapped</Label>
            <select className={selectCls} value={d.action_type} onChange={(e) => setD({ ...d, action_type: e.target.value as AdInput["action_type"] })}>
              {Object.entries(ACTIONS).map(([k, l]) => (
                <option key={k} value={k}>
                  {l}
                </option>
              ))}
            </select>
          </div>
          <div className="space-y-2">
            <Label>Button text</Label>
            <Input value={d.cta_label} maxLength={30} disabled={d.action_type === "none"} onChange={(e) => setD({ ...d, cta_label: e.target.value })} />
          </div>
          {d.action_type === "content" ? (
            <>
              <div className="space-y-2">
                <Label>Title type</Label>
                <select className={selectCls} value={d.item_kind} onChange={(e) => setD({ ...d, item_kind: e.target.value as AdInput["item_kind"] })}>
                  <option value="movie">Movie</option>
                  <option value="series">Series</option>
                  <option value="live">Channel</option>
                </select>
              </div>
              <div className="space-y-2">
                <Label>TMDB id</Label>
                <Input inputMode="numeric" value={d.tmdb_id ?? ""} onChange={(e) => setD({ ...d, tmdb_id: e.target.value ? Number(e.target.value) || null : null })} placeholder="e.g. 157336" />
              </div>
              <div className="space-y-2">
                <Label>Panel item id (optional)</Label>
                <Input value={d.panel_item_id} maxLength={60} onChange={(e) => setD({ ...d, panel_item_id: e.target.value })} />
              </div>
              <div className="space-y-2">
                <Label>Panel key (for the id above)</Label>
                <Input value={d.panel_key} maxLength={30} onChange={(e) => setD({ ...d, panel_key: e.target.value.toLowerCase() })} />
              </div>
            </>
          ) : d.action_type !== "none" ? (
            <div className="space-y-2 sm:col-span-2">
              <Label>{d.action_type === "url" ? "Link (https://…)" : d.action_type === "screen" ? "Screen (e.g. /sports, /live)" : "Category name"}</Label>
              <Input value={d.action_value} maxLength={300} onChange={(e) => setD({ ...d, action_value: e.target.value })} />
            </div>
          ) : null}
          <div className="space-y-2">
            <Label>Priority (0–100)</Label>
            <Input
              inputMode="numeric"
              value={d.priority}
              onChange={(e) => setD({ ...d, priority: Math.min(100, Math.max(0, Number(e.target.value) || 0)) })}
            />
          </div>
          <div className="space-y-2">
            <Label>Shows per day (0 = no limit)</Label>
            <Input
              inputMode="numeric"
              value={d.frequency_cap}
              onChange={(e) => setD({ ...d, frequency_cap: Math.min(100, Math.max(0, Number(e.target.value) || 0)) })}
            />
          </div>
          {plans.length ? (
            <fieldset className="space-y-2 sm:col-span-2">
              <legend className="text-sm font-medium">Plans (none selected = every plan)</legend>
              <div className="flex flex-wrap gap-2">
                {plans.map((p) => {
                  const on = d.plan_keys.includes(p.key);
                  return (
                    <button
                      key={p.key}
                      type="button"
                      onClick={() => setD({ ...d, plan_keys: on ? d.plan_keys.filter((k) => k !== p.key) : [...d.plan_keys, p.key] })}
                      className={on ? "bg-primary/15 text-primary rounded-full px-4 py-2 text-sm" : "bg-secondary/70 text-muted-foreground rounded-full px-4 py-2 text-sm"}
                    >
                      {p.name}
                    </button>
                  );
                })}
              </div>
            </fieldset>
          ) : null}
        </div>
        <TargetingFields value={d.targeting as Targeting} onChange={(t) => setD({ ...d, targeting: t })} />
        {error ? (
          <p role="alert" className="text-destructive text-sm">
            {error}
          </p>
        ) : null}
        <DialogFooter>
          <Button
            className="rounded-full"
            disabled={pending}
            onClick={() =>
              start(async () => {
                setError(null);
                const res = await saveAd(row?.id ?? null, d);
                if (res.ok) {
                  toast.success("Promo saved — apps pick it up within seconds");
                  onClose();
                } else setError(res.error);
              })
            }
          >
            {pending ? "Saving…" : "Save promo"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
