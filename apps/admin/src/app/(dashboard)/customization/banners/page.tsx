import { Suspense } from "react";

import { SettingsCard, type SettingRow } from "@/components/customization/settings-card";
import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";

import { BannerManager, type BannerRow } from "./banner-manager";

export const metadata = { title: "Banners" };

export default function BannersPage() {
  return (
    <>
      <PageHeader title="Banners" description="Hero banners on the home screen. Save, then publish." />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <BannersContent />
      </Suspense>
    </>
  );
}

const TRAILER_KEYS = ["home.hero_trailer", "home.hero_trailer_delay_s"];
const TRAILER_LABELS: Record<string, string> = {
  "home.hero_trailer": "Play the movie trailer in the banner",
  "home.hero_trailer_delay_s": "Show the image first for",
};
const TRAILER_UNITS: Record<string, string> = { "home.hero_trailer_delay_s": "s" };

async function BannersContent() {
  const admin = await requirePermission("customization.read", "/customization/banners");
  const canWrite = admin.can("customization.write");
  const supabase = await createClient();
  const [banners, settings] = await Promise.all([
    supabase
      .from("banners")
      .select("id,title,subtitle,image_url,image_url_tv,cta_label,action_type,action_value,item_kind,tmdb_id,panel_item_id,panel_key,platforms,countries,requires_login,starts_at,ends_at,is_enabled")
      .order("sort_order")
      .order("created_at"),
    supabase.from("app_settings").select("key,value_type,value,validation,description").in("key", TRAILER_KEYS),
  ]);
  if (banners.error || settings.error) return <ErrorState description="Banners could not be loaded." />;
  const rows = (settings.data ?? []) as SettingRow[];
  return (
    <div className="flex flex-col gap-6">
      <SettingsCard
        title="Banner trailers"
        description="Banners that point at a movie in the user's panel slide first. After a short pause the movie's trailer plays muted in the banner (no player buttons). Phone app; low-end devices keep the image."
        rows={TRAILER_KEYS.map((k) => rows.find((r) => r.key === k)).filter((r): r is SettingRow => !!r)}
        labels={TRAILER_LABELS}
        units={TRAILER_UNITS}
        canWrite={canWrite}
      />
      <BannerManager banners={(banners.data ?? []) as BannerRow[]} canWrite={canWrite} />
    </div>
  );
}
