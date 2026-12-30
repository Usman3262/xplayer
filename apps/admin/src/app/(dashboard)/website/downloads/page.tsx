import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";

import { DownloadsManager, type DownloadRow } from "./downloads-manager";

export const metadata = { title: "App downloads" };

export default function WebsiteDownloadsPage() {
  return (
    <>
      <PageHeader title="App downloads" description="Files and store links on the Download page (download.onnplayer.com)." />
      <Suspense fallback={<CardsSkeleton count={2} />}>
        <Content />
      </Suspense>
    </>
  );
}

async function Content() {
  const admin = await requirePermission("website.read", "/website/downloads");
  const { data, error } = await (await createClient())
    .from("app_downloads")
    .select("id,platform,label,version,version_code,file_url,store_url,size_bytes,sha256,min_os,release_notes,is_published,is_primary")
    .order("sort_order");
  if (error) return <ErrorState description="Downloads could not be loaded." />;
  return <DownloadsManager rows={(data ?? []) as DownloadRow[]} canWrite={admin.can("website.write")} />;
}
