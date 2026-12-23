import { ChevronRight } from "lucide-react";
import Link from "next/link";
import { Suspense } from "react";

import { DataTable, type Column } from "@/components/data-table/data-table";
import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { Badge } from "@/components/ui/badge";
import { buttonVariants } from "@/components/ui/button";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { parseTableParams, type SearchParamsRecord, withParams } from "@/lib/table-params";
import { cn } from "@/lib/utils";

import { CancelPushButton, PushComposer } from "./push-composer";

export const metadata = { title: "Notifications" };

type Row = {
  id: string;
  title: string;
  body: string;
  link: string | null;
  platforms: string[] | null;
  countries: string[] | null;
  audience: string;
  user_id: string | null;
  status: string;
  send_at: string;
  finished_at: string | null;
  targeted: number;
  sent_count: number;
  failed_count: number;
  removed_count: number;
  error: string | null;
  created_at: string;
};

const PAGE_SIZE = 25;
const PLATFORM: Record<string, string> = { android: "Android", ios: "iPhone", android_tv: "Android TV" };
const AUDIENCE: Record<string, string> = { all: "Everyone", signed_in: "Signed-in", guests: "Guests" };
const STATUS: Record<string, { label: string; cls: string }> = {
  scheduled: { label: "Scheduled", cls: "bg-sky-500/15 text-sky-400" },
  sending: { label: "Sending", cls: "bg-amber-500/15 text-amber-400" },
  sent: { label: "Sent", cls: "bg-emerald-500/15 text-emerald-400" },
  failed: { label: "Failed", cls: "bg-destructive/15 text-destructive" },
  cancelled: { label: "Cancelled", cls: "bg-ov/[0.06] text-muted-foreground" },
};

export default function NotificationsPage({ searchParams }: PageProps<"/notifications">) {
  return (
    <>
      <PageHeader
        title="Notifications"
        description="Messages land in the signed-in app inbox. Push to the tray uses Firebase when it is set up. Guests get push only. Send now or at a set time."
      />
      <Suspense fallback={<CardsSkeleton count={2} />}>
        <NotificationsContent searchParams={searchParams} />
      </Suspense>
    </>
  );
}

const dt = new Intl.DateTimeFormat("en", { dateStyle: "medium", timeStyle: "short" });

async function NotificationsContent({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  const admin = await requirePermission("notifications.read", "/notifications");
  const canWrite = admin.can("notifications.write");
  const sp = await searchParams;
  const { filters } = parseTableParams(sp, { filterKeys: ["before"] });
  const supabase = await createClient();

  let q = supabase
    .from("push_campaigns")
    .select("id,title,body,link,platforms,countries,audience,user_id,status,send_at,finished_at,targeted,sent_count,failed_count,removed_count,error,created_at")
    .order("created_at", { ascending: false })
    .limit(PAGE_SIZE + 1);
  if (filters.before) q = q.lt("created_at", filters.before);
  const { data, error } = await q;
  if (error) return <ErrorState description="Notifications could not be loaded. Refresh to try again." />;

  const all = (data ?? []) as Row[];
  const rows = all.slice(0, PAGE_SIZE);
  const last = rows.at(-1);
  const hasMore = all.length > PAGE_SIZE;
  const notSetUp = rows.some((r) => r.status === "failed" && r.error?.includes("FCM_SERVICE_ACCOUNT"));

  const columns: Column<Row>[] = [
    {
      key: "message",
      header: "Message",
      cell: (r) => (
        <div className="min-w-0 space-y-0.5">
          <p className="truncate text-sm font-medium">{r.title}</p>
          <p className="text-muted-foreground line-clamp-2 text-xs">{r.body}</p>
          {r.link ? <p className="text-muted-foreground truncate text-xs">Opens {r.link}</p> : null}
        </div>
      ),
    },
    {
      key: "who",
      header: "Who",
      className: "w-52",
      cell: (r) => (
        <span className="text-muted-foreground text-xs">
          {r.user_id ? "One account" : AUDIENCE[r.audience] ?? r.audience}
          {r.platforms?.length ? ` · ${r.platforms.map((p) => PLATFORM[p] ?? p).join(", ")}` : ""}
          {r.countries?.length ? ` · ${r.countries.join(", ")}` : ""}
        </span>
      ),
    },
    {
      key: "status",
      header: "Status",
      className: "w-56",
      cell: (r) => {
        const s = STATUS[r.status] ?? STATUS.failed;
        return (
          <div className="space-y-1">
            <Badge className={cn("rounded-full", s.cls)}>{s.label}</Badge>
            {r.status === "sent" || r.status === "failed" ? (
              <p className="text-muted-foreground text-xs tabular-nums">
                {r.sent_count.toLocaleString("en")} of {r.targeted.toLocaleString("en")} delivered
                {r.failed_count ? ` · ${r.failed_count} failed` : ""}
                {r.removed_count ? ` · ${r.removed_count} old devices removed` : ""}
              </p>
            ) : null}
            {r.error ? <p className="text-destructive line-clamp-2 text-xs">{r.error}</p> : null}
          </div>
        );
      },
    },
    {
      key: "when",
      header: "When",
      className: "w-44 whitespace-nowrap",
      cell: (r) => (
        <span className="text-muted-foreground text-sm tabular-nums">{dt.format(new Date(r.finished_at ?? r.send_at))}</span>
      ),
    },
    ...(canWrite
      ? [
          {
            key: "actions",
            header: "",
            className: "w-28",
            cell: (r: Row) =>
              r.status === "scheduled" ? (
                <div className="flex justify-end">
                  <CancelPushButton id={r.id} />
                </div>
              ) : null,
          },
        ]
      : []),
  ];

  return (
    <div className="flex flex-col gap-5">
      {notSetUp ? (
        <div className="panel border-amber-500/30 p-5 text-sm">
          <p className="font-medium">Firebase is not connected yet</p>
          <p className="text-muted-foreground mt-1">
            Messages are saved but not delivered until the Firebase service account is added as the Supabase Edge Function
            secret FCM_SERVICE_ACCOUNT, and the apps are built with the Firebase config file.
          </p>
        </div>
      ) : null}
      {canWrite ? <PushComposer /> : null}
      <DataTable
        columns={columns}
        rows={rows}
        rowKey={(r) => r.id}
        path="/notifications"
        searchParams={sp}
        page={1}
        pageSize={PAGE_SIZE}
        hasNext={false}
        emptyTitle="No notifications yet"
        emptyDescription="Sent and scheduled messages show here with how many devices got them."
      />
      <div className="flex justify-end gap-2">
        {filters.before ? (
          <Link href={withParams("/notifications", sp, { before: null })} className={cn(buttonVariants({ variant: "ghost" }), "rounded-full")}>
            Back to most recent
          </Link>
        ) : null}
        {hasMore && last ? (
          <Link
            href={withParams("/notifications", sp, { before: last.created_at })}
            className={cn(buttonVariants({ variant: "outline" }), "rounded-full")}
          >
            Older <ChevronRight />
          </Link>
        ) : null}
      </div>
    </div>
  );
}
