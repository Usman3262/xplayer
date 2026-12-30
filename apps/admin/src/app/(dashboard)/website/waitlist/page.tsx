import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";

import { WaitlistTable, type WaitlistRow } from "./waitlist-table";

export const metadata = { title: "Website waitlist" };

export default function WebsiteWaitlistPage() {
  return (
    <>
      <PageHeader title="Waitlist" description="E-mails left on the coming-soon page." />
      <Suspense fallback={<CardsSkeleton count={1} />}>
        <Content />
      </Suspense>
    </>
  );
}

async function Content() {
  const admin = await requirePermission("website.read", "/website/waitlist");
  const { data, error, count } = await (await createClient())
    .from("site_waitlist")
    .select("id,email,source,created_at", { count: "exact" })
    .order("created_at", { ascending: false })
    .limit(1000);
  if (error) return <ErrorState description="The waitlist could not be loaded." />;
  return <WaitlistTable rows={(data ?? []) as WaitlistRow[]} total={count ?? 0} canWrite={admin.can("website.write")} />;
}
