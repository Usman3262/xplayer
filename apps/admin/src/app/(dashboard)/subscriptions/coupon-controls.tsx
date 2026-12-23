"use client";

import { useState, useTransition } from "react";
import { toast } from "sonner";

import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Switch } from "@/components/ui/switch";
import { fromLocalInput } from "@/lib/dates";
import { cn } from "@/lib/utils";

import { saveCoupon, saveReferralSettings, setCouponActive } from "./actions";
import type { PlanRow } from "./plan-controls";

export type CouponSettings = {
  referrals_enabled: boolean;
  referral_plan_id: string | null;
  referral_days: number;
  referral_reward_days: number;
  referral_max_redemptions: number | null;
};

export type CouponRow = {
  id: string;
  code: string;
  kind: string;
  plan_id: string;
  plan_key: string;
  plan_name: string;
  duration_days: number;
  max_redemptions: number | null;
  redeemed_count: number;
  max_per_user: number;
  owner_email: string | null;
  reward_days: number;
  is_active: boolean;
  starts_at: string | null;
  ends_at: string | null;
  note: string | null;
  created_at: string;
};

export type RedemptionRow = {
  id: string;
  code: string;
  email: string;
  plan_name: string;
  days: number;
  created_at: string;
};

export function ReferralSettingsForm({ settings, plans, canWrite }: { settings: CouponSettings; plans: PlanRow[]; canWrite: boolean }) {
  const [pending, start] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const [enabled, setEnabled] = useState(settings.referrals_enabled);
  const active = plans.filter((p) => p.is_active);

  if (!canWrite) {
    return (
      <div className="panel p-6">
        <h2 className="text-lg font-semibold tracking-tight">Referral codes</h2>
        <p className="text-muted-foreground mt-1 text-sm">
          {settings.referrals_enabled ? "Signed-in accounts can share a personal code." : "Personal referral codes are off."}
        </p>
      </div>
    );
  }

  return (
    <form
      className="panel grid gap-4 p-6 md:grid-cols-2"
      onSubmit={(e) => {
        e.preventDefault();
        const fd = new FormData(e.currentTarget);
        const maxRaw = String(fd.get("max") ?? "").trim();
        setError(null);
        start(async () => {
          const res = await saveReferralSettings({
            enabled,
            planId: String(fd.get("plan") ?? "") || null,
            days: Number(fd.get("days")),
            rewardDays: Number(fd.get("reward")),
            maxRedemptions: maxRaw ? Number(maxRaw) : null,
          });
          if (!res.ok) {
            setError(res.error);
            return;
          }
          toast.success("Referral settings saved");
        });
      }}
    >
      <div className="md:col-span-2 flex items-start justify-between gap-4">
        <div>
          <h2 className="text-lg font-semibold tracking-tight">Referral codes</h2>
          <p className="text-muted-foreground text-sm">When on, each signed-in account gets a personal code. A friend who redeems it gets the plan for the days below.</p>
        </div>
        <Switch checked={enabled} onCheckedChange={setEnabled} aria-label="Referral codes on" />
      </div>
      <div className="space-y-2">
        <Label htmlFor="ref-plan">Plan granted</Label>
        <select id="ref-plan" name="plan" className="field w-full" defaultValue={settings.referral_plan_id ?? active.find((p) => !p.is_default)?.id ?? ""}>
          <option value="">Pick a plan</option>
          {active.map((p) => (
            <option key={p.id} value={p.id}>{p.name}</option>
          ))}
        </select>
      </div>
      <div className="space-y-2">
        <Label htmlFor="ref-days">Days for the friend</Label>
        <Input id="ref-days" name="days" type="number" min={1} max={3650} required defaultValue={settings.referral_days} />
      </div>
      <div className="space-y-2">
        <Label htmlFor="ref-reward">Reward days for the owner (0 = none)</Label>
        <Input id="ref-reward" name="reward" type="number" min={0} max={3650} required defaultValue={settings.referral_reward_days} />
      </div>
      <div className="space-y-2">
        <Label htmlFor="ref-max">Uses per code (empty = no limit)</Label>
        <Input id="ref-max" name="max" type="number" min={1} max={100000} defaultValue={settings.referral_max_redemptions ?? ""} />
      </div>
      {error ? <p role="alert" className="text-destructive text-sm md:col-span-2">{error}</p> : null}
      <div className="md:col-span-2">
        <Button type="submit" className="rounded-full" disabled={pending}>{pending ? "Saving…" : "Save referral settings"}</Button>
      </div>
    </form>
  );
}

