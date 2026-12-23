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

import { TicketDialog, type TicketRow } from "./ticket-controls";

export const metadata = { title: "Support" };

const PAGE_SIZE = 25;
const STATUS: Record<string, { label: string; cls: string }> = {
  open: { label: "Open", cls: "bg-amber-500/15 text-amber-400" },
  replied: { label: "Replied", cls: "bg-sky-500/15 text-sky-400" },
  closed: { label: "Closed", cls: "bg-ov/[0.06] text-muted-foreground" },
};
const dt = new Intl.DateTimeFormat("en", { dateStyle: "medium", timeStyle: "short" });

export default function SupportPage({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  return (
    <>
      <PageHeader
        title="Support"
        description="Help requests and title reports from the apps. Replies stay on the ticket. No panel logins or stream links are stored."
      />
      <Suspense fallback={<CardsSkeleton count={3} />}>
        <SupportContent searchParams={searchParams} />
      </Suspense>
    </>
  );
}

async function SupportContent({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  const admin = await requirePermission("support.read", "/support");
  const canWrite = admin.can("support.write");
  const sp = await searchParams;
  const { q, filters } = parseTableParams(sp, { filterKeys: ["status", "before"] });
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("admin_list_support_tickets", {
    p_status: filters.status || undefined,
    p_search: q || undefined,
    p_limit: PAGE_SIZE + 1,
    p_before: filters.before || undefined,
  });
  if (error) return <ErrorState description="Support tickets could not be loaded. Refresh to try again." />;
  const all = (Array.isArray(data) ? data : []) as TicketRow[];
  const rows = all.slice(0, PAGE_SIZE);
  const last = rows.at(-1);
  const hasMore = all.length > PAGE_SIZE;

  const columns: Column<TicketRow>[] = [
    {
      key: "ticket",
      header: "Request",
      cell: (r) => (
        <div className="min-w-0 space-y-0.5">
          <p className="truncate text-sm font-medium">{r.item_title || r.contact}</p>
          <p className="text-muted-foreground truncate text-xs">{r.message}</p>
        </div>
      ),
    },
    {
      key: "kind",
      header: "Kind",
      className: "w-32",
      cell: (r) => <span className="text-muted-foreground text-sm">{r.kind === "title_report" ? "Title" : "Help"}</span>,
    },
    {
      key: "status",
      header: "Status",
      className: "w-28",
      cell: (r) => {
        const s = STATUS[r.status] ?? STATUS.open;
        return <Badge className={cn("rounded-full", s.cls)}>{s.label}</Badge>;
      },
    },
    {
      key: "when",
      header: "When",
      className: "w-44 whitespace-nowrap",
      cell: (r) => <span className="text-muted-foreground text-sm">{dt.format(new Date(r.created_at))}</span>,
    },
    {
      key: "open",
      header: "",
      className: "w-24",
      cell: (r) => (
        <div className="flex justify-end">
          <TicketDialog ticket={r} canWrite={canWrite} />
        </div>
      ),
    },
  ];

  return (
    <div className="flex flex-col gap-5">
      <TableToolbar
        searchPlaceholder="Search contact, message or title"
        filters={[{ key: "status", label: "Status", options: [{ value: "open", label: "Open" }, { value: "replied", label: "Replied" }, { value: "closed", label: "Closed" }] }]}
      />
      <DataTable
        columns={columns}
        rows={rows}
        rowKey={(r) => r.id}
        path="/support"
        searchParams={sp}
        page={1}
        pageSize={PAGE_SIZE}
        hasNext={false}
        emptyTitle={q || filters.status ? "No matching tickets" : "No tickets yet"}
        emptyDescription="A ticket appears when someone sends Help & Support or reports a title."
      />
      <div className="flex justify-end gap-2">
        {filters.before ? (
          <Link href={withParams("/support", sp, { before: null })} className={cn(buttonVariants({ variant: "ghost" }), "rounded-full")}>
            Back to most recent
          </Link>
        ) : null}
        {hasMore && last ? (
          <Link href={withParams("/support", sp, { before: last.created_at })} className={cn(buttonVariants({ variant: "ghost" }), "rounded-full")}>
            Older <ChevronRight />
          </Link>
        ) : null}
      </div>
    </div>
  );
}
