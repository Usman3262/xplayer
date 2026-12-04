import { Suspense } from "react";

import { DashboardRail } from "@/components/dashboard/rail";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import type { DashboardStats } from "@/lib/dashboard-types";
import { createClient } from "@/lib/supabase/server";

export const metadata = { title: "Dashboard" };

export default function DashboardPage() {
  return (
    <Suspense fallback={<CardsSkeleton count={6} />}>
      <DashboardContent />
    </Suspense>
  );
}

const fmt = new Intl.NumberFormat("en");
const dayFmt = new Intl.DateTimeFormat("en", { day: "2-digit" });
const monFmt = new Intl.DateTimeFormat("en", { month: "short" });

async function DashboardContent() {
  const admin = await requirePermission("dashboard.read", "/");
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("admin_dashboard_stats");
  if (error || !data) {
    return <ErrorState description="The dashboard numbers could not be loaded. Refresh to try again." />;
  }
  const s = data as unknown as DashboardStats;
  const name = (admin.email ?? "").split("@")[0] || "there";

  return (
    <div className="grid gap-8 xl:grid-cols-[minmax(0,1fr)_330px]">
      <div className="flex min-w-0 flex-col gap-10">
        <div className="space-y-2">
          <p className="text-muted-foreground text-sm">Hey {name}</p>
          <h1 className="text-3xl font-semibold tracking-tight md:text-[2.1rem]">
            {s.customization.maintenance_now
              ? "Maintenance mode is on for the apps"
              : `Config v${s.config?.version ?? 0} is live for ${fmt.format(s.users.total)} users`}
          </h1>
        </div>

        <Statistics weeks={s.signups_weekly ?? []} newThisWeek={s.users.new_7d} />

        <section className="space-y-5">
          <h2 className="text-2xl font-semibold tracking-tight">At a glance</h2>
          <div className="grid gap-4 md:grid-cols-3">
            <FeaturesCard on={s.customization.flags_on} total={s.customization.flags_total} sections={s.customization.sections} />
            <CatalogCard catalog={s.catalog} />
            <LiveCard stats={s} />
          </div>
        </section>
      </div>

      <DashboardRail stats={s} />
    </div>
  );
}

/**
 * "Statistics" block of the reference: the weeks as chips (this week in
 * lavender), then a smooth violet area with the running average as a dashed
 * yellow line. Pure SVG, rendered on the server.
 */