export function CouponForm({ plans }: { plans: PlanRow[] }) {
  const [pending, start] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const [kind, setKind] = useState<"coupon" | "referral">("coupon");
  const active = plans.filter((p) => p.is_active);

  return (
    <form
      className="panel grid gap-4 p-6 md:grid-cols-2"
      onSubmit={(e) => {
        e.preventDefault();
        const form = e.currentTarget;
        const fd = new FormData(form);
        const maxRaw = String(fd.get("max") ?? "").trim();
        setError(null);
        start(async () => {
          const res = await saveCoupon({
            id: null,
            code: String(fd.get("code") ?? ""),
            kind,
            planId: String(fd.get("plan") ?? ""),
            days: Number(fd.get("days")),
            maxRedemptions: maxRaw ? Number(maxRaw) : null,
            maxPerUser: Number(fd.get("per") || 1),
            ownerEmail: String(fd.get("owner") ?? ""),
            rewardDays: Number(fd.get("reward") || 0),
            active: true,
            startsAt: fromLocalInput(String(fd.get("from") ?? "")),
            endsAt: fromLocalInput(String(fd.get("until") ?? "")),
            note: String(fd.get("note") ?? ""),
          });
          if (!res.ok) {
            setError(res.error);
            return;
          }
          toast.success("Code saved");
          form.reset();
          setKind("coupon");
        });
      }}
    >
      <div className="md:col-span-2">
        <h2 className="text-lg font-semibold tracking-tight">Create a code</h2>
        <p className="text-muted-foreground text-sm">A signed-in account redeems it in the app and gets the plan for that many days. Empty code = generate one. Same plan extends; a different active plan is refused.</p>
      </div>
      <div className="space-y-2">
        <Label htmlFor="coupon-kind">Kind</Label>
        <select id="coupon-kind" className="field w-full" value={kind} onChange={(e) => setKind(e.target.value as "coupon" | "referral")}>
          <option value="coupon">Coupon</option>
          <option value="referral">Referral</option>
        </select>
      </div>
      <div className="space-y-2">
        <Label htmlFor="coupon-code">Code (optional)</Label>
        <Input id="coupon-code" name="code" maxLength={40} placeholder="WELCOME7" />
      </div>
      <div className="space-y-2">
        <Label htmlFor="coupon-plan">Plan</Label>
        <select id="coupon-plan" name="plan" required className="field w-full" defaultValue={active.find((p) => !p.is_default)?.id ?? active[0]?.id}>
          {active.map((p) => (
            <option key={p.id} value={p.id}>{p.name}</option>
          ))}
        </select>
      </div>
      <div className="space-y-2">
        <Label htmlFor="coupon-days">Days</Label>
        <Input id="coupon-days" name="days" type="number" min={1} max={3650} required defaultValue={7} />
      </div>
      <div className="space-y-2">
        <Label htmlFor="coupon-max">Total uses (empty = no limit)</Label>
        <Input id="coupon-max" name="max" type="number" min={1} max={1000000} />
      </div>
      <div className="space-y-2">
        <Label htmlFor="coupon-per">Uses per account</Label>
        <Input id="coupon-per" name="per" type="number" min={1} max={20} required defaultValue={1} />
      </div>
      {kind === "referral" ? (
        <>
          <div className="space-y-2">
            <Label htmlFor="coupon-owner">Owner email</Label>
            <Input id="coupon-owner" name="owner" type="email" required maxLength={254} />
          </div>
          <div className="space-y-2">
            <Label htmlFor="coupon-reward">Reward days for the owner</Label>
            <Input id="coupon-reward" name="reward" type="number" min={0} max={3650} defaultValue={0} />
          </div>
        </>
      ) : null}
      <div className="space-y-2">
        <Label htmlFor="coupon-from">Show from</Label>
        <Input id="coupon-from" name="from" type="datetime-local" />
      </div>
      <div className="space-y-2">
        <Label htmlFor="coupon-until">Show until</Label>
        <Input id="coupon-until" name="until" type="datetime-local" />
      </div>
      <div className="space-y-2 md:col-span-2">
        <Label htmlFor="coupon-note">Note</Label>
        <Input id="coupon-note" name="note" maxLength={300} />
      </div>
      {error ? <p role="alert" className="text-destructive text-sm md:col-span-2">{error}</p> : null}
      <div className="md:col-span-2">
        <Button type="submit" className="rounded-full" disabled={pending || active.length === 0}>{pending ? "Saving…" : "Create code"}</Button>
      </div>
    </form>
  );
}

export function CouponActiveToggle({ id, active }: { id: string; active: boolean }) {
  const [pending, start] = useTransition();
  return (
    <Button
      type="button"
      size="sm"
      variant="outline"
      className="rounded-full"
      disabled={pending}
      onClick={() => {
        start(async () => {
          const res = await setCouponActive(id, !active);
          if (!res.ok) toast.error(res.error);
          else toast.success(active ? "Code turned off" : "Code turned on");
        });
      }}
    >
      {active ? "Turn off" : "Turn on"}
    </Button>
  );
}

export function CouponKindBadge({ kind }: { kind: string }) {
  return <Badge className={cn("rounded-full capitalize", kind === "referral" ? "bg-primary/15 text-primary" : "bg-secondary")}>{kind}</Badge>;
}
