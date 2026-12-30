import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { WEBSITE_URL } from "@/lib/website";

import { PagesManager, type PageRow } from "./pages-manager";

export const metadata = { title: "Website pages" };

export default function WebsitePagesPage() {
  return (
    <>
      <PageHeader title="Website pages" description="Privacy policy, terms, contact and any other text page." />
      <Suspense fallback={<CardsSkeleton count={3} />}>
        <Content />
      </Suspense>
    </>
  );
}

async function Content() {
  const admin = await requirePermission("website.read", "/website/pages");
  const { data, error } = await (await createClient())
    .from("site_pages")
    .select("slug,title,body,seo_title,seo_description,is_published,in_footer")
    .order("sort_order");
  if (error) return <ErrorState description="Pages could not be loaded." />;
  return <PagesManager rows={(data ?? []) as PageRow[]} canWrite={admin.can("website.write")} siteUrl={WEBSITE_URL} />;
}