function Statistics({ weeks, newThisWeek }: { weeks: { week: string; count: number }[]; newThisWeek: number }) {
  const W = 1000;
  const H = 220;
  const pad = 12;
  const counts = weeks.map((w) => w.count);
  const max = Math.max(1, ...counts) * 1.15;
  const x = (i: number) => (weeks.length <= 1 ? W / 2 : pad + (i * (W - pad * 2)) / (weeks.length - 1));
  const y = (v: number) => H - pad - (v / max) * (H - pad * 2);
  const pts = counts.map((c, i) => [x(i), y(c)] as const);
  const avg = counts.map((_, i) => counts.slice(0, i + 1).reduce((a, b) => a + b, 0) / (i + 1));
  const avgPts = avg.map((c, i) => [x(i), y(c)] as const);
  const line = smooth(pts);
  const area = pts.length ? `${line} L ${pts[pts.length - 1][0]} ${H} L ${pts[0][0]} ${H} Z` : "";
  const ticks = [1, 0.66, 0.33].map((t) => Math.round((max / 1.15) * t));

  return (
    <section className="space-y-5">
      <div className="flex flex-wrap items-end justify-between gap-3">
        <h2 className="text-2xl font-semibold tracking-tight">New users</h2>
        <p className="text-muted-foreground text-sm">
          <span className="text-foreground font-medium">{fmt.format(newThisWeek)}</span> in the last 7 days
        </p>
      </div>

      <div className="no-scrollbar flex gap-2 overflow-x-auto">
        {weeks.map((w, i) => {
          const last = i === weeks.length - 1;
          const d = new Date(w.week);
          return (
            <div
              key={w.week}
              className={
                last
                  ? "bg-lavender flex min-w-[76px] flex-1 flex-col items-center rounded-2xl py-3"
                  : "bg-card flex min-w-[76px] flex-1 flex-col items-center rounded-2xl py-3"
              }
            >
              <span className="text-lg font-semibold tabular-nums">{dayFmt.format(d)}</span>
              <span className={last ? "text-xs opacity-70" : "text-muted-foreground text-xs"}>
                {last ? "This wk" : monFmt.format(d)}
              </span>
              <span className={last ? "mt-1 text-xs font-medium" : "text-muted-foreground mt-1 text-xs tabular-nums"}>
                {fmt.format(w.count)}
              </span>
            </div>
          );
        })}
      </div>

      <div className="panel relative p-5 md:p-6">
        <div className="text-muted-foreground pointer-events-none absolute inset-y-6 left-5 flex flex-col justify-between text-[11px] tabular-nums">
          {ticks.map((t, i) => (
            <span key={i}>{fmt.format(t)}</span>
          ))}
        </div>
        <svg viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" className="ml-8 h-56 w-[calc(100%-2rem)] overflow-visible" aria-label="New users per week">
          <defs>
            <linearGradient id="area" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="var(--primary)" stopOpacity="0.55" />
              <stop offset="100%" stopColor="var(--primary)" stopOpacity="0.02" />
            </linearGradient>
          </defs>
          {[0.25, 0.5, 0.75].map((t) => (
            <line key={t} x1="0" x2={W} y1={H * t} y2={H * t} stroke="white" strokeOpacity="0.05" vectorEffect="non-scaling-stroke" />
          ))}
          {area ? <path d={area} fill="url(#area)" /> : null}
          {line ? <path d={line} fill="none" stroke="var(--primary)" strokeWidth="2.5" vectorEffect="non-scaling-stroke" /> : null}
          {avgPts.length > 1 ? (
            <path d={smooth(avgPts)} fill="none" stroke="var(--brand-gold)" strokeWidth="2" strokeDasharray="6 7" vectorEffect="non-scaling-stroke" />
          ) : null}
        </svg>
        <div className="text-muted-foreground mt-3 ml-8 flex items-center gap-5 text-xs">
          <Key className="bg-primary" label="Sign-ups" />
          <Key className="bg-[var(--brand-gold)]" label="Running average" />
        </div>
      </div>
    </section>
  );
}

/** Catmull-Rom through the points as cubic Béziers (a soft curve, no overshoot past the ends). */
function smooth(p: readonly (readonly [number, number])[]): string {
  if (p.length === 0) return "";
  if (p.length === 1) return `M ${p[0][0]} ${p[0][1]}`;
  let d = `M ${p[0][0]} ${p[0][1]}`;
  for (let i = 0; i < p.length - 1; i++) {
    const p0 = p[i - 1] ?? p[i];
    const p1 = p[i];
    const p2 = p[i + 1];
    const p3 = p[i + 2] ?? p2;
    const c1 = [p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6];
    const c2 = [p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6];
    d += ` C ${c1[0]} ${c1[1]}, ${c2[0]} ${c2[1]}, ${p2[0]} ${p2[1]}`;
  }
  return d;
}

function Key({ className, label }: { className: string; label: string }) {
  return (
    <span className="flex items-center gap-2">
      <span className={`h-1.5 w-4 rounded-full ${className}`} />
      {label}
    </span>
  );
}

function FeaturesCard({ on, total, sections }: { on: number; total: number; sections: number }) {
  const pct = total ? Math.round((on / total) * 100) : 0;
  return (
    <div className="bg-panel-plum flex flex-col rounded-[28px] p-6">
      <p className="text-muted-foreground text-sm">Features on</p>
      <div className="flex flex-1 items-center justify-center py-5">
        <div
          className="relative flex size-36 items-center justify-center rounded-full"
          style={{ background: `conic-gradient(var(--primary) ${pct * 3.6}deg, color-mix(in oklab, var(--primary) 16%, transparent) 0deg)` }}
        >
          <div className="flex size-[7.25rem] flex-col items-center justify-center rounded-full bg-[#140f1c]">
            <span className="text-3xl font-semibold tabular-nums">{pct}%</span>
            <span className="text-muted-foreground text-[11px]">
              {on} of {total}
            </span>
          </div>
        </div>
      </div>
      <Dots filled={sections} total={Math.max(sections, 12)} label={`${sections} home sections`} />
    </div>
  );
}

