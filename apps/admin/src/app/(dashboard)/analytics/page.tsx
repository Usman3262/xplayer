import Link from "next/link";
import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, EmptyState, ErrorState } from "@/components/states";
import { Badge } from "@/components/ui/badge";
import { buttonVariants } from "@/components/ui/button";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { parseTableParams, type SearchParamsRecord, withParams } from "@/lib/table-params";
import { cn } from "@/lib/utils";

export const metadata = { title: "Analytics" };

type Overview = {
  days: number;
  flag_on: boolean;
  active_devices: number;
  app_opens: number;
  plays: number;
  errors: number;
  by_kind: { kind: string; plays: number }[];
  by_panel: { panel: string; plays: number; opens: number }[];
  by_platform: { platform: string; devices: number; opens: number }[];
  top_titles: { kind: string; title: string; tmdb_id: number | null; plays: number }[];
  errors_by_kind: { error: string; count: number }[];
  daily: { day: string; opens: number; plays: number; errors: number; devices: number }[];
};

const KIND: Record<string, string> = { movie: "Movies", series: "Series", live: "Live", episode: "Episodes" };
const PANEL: Record<string, string> = { xtream: "Xtream", m3u: "M3U", stalker: "Stalker / MAC", unknown: "Unknown" };
const PLATFORM: Record<string, string> = { android: "Android", ios: "iPhone", android_tv: "Android TV", web: "Web" };
const RANGES = [7, 14, 30] as const;
const fmt = new Intl.NumberFormat("en");
const dayFmt = new Intl.DateTimeFormat("en", { dateStyle: "medium" });

export default function AnalyticsPage({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  return (
    <>
      <PageHeader
        title="Analytics"
        description="Batched app opens, plays and errors. No panel logins or stream links. Top titles can fill a Top 10 list set to most watched on Onn Player."
      />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <AnalyticsContent searchParams={searchParams} />
      </Suspense>
    </>
  );
}

async function AnalyticsContent({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  await requirePermission("analytics.read", "/analytics");
  const sp = await searchParams;
  const { filters } = parseTableParams(sp, { filterKeys: ["days"] });
  const days = RANGES.includes(Number(filters.days) as (typeof RANGES)[number]) ? Number(filters.days) : 7;
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("admin_analytics_overview", { p_days: days });
  if (error || !data) return <ErrorState description="Analytics could not be loaded. Refresh to try again." />;
  const s = data as unknown as Overview;

  return (
    <div className="flex flex-col gap-8">
      <div className="flex flex-wrap items-center gap-2">
        {RANGES.map((n) => (
          <Link
            key={n}
            href={withParams("/analytics", sp, { days: n === 7 ? null : String(n) })}
            className={cn(buttonVariants({ variant: days === n ? "default" : "ghost" }), "rounded-full")}
          >
            Last {n} days
          </Link>
        ))}
        <Badge className={s.flag_on ? "rounded-full bg-emerald-500/15 text-emerald-400" : "bg-destructive/15 text-destructive rounded-full"}>
          {s.flag_on ? "Collecting" : "Flag off"}
        </Badge>
      </div>

      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
        <Stat label="Active devices" value={s.active_devices} />
        <Stat label="App opens" value={s.app_opens} />
        <Stat label="Plays" value={s.plays} />
        <Stat label="Errors" value={s.errors} />
      </div>

      <section className="grid gap-6 lg:grid-cols-2">
        <Breakdown title="Plays by kind" empty="No plays in this range." rows={s.by_kind.map((r) => [KIND[r.kind] ?? r.kind, r.plays])} />
        <Breakdown
          title="Panel types"
          empty="No panel types in this range."
          rows={s.by_panel.map((r) => [PANEL[r.panel] ?? r.panel, r.plays, `${fmt.format(r.opens)} opens`])}
        />
        <Breakdown
          title="Platforms"
          empty="No devices in this range."
          rows={s.by_platform.map((r) => [PLATFORM[r.platform] ?? r.platform, r.devices, `${fmt.format(r.opens)} opens`])}
        />
        <Breakdown title="Errors" empty="No errors in this range." rows={s.errors_by_kind.map((r) => [r.error, r.count])} />
      </section>

      <section className="space-y-3">
        <h2 className="text-xl font-semibold tracking-tight">Top titles</h2>
        {s.top_titles.length === 0 ? (
          <EmptyState title="No plays yet" description="Titles appear after a rebuilt app plays something from a panel." />
        ) : (
          <div className="overflow-hidden rounded-[28px] border border-ov/10">
            <table className="w-full text-sm">
              <thead className="text-muted-foreground text-left">
                <tr className="border-b border-ov/10">
                  <th className="px-4 py-3 font-medium">Title</th>
                  <th className="px-4 py-3 font-medium">Kind</th>
                  <th className="px-4 py-3 text-right font-medium">Plays</th>
                </tr>
              </thead>
              <tbody>
                {s.top_titles.map((r) => (
                  <tr key={`${r.kind}:${r.title}`} className="border-b border-ov/10 last:border-0">
                    <td className="px-4 py-3">{r.title}</td>
                    <td className="text-muted-foreground px-4 py-3">{KIND[r.kind] ?? r.kind}</td>
                    <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.plays)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      <section className="space-y-3">
        <h2 className="text-xl font-semibold tracking-tight">Daily</h2>
        <div className="overflow-hidden rounded-[28px] border border-ov/10">
          <table className="w-full text-sm">
            <thead className="text-muted-foreground text-left">
              <tr className="border-b border-ov/10">
                <th className="px-4 py-3 font-medium">Day</th>
                <th className="px-4 py-3 text-right font-medium">Devices</th>
                <th className="px-4 py-3 text-right font-medium">Opens</th>
                <th className="px-4 py-3 text-right font-medium">Plays</th>
                <th className="px-4 py-3 text-right font-medium">Errors</th>
              </tr>
            </thead>
            <tbody>
              {s.daily.map((r) => (
                <tr key={r.day} className="border-b border-ov/10 last:border-0">
                  <td className="px-4 py-3">{dayFmt.format(new Date(`${r.day}T00:00:00Z`))}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.devices)}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.opens)}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.plays)}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.errors)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}

function Stat({ label, value }: { label: string; value: number }) {
  return (
    <div className="bg-panel-plum rounded-[28px] p-6">
      <p className="text-muted-foreground text-sm">{label}</p>
      <p className="mt-2 text-4xl font-semibold tracking-tight tabular-nums">{fmt.format(value ?? 0)}</p>
    </div>
  );
}

function Breakdown({ title, empty, rows }: { title: string; empty: string; rows: [string, number, string?][] }) {
  return (
    <div className="space-y-3">
      <h2 className="text-xl font-semibold tracking-tight">{title}</h2>
      {rows.length === 0 ? (
        <p className="text-muted-foreground text-sm">{empty}</p>
      ) : (
        <ul className="divide-y divide-ov/10 overflow-hidden rounded-[28px] border border-ov/10">
          {rows.map(([label, n, extra]) => (
            <li key={label} className="flex items-center justify-between gap-3 px-4 py-3 text-sm">
              <span>{label}</span>
              <span className="text-muted-foreground tabular-nums">
                {fmt.format(n)}
                {extra ? ` · ${extra}` : ""}
              </span>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
