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

import { CouponActiveToggle, CouponForm, CouponKindBadge, ReferralSettingsForm, type CouponRow, type CouponSettings, type RedemptionRow } from "./coupon-controls";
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
        description="Plans, limits, manual grants, and coupon / referral codes. Accounts without a grant use the default plan. Payments stay manual."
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
  const { q, filters } = parseTableParams(sp, { filterKeys: ["before", "cbefore"] });
  const supabase = await createClient();

  const [plansRes, list, counts, flags, settingsRes, couponsRes, redemptionsRes] = await Promise.all([
    supabase.rpc("admin_list_plans"),
    supabase.rpc("admin_list_entitlements", { p_search: q || undefined, p_before: filters.before, p_limit: PAGE_SIZE + 1 }),
    supabase.rpc("admin_entitlement_counts"),
    supabase.from("feature_flags").select("key,name").order("name"),
    supabase.rpc("admin_get_coupon_settings"),
    supabase.rpc("admin_list_coupons", { p_search: q || undefined, p_before: filters.cbefore, p_limit: PAGE_SIZE + 1 }),
    supabase.rpc("admin_list_coupon_redemptions", { p_limit: 10 }),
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
  const settings = (settingsRes.data ?? {
    referrals_enabled: false,
    referral_plan_id: null,
    referral_days: 7,
    referral_reward_days: 0,
    referral_max_redemptions: null,
  }) as CouponSettings;
  const couponAll = (couponsRes.data ?? []) as CouponRow[];
  const coupons = couponAll.slice(0, PAGE_SIZE);
  const couponLast = coupons.at(-1);
  const couponsMore = couponAll.length > PAGE_SIZE;
  const redemptions = (redemptionsRes.data ?? []) as RedemptionRow[];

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
      <ReferralSettingsForm settings={settings} plans={plans} canWrite={canWrite} />
      {canWrite ? <CouponForm plans={plans} /> : null}
      <div>
        <h2 className="mb-3 text-lg font-semibold tracking-tight">Codes</h2>
        {couponsRes.error ? (
          <ErrorState description="Codes could not be loaded. Refresh to try again." />
        ) : (
          <>
            <DataTable
              columns={[
                {
                  key: "code",
                  header: "Code",
                  cell: (r: CouponRow) => (
                    <div className="space-y-0.5">
                      <p className="font-mono text-sm font-medium">{r.code}</p>
                      <CouponKindBadge kind={r.kind} />
                    </div>
                  ),
                },
                {
                  key: "plan",
                  header: "Plan",
                  cell: (r: CouponRow) => (
                    <div className="space-y-0.5">
                      <p className="text-sm">{r.plan_name}</p>
                      <p className="text-muted-foreground text-xs tabular-nums">{r.duration_days} days</p>
                    </div>
                  ),
                },
                {
                  key: "uses",
                  header: "Uses",
                  className: "w-28",
                  cell: (r: CouponRow) => (
                    <span className="text-sm tabular-nums">
                      {r.redeemed_count}
                      {r.max_redemptions ? ` / ${r.max_redemptions}` : ""}
                    </span>
                  ),
                },
                {
                  key: "owner",
                  header: "Owner",
                  cell: (r: CouponRow) => <span className="text-muted-foreground text-sm">{r.owner_email ?? "—"}</span>,
                },
                {
                  key: "status",
                  header: "Status",
                  className: "w-24",
                  cell: (r: CouponRow) => (
                    <Badge className={cn("rounded-full", r.is_active ? "bg-emerald-500/15 text-emerald-400" : "bg-destructive/15 text-destructive")}>
                      {r.is_active ? "On" : "Off"}
                    </Badge>
                  ),
                },
                ...(canWrite
                  ? [{
                      key: "actions",
                      header: "",
                      className: "w-28",
                      cell: (r: CouponRow) => <CouponActiveToggle id={r.id} active={r.is_active} />,
                    }]
                  : []),
              ]}
              rows={coupons}
              rowKey={(r) => r.id}
              path="/subscriptions"
              searchParams={sp}
              page={1}
              pageSize={PAGE_SIZE}
              hasNext={false}
              emptyTitle={q ? "No matching codes" : "No codes yet"}
              emptyDescription="Create a coupon or turn on referral codes."
            />
            <div className="mt-3 flex justify-end gap-2">
              {filters.cbefore ? (
                <Link href={withParams("/subscriptions", sp, { cbefore: null })} className={cn(buttonVariants({ variant: "ghost" }), "rounded-full")}>
                  Newest codes
                </Link>
              ) : null}
              {couponsMore && couponLast ? (
                <Link href={withParams("/subscriptions", sp, { cbefore: couponLast.created_at })} className={cn(buttonVariants({ variant: "outline" }), "rounded-full")}>
                  Older codes <ChevronRight />
                </Link>
              ) : null}
            </div>
          </>
        )}
      </div>
      {redemptions.length ? (
        <div className="panel p-6">
          <h2 className="text-lg font-semibold tracking-tight">Recent redemptions</h2>
          <ul className="mt-3 space-y-2">
            {redemptions.map((r) => (
              <li key={r.id} className="flex flex-wrap items-baseline justify-between gap-2 text-sm">
                <span>
                  <span className="font-mono">{r.code}</span>
                  <span className="text-muted-foreground"> · {r.email} · {r.plan_name} · {r.days} days</span>
                </span>
                <span className="text-muted-foreground tabular-nums">{when(r.created_at)}</span>
              </li>
            ))}
          </ul>
        </div>
      ) : null}
      <TableToolbar searchPlaceholder="Search email, plan or code" />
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
