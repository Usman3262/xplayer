"use client";

import { Pencil, Plus } from "lucide-react";
import { useState, useTransition } from "react";
import { toast } from "sonner";

import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle, DialogTrigger } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";

import { savePlan } from "./actions";

export type PlanRow = {
  id: string;
  key: string;
  name: string;
  description: string;
  price_label: string;
  duration_days: number | null;
  max_devices: number;
  max_profiles: number;
  max_panels: number;
  features: Record<string, boolean>;
  is_default: boolean;
  is_visible: boolean;
  is_active: boolean;
  sort_order: number;
};

export type FlagOpt = { key: string; name: string };

export function PlanCards({ plans, flags, canWrite }: { plans: PlanRow[]; flags: FlagOpt[]; canWrite: boolean }) {
  return (
    <div className="grid gap-4 md:grid-cols-2 2xl:grid-cols-4">
      {plans.map((p) => (
        <div key={p.id} className="panel flex flex-col gap-3 p-5">
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <p className="font-semibold">{p.name}</p>
              <p className="text-muted-foreground text-sm">{p.description || "No description"}</p>
            </div>
            {canWrite ? <PlanDialog plan={p} flags={flags} /> : null}
          </div>
          <div className="flex flex-wrap gap-1.5">
            <Badge className="bg-secondary text-muted-foreground rounded-full font-mono font-normal">{p.key}</Badge>
            {p.is_default ? <Badge className="bg-primary/15 text-primary rounded-full">Default</Badge> : null}
            {!p.is_active ? <Badge className="bg-destructive/15 text-destructive rounded-full">Off</Badge> : null}
            {p.price_label ? <Badge className="bg-secondary rounded-full font-normal">{p.price_label}</Badge> : null}
          </div>
          <p className="text-muted-foreground text-sm tabular-nums">
            {p.max_devices} devices · {p.max_profiles} profiles · {p.max_panels} panels
            {p.duration_days ? ` · ${p.duration_days} days` : " · no expiry"}
          </p>
          {Object.keys(p.features).length ? (
            <p className="text-muted-foreground text-xs">Turns off: {Object.keys(p.features).join(", ")}</p>
          ) : (
            <p className="text-muted-foreground text-xs">All admin feature flags stay as published.</p>
          )}
        </div>
      ))}
      {canWrite ? (
        <div className="flex items-center justify-center rounded-[28px] border border-dashed border-ov/10 p-5">
          <PlanDialog flags={flags} />
        </div>
      ) : null}
    </div>
  );
}

