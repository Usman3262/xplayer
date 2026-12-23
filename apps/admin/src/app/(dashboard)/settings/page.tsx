import Link from "next/link";
import { Suspense } from "react";

import { SettingsCard, type SettingRow } from "@/components/customization/settings-card";
import { TableToolbar } from "@/components/data-table/toolbar";
import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, EmptyState, ErrorState } from "@/components/states";
import { buttonVariants } from "@/components/ui/button";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { parseTableParams, type SearchParamsRecord } from "@/lib/table-params";
import { cn } from "@/lib/utils";

import { savePlatformSettings } from "./actions";

export const metadata = { title: "Settings" };

const SHORTCUTS = [
  { href: "/customization/versions", label: "Versions & maintenance" },
  { href: "/customization/access", label: "Login & panels" },
  { href: "/customization/theme", label: "Branding & theme" },
];

export default function SettingsPage({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  return (
    <>
      <PageHeader
        title="Settings"
        description="Every app setting in one list. Save, then publish for the apps. Versions, login and theme stay as shortcuts."
      />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <SettingsContent searchParams={searchParams} />
      </Suspense>
    </>
  );
}

async function SettingsContent({ searchParams }: { searchParams: Promise<SearchParamsRecord> }) {
  const admin = await requirePermission("settings.read", "/settings");
  const canWrite = admin.can("settings.write") || admin.can("customization.write");
  const canWriteSecurity = admin.can("settings.write");
  const sp = await searchParams;
  const { q, filters } = parseTableParams(sp, { filterKeys: ["category"] });
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("app_settings")
    .select("key,category,value_type,value,validation,description")
    .order("category")
    .order("key");
  if (error) return <ErrorState description="Settings could not be loaded. Refresh to try again." />;

  const all = (data ?? []) as (SettingRow & { category: string })[];
  const categories = [...new Set(all.map((r) => r.category))];
  const needle = q.trim().toLowerCase();
  const rows = all.filter((r) => {
    if (filters.category && r.category !== filters.category) return false;
    if (!needle) return true;
    return r.key.toLowerCase().includes(needle) || r.description.toLowerCase().includes(needle) || r.category.toLowerCase().includes(needle);
  });
  const grouped = categories
    .map((category) => ({ category, rows: rows.filter((r) => r.category === category) }))
    .filter((g) => g.rows.length > 0);

  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-wrap gap-2">
        {SHORTCUTS.map((s) => (
          <Link key={s.href} href={s.href} className={cn(buttonVariants({ variant: "ghost" }), "rounded-full")}>
            {s.label}
          </Link>
        ))}
      </div>
      <TableToolbar
        searchPlaceholder="Search key, category or description"
        filters={[{ key: "category", label: "Category", options: categories.map((c) => ({ value: c, label: c })) }]}
      />
      {grouped.length === 0 ? (
        <EmptyState title="No matching settings" description="Try another search or category." />
      ) : (
        grouped.map((g) => (
          <SettingsCard
            key={g.category}
            title={g.category}
            description={`${g.rows.length} setting${g.rows.length === 1 ? "" : "s"}`}
            rows={g.rows}
            canWrite={g.category === "security" ? canWriteSecurity : canWrite}
            save={savePlatformSettings}
          />
        ))
      )}
    </div>
  );
}
