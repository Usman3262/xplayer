import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";

import { DownloaderCard } from "./downloader-card";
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
  const supabase = await createClient();
  const [downloads, settings] = await Promise.all([
    supabase
      .from("app_downloads")
      .select("id,platform,label,version,version_code,file_url,store_url,size_bytes,sha256,min_os,release_notes,is_published,is_primary")
      .order("sort_order"),
    supabase.from("site_settings").select("downloader").eq("id", 1).maybeSingle(),
  ]);
  if (downloads.error || settings.error) return <ErrorState description="Downloads could not be loaded." />;
  const d = (settings.data?.downloader ?? {}) as { enabled?: boolean; code?: string; url?: string };
  const canWrite = admin.can("website.write");
  return (
    <div className="flex flex-col gap-6">
      <DownloaderCard initial={{ enabled: d.enabled === true, code: d.code ?? "", url: d.url ?? "" }} canWrite={canWrite} />
      <DownloadsManager rows={(downloads.data ?? []) as DownloadRow[]} canWrite={canWrite} />
    </div>
  );
}
