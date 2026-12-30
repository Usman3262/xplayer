import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { WEBSITE_URL } from "@/lib/website";

import { loadSiteSettings } from "../load";
import { SettingsEditor } from "../settings-editor";

export const metadata = { title: "Website brand & SEO" };

export default function WebsiteBrandPage() {
  return (
    <>
      <PageHeader title="Brand, menu & SEO" description="Name, logo, colours, menu, footer and search-engine text of the website." />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <Content />
      </Suspense>
    </>
  );
}

async function Content() {
  const admin = await requirePermission("website.read", "/website/brand");
  const initial = await loadSiteSettings();
  if (!initial) return <ErrorState description="Website settings could not be loaded." />;
  return <SettingsEditor mode="brand" initial={initial} canWrite={admin.can("website.write")} siteUrl={WEBSITE_URL} />;
}
