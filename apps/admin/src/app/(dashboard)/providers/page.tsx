import Link from "next/link";
import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, EmptyState, ErrorState } from "@/components/states";
import { buttonVariants } from "@/components/ui/button";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { parseTableParams, type SearchParamsRecord, withParams } from "@/lib/table-params";
import { cn } from "@/lib/utils";

export const metadata = { title: "Providers" };

type Health = {
  days: number;
  hosts: { host: string; requests: number; ok: number; errors: number; timeouts: number; rate_limited: number }[];
  daily: { day: string; requests: number; errors: number; timeouts: number; rate_limited: number }[];
};

const RANGES = [7, 14, 30] as const;
const fmt = new Intl.NumberFormat("en");
const dayFmt = new Intl.DateTimeFormat("en", { dateStyle: "medium" });

export default function ProvidersPage({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  return (
    <>
      <PageHeader
        title="Providers"
        description="Panel host health from scrubbed app logs. Host names only — no logins, paths or stream links."
      />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <ProvidersContent searchParams={searchParams} />
      </Suspense>
    </>
  );
}

async function ProvidersContent({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  await requirePermission("providers.read", "/providers");
  const sp = await searchParams;
  const { filters } = parseTableParams(sp, { filterKeys: ["days"] });
  const days = RANGES.includes(Number(filters.days) as (typeof RANGES)[number]) ? Number(filters.days) : 7;
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("admin_provider_health", { p_days: days });
  if (error || !data) return <ErrorState description="Provider health could not be loaded. Refresh to try again." />;
  const s = data as unknown as Health;
  const hosts = s.hosts ?? [];

  return (
    <div className="flex flex-col gap-8">
      <div className="flex flex-wrap items-center gap-2">
        {RANGES.map((n) => (
          <Link
            key={n}
            href={withParams("/providers", sp, { days: n === 7 ? null : String(n) })}
            className={cn(buttonVariants({ variant: days === n ? "default" : "ghost" }), "rounded-full")}
          >
            Last {n} days
          </Link>
        ))}
      </div>

      {hosts.length === 0 ? (
        <EmptyState
          title="No panel hosts yet"
          description="Hosts appear after a rebuilt phone uploads panel log lines."
        />
      ) : (
        <div className="overflow-hidden rounded-[28px] border border-ov/10">
          <table className="w-full text-sm">
            <thead className="text-muted-foreground text-left">
              <tr className="border-b border-ov/10">
                <th className="px-4 py-3 font-medium">Host</th>
                <th className="px-4 py-3 text-right font-medium">Requests</th>
                <th className="px-4 py-3 text-right font-medium">OK</th>
                <th className="px-4 py-3 text-right font-medium">Errors</th>
                <th className="px-4 py-3 text-right font-medium">Timeouts</th>
                <th className="px-4 py-3 text-right font-medium">429</th>
              </tr>
            </thead>
            <tbody>
              {hosts.map((r) => (
                <tr key={r.host} className="border-b border-ov/10 last:border-0">
                  <td className="px-4 py-3 font-medium">{r.host}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.requests)}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.ok)}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.errors)}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.timeouts)}</td>
                  <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.rate_limited)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      <section className="space-y-3">
        <h2 className="text-xl font-semibold tracking-tight">Daily</h2>
        {(s.daily ?? []).length === 0 ? (
          <p className="text-muted-foreground text-sm">No daily totals in this range.</p>
        ) : (
          <div className="overflow-hidden rounded-[28px] border border-ov/10">
            <table className="w-full text-sm">
              <thead className="text-muted-foreground text-left">
                <tr className="border-b border-ov/10">
                  <th className="px-4 py-3 font-medium">Day</th>
                  <th className="px-4 py-3 text-right font-medium">Requests</th>
                  <th className="px-4 py-3 text-right font-medium">Errors</th>
                  <th className="px-4 py-3 text-right font-medium">Timeouts</th>
                  <th className="px-4 py-3 text-right font-medium">429</th>
                </tr>
              </thead>
              <tbody>
                {s.daily.map((r) => (
                  <tr key={r.day} className="border-b border-ov/10 last:border-0">
                    <td className="px-4 py-3">{dayFmt.format(new Date(`${r.day}T00:00:00Z`))}</td>
                    <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.requests)}</td>
                    <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.errors)}</td>
                    <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.timeouts)}</td>
                    <td className="px-4 py-3 text-right tabular-nums">{fmt.format(r.rate_limited)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </div>
  );
}
