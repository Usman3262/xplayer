import { ChevronRight } from "lucide-react";
import Link from "next/link";
import { Suspense } from "react";

import { DataTable, type Column } from "@/components/data-table/data-table";
import { TableToolbar } from "@/components/data-table/toolbar";
import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { Badge } from "@/components/ui/badge";
import { buttonVariants } from "@/components/ui/button";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { parseTableParams, type SearchParamsRecord, withParams } from "@/lib/table-params";
import { cn } from "@/lib/utils";

import { GrantForm, GrantRowActions } from "./grant-controls";
import { PlanCards, type PlanRow } from "./plan-controls";

export const metadata = { title: "Subscriptions" };

type GrantRow = {
  user_id: string;
  email: string;
  plan_id: string;
  plan_key: string;
  plan_name: string;
  status: string;
  starts_at: string;
  ends_at: string | null;
  note: string | null;
  updated_at: string;
};

const PAGE_SIZE = 25;
const dt = new Intl.DateTimeFormat("en", { dateStyle: "medium", timeStyle: "short" });
const when = (iso: string | null) => (iso ? dt.format(new Date(iso)) : "—");

export default function SubscriptionsPage({ searchParams }: PageProps<"/subscriptions">) {
  return (
    <>
      <PageHeader
        title="Subscriptions"
        description="Plans, limits and manual grants. Accounts without a grant use the default plan. Payments come later."
      />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <SubscriptionsContent searchParams={searchParams} />
      </Suspense>
    </>
  );
}

async function SubscriptionsContent({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  const admin = await requirePermission("subscriptions.read", "/subscriptions");
  const canWrite = admin.can("subscriptions.write");
  const sp = await searchParams;
  const { q, filters } = parseTableParams(sp, { filterKeys: ["before"] });
  const supabase = await createClient();

  const [plansRes, list, counts, flags] = await Promise.all([
    supabase.rpc("admin_list_plans"),
    supabase.rpc("admin_list_entitlements", { p_search: q || undefined, p_before: filters.before, p_limit: PAGE_SIZE + 1 }),
    supabase.rpc("admin_entitlement_counts"),
    supabase.from("feature_flags").select("key,name").order("name"),
  ]);
  if (plansRes.error || list.error) return <ErrorState description="Subscriptions could not be loaded. Refresh to try again." />;

  const plans = ((plansRes.data ?? []) as PlanRow[]).map((p) => ({
    ...p,
    features: (p.features && typeof p.features === "object" && !Array.isArray(p.features) ? p.features : {}) as Record<string, boolean>,
  }));
  const all = (list.data ?? []) as GrantRow[];
  const rows = all.slice(0, PAGE_SIZE);
  const last = rows.at(-1);
  const hasMore = all.length > PAGE_SIZE;
  const c = counts.data?.[0];

  const columns: Column<GrantRow>[] = [
    {
      key: "user",
      header: "Account",
      cell: (r) => <span className="truncate text-sm font-medium">{r.email}</span>,
    },
    {
      key: "plan",
      header: "Plan",
      cell: (r) => (
        <div className="space-y-0.5">
          <p className="text-sm">{r.plan_name}</p>
          <p className="text-muted-foreground font-mono text-xs">{r.plan_key}</p>
        </div>
      ),
    },
    {
      key: "status",
      header: "Status",
      className: "w-28",
      cell: (r) => {
        const tone =
          r.status === "active" ? "bg-emerald-500/15 text-emerald-400" : r.status === "expired" ? "bg-amber-500/15 text-amber-400" : "bg-destructive/15 text-destructive";
        return <Badge className={cn("rounded-full capitalize", tone)}>{r.status}</Badge>;
      },
    },
    {
      key: "ends",
      header: "Ends",
      className: "w-44 whitespace-nowrap",
      cell: (r) => <span className="text-muted-foreground text-sm tabular-nums">{r.ends_at ? when(r.ends_at) : "No expiry"}</span>,
    },
    ...(canWrite
      ? [
          {
            key: "actions",
            header: "",
            className: "w-48",
            cell: (r: GrantRow) => (r.status === "revoked" ? null : <GrantRowActions userId={r.user_id} email={r.email} />),
          },
        ]
      : []),
  ];

  return (
    <div className="flex flex-col gap-5">
      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <Stat label="Plans" value={c?.plans} />
        <Stat label="Grants" value={c?.grants} />
        <Stat label="Active" value={c?.active} />
        <Stat label="Expired" value={c?.expired} />
      </div>
      <PlanCards plans={plans} flags={flags.data ?? []} canWrite={canWrite} />
      {canWrite ? <GrantForm plans={plans} /> : null}
      <TableToolbar searchPlaceholder="Search email or plan" />
      <DataTable
        columns={columns}
        rows={rows}
        rowKey={(r) => r.user_id}
        path="/subscriptions"
        searchParams={sp}
        page={1}
        pageSize={PAGE_SIZE}
        hasNext={false}
        emptyTitle={q ? "No matching grants" : "No grants yet"}
        emptyDescription="Everyone is on the default plan until you grant another one."
      />
      <div className="flex justify-end gap-2">
        {filters.before ? (
          <Link href={withParams("/subscriptions", sp, { before: null })} className={cn(buttonVariants({ variant: "ghost" }), "rounded-full")}>
            Back to newest
          </Link>
        ) : null}
        {hasMore && last ? (
          <Link href={withParams("/subscriptions", sp, { before: last.updated_at })} className={cn(buttonVariants({ variant: "outline" }), "rounded-full")}>
            Older grants <ChevronRight />
          </Link>
        ) : null}
      </div>
    </div>
  );
}

function Stat({ label, value }: { label: string; value: number | undefined }) {
  return (
    <div className="bg-panel-plum rounded-[28px] p-6">
      <p className="text-muted-foreground text-sm">{label}</p>
      <p className="mt-2 text-4xl font-semibold tracking-tight tabular-nums">{value ?? "—"}</p>
    </div>
  );
}
