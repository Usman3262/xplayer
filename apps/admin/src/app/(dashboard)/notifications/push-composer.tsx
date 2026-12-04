"use client";

import { Send } from "lucide-react";
import { useRef, useState, useTransition } from "react";
import { toast } from "sonner";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";

import { cancelPush, createPush, estimatePush, type TargetInput } from "./actions";

const PLATFORMS = [
  { key: "android", label: "Android phones" },
  { key: "ios", label: "iPhone" },
  { key: "android_tv", label: "Android TV" },
] as const;

type Platform = (typeof PLATFORMS)[number]["key"];

/** Compose a push: text, optional link / image, who gets it, now or later. */
export function PushComposer() {
  const formRef = useRef<HTMLFormElement>(null);
  const [pending, start] = useTransition();
  const [counting, startCount] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const [estimate, setEstimate] = useState<number | null>(null);
  const [later, setLater] = useState(false);

  const read = () => {
    const f = new FormData(formRef.current!);
    const t: TargetInput = {
      platforms: PLATFORMS.map((p) => p.key).filter((k) => f.get(`p_${k}`) === "on") as Platform[],
      countries: String(f.get("countries") ?? ""),
      audience: String(f.get("audience") ?? "all") as TargetInput["audience"],
      userEmail: String(f.get("userEmail") ?? "").trim(),
    };
    const local = String(f.get("sendAt") ?? "");
    return {
      ...t,
      title: String(f.get("title") ?? ""),
      body: String(f.get("body") ?? ""),
      link: String(f.get("link") ?? ""),
      imageUrl: String(f.get("imageUrl") ?? "").trim(),
      sendAt: later && local ? new Date(local).toISOString() : "",
    };
  };

  const count = () =>
    startCount(async () => {
      const v = read();
      const res = await estimatePush({ platforms: v.platforms, countries: v.countries, audience: v.audience, userEmail: v.userEmail });
      if (res.ok) setEstimate(res.data ?? 0);
      else setError(res.error);
    });

  return (
    <form
      ref={formRef}
      className="panel space-y-5 p-6"
      onChange={() => setEstimate(null)}
      onSubmit={(e) => {
        e.preventDefault();
        setError(null);
        const v = read();
        if (later && !v.sendAt) {
          setError("Pick when to send it.");
          return;
        }
        start(async () => {
          const res = await createPush(v);
          if (!res.ok) {
            setError(res.error);
            return;
          }
          if (res.data?.note) toast.warning(res.data.note);
          else toast.success(res.data?.sent ? "Sending now" : "Scheduled");
          formRef.current?.reset();
          setLater(false);
          setEstimate(null);
        });
      }}
    >
      <div className="grid gap-5 lg:grid-cols-2">
        <div className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="title">Title</Label>
            <Input id="title" name="title" maxLength={80} required placeholder="New this week" className="field" />
          </div>
          <div className="space-y-2">
            <Label htmlFor="body">Message</Label>
            <Textarea id="body" name="body" maxLength={300} required rows={3} placeholder="Short and clear, up to 300 characters" className="field" />
          </div>
          <div className="space-y-2">
            <Label htmlFor="link">Opens (optional)</Label>
            <Input id="link" name="link" maxLength={500} placeholder="/movies, /sports or https://…" className="field" />
          </div>
          <div className="space-y-2">
            <Label htmlFor="imageUrl">Image (optional, https)</Label>
            <Input id="imageUrl" name="imageUrl" type="url" maxLength={500} placeholder="https://…" className="field" />
          </div>
        </div>

        <div className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="audience">Who</Label>
            <select id="audience" name="audience" className="field w-full" defaultValue="all">
              <option value="all">Everyone</option>
              <option value="signed_in">Signed-in accounts</option>
              <option value="guests">Guests</option>
            </select>
          </div>
          <fieldset className="space-y-2">
            <legend className="text-sm font-medium">Devices (none ticked = all)</legend>
            <div className="flex flex-wrap gap-4">
              {PLATFORMS.map((p) => (
                <label key={p.key} className="flex items-center gap-2 text-sm">
                  <input type="checkbox" name={`p_${p.key}`} className="accent-primary size-4" />
                  {p.label}
                </label>
              ))}
            </div>
          </fieldset>
          <div className="space-y-2">
            <Label htmlFor="countries">Countries (optional)</Label>
            <Input id="countries" name="countries" maxLength={200} placeholder="GB, PK, AE" className="field" />
          </div>
          <div className="space-y-2">
            <Label htmlFor="userEmail">One account only (optional)</Label>
            <Input id="userEmail" name="userEmail" type="email" maxLength={254} placeholder="user@example.com" className="field" />
          </div>
          <div className="space-y-2">
            <Label>When</Label>
            <div className="flex flex-wrap items-center gap-4">
              <label className="flex items-center gap-2 text-sm">
                <input type="radio" name="when" checked={!later} onChange={() => setLater(false)} className="accent-primary size-4" />
                Now
              </label>
              <label className="flex items-center gap-2 text-sm">
                <input type="radio" name="when" checked={later} onChange={() => setLater(true)} className="accent-primary size-4" />
                Later
              </label>
              {later ? <Input name="sendAt" type="datetime-local" className="field w-auto" required /> : null}
            </div>
          </div>
        </div>
      </div>

      {error ? <p className="text-destructive text-sm">{error}</p> : null}
      <div className="flex flex-wrap items-center justify-end gap-3">
        <span className="text-muted-foreground text-sm tabular-nums">
          {estimate === null ? "" : `Reaches about ${estimate.toLocaleString("en")} device${estimate === 1 ? "" : "s"}`}
        </span>
        <Button type="button" variant="outline" className="rounded-full" disabled={counting} onClick={count}>
          {counting ? "Counting…" : "Count devices"}
        </Button>
        <Button type="submit" className="rounded-full" disabled={pending}>
          <Send /> {pending ? "Saving…" : later ? "Schedule" : "Send now"}
        </Button>
      </div>
    </form>
  );
}

export function CancelPushButton({ id }: { id: string }) {
  const [pending, start] = useTransition();
  return (
    <Button
      size="sm"
      variant="ghost"
      className="text-destructive hover:text-destructive rounded-full"
      disabled={pending}
      onClick={() =>
        start(async () => {
          const res = await cancelPush(id);
          if (res.ok) toast.success("Cancelled");
          else toast.error(res.error);
        })
      }
    >
      {pending ? "Cancelling…" : "Cancel"}
    </Button>
  );
}
