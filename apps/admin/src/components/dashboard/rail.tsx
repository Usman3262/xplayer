"use client";

import { useState } from "react";

import type { DashboardStats } from "@/lib/dashboard-types";
import { cn } from "@/lib/utils";

const time = (iso: string) =>
  new Intl.DateTimeFormat("en", { hour: "2-digit", minute: "2-digit", hour12: false }).format(new Date(iso));
const day = (iso: string) => new Intl.DateTimeFormat("en", { month: "short", day: "numeric" }).format(new Date(iso));
const fmt = new Intl.NumberFormat("en");
const compact = new Intl.NumberFormat("en", { notation: "compact", maximumFractionDigits: 1 });

/** Avatar tones: lavender, yellow, violet, rose (the reference's portrait rings). */
const TONES = ["bg-lavender", "bg-[var(--brand-gold)] text-black", "bg-primary text-white", "bg-[#ff8fb1] text-black"];
/** Small corner badges alternate yellow / lavender like the break timers. */
const BADGES = ["bg-[var(--brand-gold)] text-black", "bg-lavender"];

/** Right rail after the reference: text tabs, person rows with a corner badge, the gradient card. */
export function DashboardRail({ stats }: { stats: DashboardStats }) {
  const canSeeActivity = stats.recent_activity !== null;
  const [tab, setTab] = useState<"activity" | "numbers">(canSeeActivity ? "activity" : "numbers");
  const tabs = (["activity", "numbers"] as const).filter((t) => t === "numbers" || canSeeActivity);

  return (
    <aside className="flex h-fit flex-col gap-5 xl:sticky xl:top-6">
      <div className="flex items-end justify-between">
        <h2 className="text-2xl font-semibold tracking-tight">{tab === "activity" ? "Activity" : "Numbers"}</h2>
        <div className="flex gap-4 text-sm" role="tablist">
          {tabs.map((t) => (
            <button
              key={t}
              type="button"
              role="tab"
              aria-selected={tab === t}
              onClick={() => setTab(t)}
              className={cn(
                "capitalize transition-colors duration-(--m-out) hover:duration-(--m-in)",
                tab === t ? "text-foreground font-medium" : "text-muted-foreground hover:text-foreground",
              )}
            >
              {t}
            </button>
          ))}
        </div>
      </div>

      {/* key = tab: the list settles in again on each switch (same 260 ms entrance as pages). */}
      <ul key={tab} className="page-enter space-y-2.5">
        {tab === "activity" && stats.recent_activity ? (
          stats.recent_activity.length === 0 ? (
            <li className="text-muted-foreground bg-card rounded-3xl p-5 text-center text-sm">No admin activity yet.</li>
          ) : (
            stats.recent_activity.slice(0, 6).map((a, i) => {
              const who = a.actor_email?.split("@")[0] ?? "System";
              return (
                <li key={a.id} className="bg-card relative flex items-center gap-3 rounded-3xl p-3.5 pr-4">
                  <span className={cn("flex size-11 shrink-0 items-center justify-center rounded-full text-sm font-semibold", TONES[i % TONES.length])}>
                    {who[0]?.toUpperCase()}
                  </span>
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-[15px] font-medium">{who}</p>
                    <p className="text-muted-foreground truncate text-xs">
                      {a.action} · {a.entity.replaceAll("_", " ")}
                    </p>
                  </div>
                  <span
                    title={day(a.created_at)}
                    className={cn("absolute top-2 right-3 rounded-full px-2 py-0.5 text-[10px] font-semibold tabular-nums", BADGES[i % 2])}
                  >
                    {time(a.created_at)}
                  </span>
                </li>
              );
            })
          )
        ) : (
          [
            { label: "Users", value: stats.users.total, hint: `${fmt.format(stats.users.guests)} guests` },
            { label: "Active this week", value: stats.users.active_7d, hint: `${fmt.format(stats.users.new_7d)} new` },
            { label: "Matches today", value: stats.sports.today, hint: `${stats.sports.live} live · ${stats.sports.upcoming} upcoming` },
            { label: "Admins", value: stats.users.admins, hint: stats.users.suspended ? `${stats.users.suspended} users suspended` : "no suspended users" },
          ].map((row, i) => (
            <li key={row.label} className="bg-card relative flex items-center gap-3 rounded-3xl p-3.5 pr-4">
              <span className={cn("flex size-11 shrink-0 items-center justify-center rounded-full text-sm font-semibold", TONES[i % TONES.length])}>
                {row.label[0]}
              </span>
              <div className="min-w-0 flex-1">
                <p className="text-[15px] font-medium">{row.label}</p>
                <p className="text-muted-foreground truncate text-xs">{row.hint}</p>
              </div>
              <span className={cn("absolute top-2 right-3 rounded-full px-2 py-0.5 text-[10px] font-semibold tabular-nums", BADGES[i % 2])}>
                {compact.format(row.value)}
              </span>
            </li>
          ))
        )}
      </ul>

      {/* The one highlight card: violet → amber, big number. */}
      <div className="bg-brand-gradient flex flex-col items-center rounded-[28px] px-6 py-8 text-center text-black shadow-[0_24px_60px_-28px_var(--primary)]">
        <div className="flex -space-x-2">
          {["bg-lavender", "bg-[var(--brand-gold)]", "bg-white"].map((c, i) => (
            <span key={i} className={cn("size-8 rounded-full ring-2 ring-white/70", c)} />
          ))}
        </div>
        <p className="mt-4 text-5xl font-bold tracking-tight tabular-nums">+{compact.format(stats.users.new_7d)}</p>
        <p className="mt-1 text-sm font-medium">new users this week</p>
        <p className="mt-0.5 text-xs opacity-70">{fmt.format(stats.users.total)} in total</p>
      </div>
    </aside>
  );
}
