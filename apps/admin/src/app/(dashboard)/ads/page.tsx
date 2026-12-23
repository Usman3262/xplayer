import { Suspense } from "react";

import { PageHeader } from "@/components/layout/page-header";
import { CardsSkeleton, ErrorState } from "@/components/states";
import { requirePermission } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";

import { AdsManager, type AdRow, type PlacementRow, type PlanOpt } from "./ads-manager";

export const metadata = { title: "Ads & promotions" };

export default function AdsPage() {
  return (
    <>
      <PageHeader
        title="Ads & promotions"
        description="Your own promo images in the home banner and rail. They go live as soon as you save — no publish step. No ad network."
      />
      <Suspense fallback={<CardsSkeleton count={4} />}>
        <AdsContent />
      </Suspense>
    </>
  );
}

async function AdsContent() {
  const admin = await requirePermission("ads.read", "/ads");
  const supabase = await createClient();
  const [placements, ads, plans] = await Promise.all([
    supabase.from("ad_placements").select("id,key,name,description,is_enabled").order("key"),
    supabase
      .from("ads")
      .select(
        "id,placement_id,name,image_url,image_url_tv,cta_label,action_type,action_value,item_kind,tmdb_id,panel_item_id,panel_key,priority,frequency_cap,plan_keys,platforms,countries,requires_login,starts_at,ends_at,is_enabled,sort_order",
      )
      .order("sort_order")
      .order("created_at"),
    supabase.rpc("admin_list_plan_keys"),
  ]);
  if (placements.error || ads.error) return <ErrorState description="Promos could not be loaded." />;
  return (
    <AdsManager
      placements={(placements.data ?? []) as PlacementRow[]}
      ads={(ads.data ?? []) as AdRow[]}
      plans={((plans.data ?? []) as PlanOpt[])}
      canWrite={admin.can("ads.write")}
    />
  );
}
