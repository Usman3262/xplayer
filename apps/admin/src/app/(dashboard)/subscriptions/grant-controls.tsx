"use client";

import { useRef, useState, useTransition } from "react";
import { toast } from "sonner";

import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle, DialogTrigger } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";

import { extendEntitlement, grantEntitlement, revokeEntitlement } from "./actions";
import type { PlanRow } from "./plan-controls";

export function GrantForm({ plans }: { plans: PlanRow[] }) {
  const formRef = useRef<HTMLFormElement>(null);
  const [pending, start] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const active = plans.filter((p) => p.is_active);

  return (
    <form
      ref={formRef}
      className="panel grid gap-4 p-6 md:grid-cols-2"
      onSubmit={(e) => {
        e.preventDefault();
        const fd = new FormData(e.currentTarget);
        const daysRaw = String(fd.get("days") ?? "").trim();
        setError(null);
        start(async () => {
          const res = await grantEntitlement({
            email: String(fd.get("email") ?? ""),
            planId: String(fd.get("plan") ?? ""),
            days: daysRaw ? Number(daysRaw) : null,
            note: String(fd.get("note") ?? ""),
          });
          if (!res.ok) {
            setError(res.error);
            return;
          }
          toast.success("Plan granted");
          formRef.current?.reset();
        });
      }}
    >
      <div className="md:col-span-2">
        <h2 className="text-lg font-semibold tracking-tight">Grant a plan</h2>
        <p className="text-muted-foreground text-sm">Until payments are connected, this is how an account gets a paid plan. Empty days = the plan’s duration, or no expiry if the plan has none.</p>
      </div>
      <div className="space-y-2">
        <Label htmlFor="grant-email">Account email</Label>
        <Input id="grant-email" name="email" type="email" required maxLength={254} />
      </div>
      <div className="space-y-2">
        <Label htmlFor="grant-plan">Plan</Label>
        <select id="grant-plan" name="plan" required className="field w-full" defaultValue={active.find((p) => !p.is_default)?.id ?? active[0]?.id}>
          {active.map((p) => (
            <option key={p.id} value={p.id}>
              {p.name}
            </option>
          ))}
        </select>
      </div>
      <div className="space-y-2">
        <Label htmlFor="grant-days">Days (optional)</Label>
        <Input id="grant-days" name="days" type="number" min={1} max={3650} />
      </div>
      <div className="space-y-2">
        <Label htmlFor="grant-note">Note</Label>
        <Input id="grant-note" name="note" maxLength={500} />
      </div>
      {error ? <p role="alert" className="text-destructive text-sm md:col-span-2">{error}</p> : null}
      <div className="md:col-span-2">
        <Button type="submit" className="rounded-full" disabled={pending || active.length === 0}>
          {pending ? "Saving…" : "Grant"}
        </Button>
      </div>
    </form>
  );
}

export function GrantRowActions({ userId, email }: { userId: string; email: string }) {
  return (
    <div className="flex justify-end gap-2">
      <ExtendDialog userId={userId} email={email} />
      <RevokeDialog userId={userId} email={email} />
    </div>
  );
}

function ExtendDialog({ userId, email }: { userId: string; email: string }) {
  const [open, setOpen] = useState(false);
  const [pending, start] = useTransition();
  const [error, setError] = useState<string | null>(null);
  return (
    <Dialog open={open} onOpenChange={(o) => { setOpen(o); setError(null); }}>
      <DialogTrigger render={<Button size="sm" variant="outline" className="rounded-full" />}>Extend</DialogTrigger>
      <DialogContent className="sm:max-w-md">
        <form
          className="space-y-4"
          onSubmit={(e) => {
            e.preventDefault();
            const fd = new FormData(e.currentTarget);
            start(async () => {
              const res = await extendEntitlement(userId, Number(fd.get("days")), String(fd.get("note") ?? ""));
              if (!res.ok) {
                setError(res.error);
                return;
              }
              toast.success(`Extended ${email}`);
              setOpen(false);
            });
          }}
        >
          <DialogHeader>
            <DialogTitle>Extend {email}</DialogTitle>
            <DialogDescription>Adds days from today, or from the current end date if it is still in the future.</DialogDescription>
          </DialogHeader>
          <div className="space-y-2">
            <Label htmlFor={`ext-days-${userId}`}>Days</Label>
            <Input id={`ext-days-${userId}`} name="days" type="number" min={1} max={3650} required defaultValue={30} />
          </div>
          <div className="space-y-2">
            <Label htmlFor={`ext-note-${userId}`}>Note</Label>
            <Input id={`ext-note-${userId}`} name="note" maxLength={500} />
          </div>
          {error ? <p role="alert" className="text-destructive text-sm">{error}</p> : null}
          <DialogFooter>
            <Button type="submit" className="rounded-full" disabled={pending}>{pending ? "Saving…" : "Extend"}</Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}

function RevokeDialog({ userId, email }: { userId: string; email: string }) {
  const [open, setOpen] = useState(false);
  const [pending, start] = useTransition();
  const [error, setError] = useState<string | null>(null);
  return (
    <Dialog open={open} onOpenChange={(o) => { setOpen(o); setError(null); }}>
      <DialogTrigger render={<Button size="sm" variant="ghost" className="text-destructive hover:text-destructive rounded-full" />}>Revoke</DialogTrigger>
      <DialogContent className="sm:max-w-md">
        <form
          className="space-y-4"
          onSubmit={(e) => {
            e.preventDefault();
            const note = String(new FormData(e.currentTarget).get("note") ?? "");
            start(async () => {
              const res = await revokeEntitlement(userId, note);
              if (!res.ok) {
                setError(res.error);
                return;
              }
              toast.success(`Revoked ${email} — they fall back to the default plan`);
              setOpen(false);
            });
          }}
        >
          <DialogHeader>
            <DialogTitle>Revoke {email}?</DialogTitle>
            <DialogDescription>They go back to the default plan. Their panels on the device are not touched.</DialogDescription>
          </DialogHeader>
          <div className="space-y-2">
            <Label htmlFor={`rev-note-${userId}`}>Note</Label>
            <Input id={`rev-note-${userId}`} name="note" maxLength={500} />
          </div>
          {error ? <p role="alert" className="text-destructive text-sm">{error}</p> : null}
          <DialogFooter>
            <Button type="submit" variant="destructive" className="rounded-full" disabled={pending}>{pending ? "Saving…" : "Revoke"}</Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