/** Row of round dots (violet = used, yellow ring = the rest), like the reference's call dots. */
function Dots({ filled, total, label }: { filled: number; total: number; label: string }) {
  return (
    <div className="space-y-2">
      <div className="flex flex-wrap gap-1.5" aria-hidden>
        {Array.from({ length: Math.min(total, 24) }, (_, i) => (
          <span
            key={i}
            className={
              i < filled
                ? i % 3 === 2
                  ? "size-3.5 rounded-full bg-[var(--brand-gold)]"
                  : "bg-primary size-3.5 rounded-full"
                : "size-3.5 rounded-full border-2 border-[var(--brand-gold)]/70"
            }
          />
        ))}
      </div>
      <p className="text-muted-foreground text-xs">{label}</p>
    </div>
  );
}

function CatalogCard({ catalog }: { catalog: DashboardStats["catalog"] }) {
  const rows = [
    { label: "Movies", value: catalog.movies, color: "bg-primary" },
    { label: "Series", value: catalog.series, color: "bg-[var(--brand-gold)]" },
    { label: "Episodes", value: catalog.episodes, color: "bg-[var(--chart-3)]" },
    { label: "Channels", value: catalog.channels, color: "bg-[var(--chart-4)]" },
  ];
  const max = Math.max(1, ...rows.map((r) => r.value));
  return (
    <div className="bg-panel-plum flex flex-col rounded-[28px] p-6">
      <p className="text-muted-foreground text-sm">Titles with metadata</p>
      <p className="mt-1 text-3xl font-semibold tabular-nums">{fmt.format(catalog.movies + catalog.series)}</p>
      <ul className="mt-5 space-y-3.5">
        {rows.map((r) => (
          <li key={r.label} className="space-y-1.5">
            <div className="flex justify-between text-xs">
              <span className="text-muted-foreground">{r.label}</span>
              <span className="tabular-nums">{fmt.format(r.value)}</span>
            </div>
            <div className="h-2 rounded-full bg-white/[0.05]">
              <div className={`h-2 rounded-full ${r.color}`} style={{ width: `${Math.max(3, (r.value / max) * 100)}%` }} />
            </div>
          </li>
        ))}
      </ul>
      <p className="text-muted-foreground mt-auto pt-5 text-xs">
        {fmt.format(catalog.misses_7d)} lookups without a match in 7 days
      </p>
    </div>
  );
}

function LiveCard({ stats }: { stats: DashboardStats }) {
  const rows = [
    { label: "Live now", value: stats.sports.live, tone: "text-[var(--brand-gold)]" },
    { label: "Today", value: stats.sports.today, tone: "" },
    { label: "Upcoming", value: stats.sports.upcoming, tone: "" },
  ];
  return (
    <div className="bg-panel-plum flex flex-col rounded-[28px] p-6">
      <p className="text-muted-foreground text-sm">Matches</p>
      <div className="mt-4 grid grid-cols-3 gap-2">
        {rows.map((r) => (
          <div key={r.label} className="rounded-2xl bg-white/[0.04] p-3 text-center">
            <p className={`text-2xl font-semibold tabular-nums ${r.tone}`}>{fmt.format(r.value)}</p>
            <p className="text-muted-foreground mt-0.5 text-[11px]">{r.label}</p>
          </div>
        ))}
      </div>
      <div className="mt-auto space-y-3 pt-6 text-sm">
        <Row label="Banners" value={stats.customization.banners} />
        <Row label="Panel types" value={stats.customization.panel_types} />
        <Row label="Active this week" value={stats.users.active_7d} />
      </div>
    </div>
  );
}

function Row({ label, value }: { label: string; value: number }) {
  return (
    <div className="flex items-center justify-between border-t border-white/[0.06] pt-3">
      <span className="text-muted-foreground">{label}</span>
      <span className="font-medium tabular-nums">{fmt.format(value)}</span>
    </div>
  );
}