function PlanDialog({ plan, flags }: { plan?: PlanRow; flags: FlagOpt[] }) {
  const [open, setOpen] = useState(false);
  const [pending, start] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const creating = !plan;
  const off = new Set(Object.entries(plan?.features ?? {}).filter(([, v]) => v === false).map(([k]) => k));

  return (
    <Dialog open={open} onOpenChange={(o) => { setOpen(o); setError(null); }}>
      <DialogTrigger
        render={
          creating ? (
            <Button className="rounded-full">
              <Plus /> New plan
            </Button>
          ) : (
            <Button size="icon" variant="ghost" className="rounded-full" aria-label={`Edit ${plan.name}`} />
          )
        }
      >
        {creating ? null : <Pencil />}
      </DialogTrigger>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-lg">
        <form
          className="space-y-4"
          onSubmit={(e) => {
            e.preventDefault();
            const fd = new FormData(e.currentTarget);
            const features: Record<string, boolean> = {};
            for (const f of flags) {
              if (fd.get(`off_${f.key}`) === "on") features[f.key] = false;
            }
            const durationRaw = String(fd.get("duration_days") ?? "").trim();
            setError(null);
            start(async () => {
              const res = await savePlan({
                id: plan?.id ?? null,
                key: String(fd.get("key") ?? plan?.key ?? ""),
                name: String(fd.get("name") ?? ""),
                description: String(fd.get("description") ?? ""),
                price_label: String(fd.get("price_label") ?? ""),
                duration_days: durationRaw ? Number(durationRaw) : null,
                max_devices: Number(fd.get("max_devices")),
                max_profiles: Number(fd.get("max_profiles")),
                max_panels: Number(fd.get("max_panels")),
                features,
                is_default: fd.get("is_default") === "on",
                is_visible: fd.get("is_visible") === "on",
                is_active: fd.get("is_active") === "on",
                sort_order: Number(fd.get("sort_order") ?? plan?.sort_order ?? 0),
              });
              if (!res.ok) {
                setError(res.error);
                return;
              }
              toast.success(creating ? "Plan created" : "Plan saved");
              setOpen(false);
            });
          }}
        >
          <DialogHeader>
            <DialogTitle>{creating ? "New plan" : `Edit ${plan.name}`}</DialogTitle>
            <DialogDescription>
              Limits apply as soon as you save. Feature offs apply the next time the app loads its config. Payments are not connected yet — grant a plan by hand below.
            </DialogDescription>
          </DialogHeader>
          {creating ? (
            <div className="space-y-2">
              <Label htmlFor="plan-key">Key</Label>
              <Input id="plan-key" name="key" required maxLength={40} placeholder="family" />
            </div>
          ) : null}
          <div className="space-y-2">
            <Label htmlFor="plan-name">Name</Label>
            <Input id="plan-name" name="name" required maxLength={60} defaultValue={plan?.name} />
          </div>
          <div className="space-y-2">
            <Label htmlFor="plan-desc">Description</Label>
            <Textarea id="plan-desc" name="description" maxLength={300} defaultValue={plan?.description} />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-2">
              <Label htmlFor="plan-price">Price label</Label>
              <Input id="plan-price" name="price_label" maxLength={40} defaultValue={plan?.price_label} placeholder="Shown in the app" />
            </div>
            <div className="space-y-2">
              <Label htmlFor="plan-days">Duration (days)</Label>
              <Input id="plan-days" name="duration_days" type="number" min={1} max={3650} defaultValue={plan?.duration_days ?? ""} placeholder="Empty = no expiry" />
            </div>
            <div className="space-y-2">
              <Label htmlFor="plan-dev">Devices</Label>
              <Input id="plan-dev" name="max_devices" type="number" min={1} max={50} required defaultValue={plan?.max_devices ?? 5} />
            </div>
            <div className="space-y-2">
              <Label htmlFor="plan-prof">Profiles</Label>
              <Input id="plan-prof" name="max_profiles" type="number" min={1} max={10} required defaultValue={plan?.max_profiles ?? 5} />
            </div>
            <div className="space-y-2">
              <Label htmlFor="plan-pan">Panels</Label>
              <Input id="plan-pan" name="max_panels" type="number" min={1} max={50} required defaultValue={plan?.max_panels ?? 5} />
            </div>
            <div className="space-y-2">
              <Label htmlFor="plan-sort">Sort</Label>
              <Input id="plan-sort" name="sort_order" type="number" min={0} max={1000} defaultValue={plan?.sort_order ?? 50} />
            </div>
          </div>
          <div className="flex flex-wrap gap-4">
            <label className="flex items-center gap-2 text-sm">
              <input type="checkbox" name="is_default" defaultChecked={plan?.is_default ?? false} className="size-4" /> Default plan
            </label>
            <label className="flex items-center gap-2 text-sm">
              <input type="checkbox" name="is_visible" defaultChecked={plan?.is_visible ?? true} className="size-4" /> Visible
            </label>
            <label className="flex items-center gap-2 text-sm">
              <input type="checkbox" name="is_active" defaultChecked={plan?.is_active ?? true} className="size-4" /> Active
            </label>
          </div>
          <div className="space-y-2">
            <p className="text-sm font-medium">Turn features off for this plan</p>
            <p className="text-muted-foreground text-xs">Unchecked = follow the feature flags. A plan cannot turn a globally off feature on.</p>
            <div className="grid max-h-48 grid-cols-2 gap-2 overflow-y-auto rounded-2xl border border-ov/10 p-3">
              {flags.map((f) => (
                <label key={f.key} className="flex items-center gap-2 text-sm">
                  <input type="checkbox" name={`off_${f.key}`} defaultChecked={off.has(f.key)} className="size-4" />
                  {f.name}
                </label>
              ))}
            </div>
          </div>
          {error ? <p role="alert" className="text-destructive text-sm">{error}</p> : null}
          <DialogFooter>
            <Button type="submit" className="rounded-full" disabled={pending}>
              {pending ? "Saving…" : "Save"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
