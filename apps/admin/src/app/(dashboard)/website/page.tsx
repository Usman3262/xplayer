import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { WEBSITE_URL } from "@/lib/website";

import { loadSiteSettings } from "./load";
import { SettingsEditor } from "./settings-editor";

export const metadata = { title: "Website" };

export default function WebsiteStatusPage() {
  return (
    <>
      <PageHeader title="Website status" description="Live, coming soon or maintenance — plus the coming-soon screen and the announcement bar." />
      <Suspense fallback={<CardsSkeleton count={3} />}>
        <Content />
      </Suspense>
    </>
  );
}

async function Content() {
  const admin = await requirePermission("website.read", "/website");
  const initial = await loadSiteSettings();
  if (!initial) return <ErrorState description="Website settings could not be loaded." />;
  return <SettingsEditor mode="status" initial={initial} canWrite={admin.can("website.write")} siteUrl={WEBSITE_URL} />;
}
