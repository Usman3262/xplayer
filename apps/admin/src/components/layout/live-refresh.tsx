"use client";

import { usePathname, useRouter } from "next/navigation";
import { useEffect, useRef, useState, useTransition } from "react";

import { Tooltip, TooltipContent, TooltipTrigger } from "@/components/ui/tooltip";
import { LIVE } from "@/config/live";
import { createClient } from "@/lib/supabase/client";
import { cn } from "@/lib/utils";

type Status = "connecting" | "live" | "offline";

/**
 * Keeps the open admin page current without reloads:
 *  - Supabase Realtime on the admin/config tables (RLS-filtered per admin) → refresh;
 *  - a light refresh every LIVE.pollMs while the tab is visible (tables not on Realtime);
 *  - refresh when the tab becomes visible again, or when returning to a page that came
 *    from the client cache (instant first paint, fresh data right after).
 * `router.refresh()` re-renders the server components in place: no flash, client state kept.
 */
export function LiveRefresh() {
  const router = useRouter();
  const pathname = usePathname();
  const [pending, startTransition] = useTransition();
  const [status, setStatus] = useState<Status>("connecting");
  const [flash, setFlash] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const flashTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const dirty = useRef(false);
  const visited = useRef(new Set<string>());

  // One function for every trigger; `live` = a pushed change (shows "Updated").
  const refresh = useRef<(live: boolean) => void>(() => {});
  useEffect(() => {
    refresh.current = (live) => {
      if (document.visibilityState !== "visible") {
        dirty.current = true; // catch up when the tab is shown again
        return;
      }
      if (timer.current) clearTimeout(timer.current);
      timer.current = setTimeout(() => {
        dirty.current = false;
        startTransition(() => router.refresh());
        if (live) {
          setFlash(true);
          if (flashTimer.current) clearTimeout(flashTimer.current);
          flashTimer.current = setTimeout(() => setFlash(false), LIVE.flashMs);
        }
      }, live ? LIVE.debounceMs : 0);
    };
  }, [router]);

  // Realtime subscription (once per admin session).
  useEffect(() => {
    const supabase = createClient();
    let cancelled = false;
    let channel: ReturnType<typeof supabase.channel> | null = null;

    void (async () => {
      const { data } = await supabase.auth.getSession();
      if (cancelled) return;
      if (data.session) await supabase.realtime.setAuth(data.session.access_token);
      channel = supabase.channel("admin-live");
      for (const table of LIVE.tables) {
        channel.on("postgres_changes", { event: "*", schema: "public", table }, () => refresh.current(true));
      }
      channel.subscribe((s) => {
        if (cancelled) return;
        if (s === "SUBSCRIBED") setStatus("live");
        else if (s === "CLOSED" || s === "CHANNEL_ERROR" || s === "TIMED_OUT") setStatus(navigator.onLine ? "connecting" : "offline");
      });
    })();

    return () => {
      cancelled = true;
      if (channel) void supabase.removeChannel(channel);
    };
  }, []);

  // Poll while visible; catch up on focus / coming back online.
  useEffect(() => {
    const poll = setInterval(() => refresh.current(false), LIVE.pollMs);
    const onVisible = () => {
      if (document.visibilityState === "visible" && dirty.current) refresh.current(false);
    };
    const onOnline = () => refresh.current(false);
    const onOffline = () => setStatus("offline");
    document.addEventListener("visibilitychange", onVisible);
    window.addEventListener("online", onOnline);
    window.addEventListener("offline", onOffline);
    return () => {
      clearInterval(poll);
      document.removeEventListener("visibilitychange", onVisible);
      window.removeEventListener("online", onOnline);
      window.removeEventListener("offline", onOffline);
    };
  }, []);

  // A page seen before was painted from the client cache: fetch fresh data now.
  useEffect(() => {
    if (visited.current.has(pathname)) refresh.current(false);
    else visited.current.add(pathname);
  }, [pathname]);

  useEffect(
    () => () => {
      if (timer.current) clearTimeout(timer.current);
      if (flashTimer.current) clearTimeout(flashTimer.current);
    },
    [],
  );

  const label = flash ? "Updated" : status === "live" ? "Live" : status === "offline" ? "Offline" : "Connecting";
  const tip =
    status === "live"
      ? "This page updates by itself when data changes."
      : status === "offline"
        ? "No connection. The page updates again when you're back online."
        : "Connecting to live updates…";

  return (
    <Tooltip>
      <TooltipTrigger
        aria-live="polite"
        className="bg-card ring-ov/[0.05] text-muted-foreground hidden h-12 items-center gap-2 rounded-2xl px-4 text-sm ring-1 sm:flex"
      >
        <span className="relative flex size-2">
          {status === "live" ? (
            <span className="absolute inset-0 animate-ping rounded-full bg-emerald-400 opacity-60 motion-reduce:hidden" />
          ) : null}
          <span
            className={cn(
              "relative size-2 rounded-full transition-colors duration-(--m-panel)",
              status === "live" ? "bg-emerald-400" : status === "offline" ? "bg-destructive" : "bg-(--brand-gold)",
            )}
          />
        </span>
        <span className={cn("tabular-nums transition-colors duration-(--m-panel)", (flash || pending) && "text-foreground")}>{label}</span>
      </TooltipTrigger>
      <TooltipContent>{tip}</TooltipContent>
    </Tooltip>
  );
}
