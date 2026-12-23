import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { Badge } from "@/components/ui/badge";
import { requirePermission } from "@/lib/auth";
import { publicEnv } from "@/lib/env";
import { createClient } from "@/lib/supabase/server";
import { cn } from "@/lib/utils";

export const metadata = { title: "Health" };

type Overview = {
  db_ok: boolean;
  remote_logs_on: boolean;
  log_retention_days: number;
  log_lines_24h: number;
  log_lines_7d: number;
  error_lines_24h: number;
  panel_lines_24h: number;
};

const FUNCTIONS = ["metadata-tmdb", "push-send", "account-delete"] as const;
const fmt = new Intl.NumberFormat("en");

async function ping(path: string) {
  const started = Date.now();
  try {
    const res = await fetch(`${publicEnv.NEXT_PUBLIC_SUPABASE_URL}${path}`, {
      headers: { apikey: publicEnv.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY },
      cache: "no-store",
      signal: AbortSignal.timeout(8000),
    });
    return { ok: res.status > 0 && res.status < 500, status: res.status, ms: Date.now() - started };
  } catch {
    return { ok: false, status: 0, ms: Date.now() - started };
  }
}

export default function HealthPage() {
  return (
    <>
      <PageHeader
        title="Health"
        description="Supabase reachability, edge function answers, and uploaded app log volume. Function runtime errors stay in the Supabase dashboard."
      />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <HealthContent />
      </Suspense>
    </>
  );
}

async function HealthContent() {
  await requirePermission("settings.read", "/health");
  const supabase = await createClient();
  const [{ data, error }, auth, rest, ...fns] = await Promise.all([
    supabase.rpc("admin_health_overview"),
    ping("/auth/v1/health"),
    ping("/rest/v1/"),
    ...FUNCTIONS.map((name) => ping(`/functions/v1/${name}`)),
  ]);
  if (error || !data) return <ErrorState description="Health numbers could not be loaded. Refresh to try again." />;
  const s = data as unknown as Overview;

  return (
    <div className="flex flex-col gap-8">
      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
        <Stat label="Log lines, 24 h" value={s.log_lines_24h} />
        <Stat label="Log lines, 7 d" value={s.log_lines_7d} />
        <Stat label="App errors, 24 h" value={s.error_lines_24h} />
        <Stat label="Panel lines, 24 h" value={s.panel_lines_24h} />
      </div>

      <section className="space-y-3">
        <h2 className="text-xl font-semibold tracking-tight">Supabase</h2>
        <ul className="divide-y divide-ov/10 overflow-hidden rounded-[28px] border border-ov/10">
          <HealthRow label="Database" ok={s.db_ok} detail={s.db_ok ? "Overview query answered" : "No answer"} />
          <HealthRow label="Auth" ok={auth.ok} detail={auth.ok ? `${auth.status} · ${auth.ms} ms` : "No answer"} />
          <HealthRow label="REST" ok={rest.ok} detail={rest.ok ? `${rest.status} · ${rest.ms} ms` : "No answer"} />
        </ul>
      </section>

      <section className="space-y-3">
        <h2 className="text-xl font-semibold tracking-tight">Edge functions</h2>
        <ul className="divide-y divide-ov/10 overflow-hidden rounded-[28px] border border-ov/10">
          {FUNCTIONS.map((name, i) => (
            <HealthRow
              key={name}
              label={name}
              ok={fns[i]?.ok ?? false}
              detail={fns[i]?.ok ? `${fns[i].status} · ${fns[i].ms} ms` : "No answer"}
            />
          ))}
        </ul>
        <p className="text-muted-foreground text-sm">
          A 401 or 404 still means the function answered. Runtime error counts are in the Supabase dashboard.
        </p>
      </section>

      <section className="space-y-3">
        <h2 className="text-xl font-semibold tracking-tight">App logs</h2>
        <p className="text-muted-foreground text-sm">
          Remote logs are {s.remote_logs_on ? "on" : "off"}. Lines are kept for {s.log_retention_days} days.
        </p>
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

function HealthRow({ label, ok, detail }: { label: string; ok: boolean; detail: string }) {
  return (
    <li className="flex items-center justify-between gap-3 px-4 py-3 text-sm">
      <span>{label}</span>
      <span className="flex items-center gap-2">
        <span className="text-muted-foreground">{detail}</span>
        <Badge className={cn("rounded-full", ok ? "bg-emerald-500/15 text-emerald-400" : "bg-destructive/15 text-destructive")}>
          {ok ? "Up" : "Down"}
        </Badge>
      </span>
    </li>
  );
}
