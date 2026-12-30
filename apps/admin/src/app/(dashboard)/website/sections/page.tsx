import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";

import { SectionsManager, type SectionRow } from "./sections-manager";

export const metadata = { title: "Website sections" };

export default function WebsiteSectionsPage() {
  return (
    <>
      <PageHeader title="Home page blocks" description="The blocks of the home page, top to bottom. Reorder, hide or edit any of them." />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <Content />
      </Suspense>
    </>
  );
}

async function Content() {
  const admin = await requirePermission("website.read", "/website/sections");
  const { data, error } = await (await createClient())
    .from("site_sections")
    .select("id,page,kind,is_enabled,eyebrow,title,subtitle,body,image_url,cta_label,cta_href,cta2_label,cta2_href,items")
    .eq("page", "home")
    .order("sort_order");
  if (error) return <ErrorState description="Blocks could not be loaded." />;
  return <SectionsManager rows={(data ?? []) as SectionRow[]} canWrite={admin.can("website.write")} />;
}
