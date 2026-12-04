/**
 * Live admin pages: which tables push changes (must match the
 * `supabase_realtime` publication, migration 20261204000003) and the refresh timings.
 */
export const LIVE = {
  tables: [
    "audit_logs",
    "config_versions",
    "app_settings",
    "feature_flags",
    "feature_overrides",
    "app_versions",
    "maintenance_windows",
    "onboarding_panel_types",
    "app_themes",
    "home_sections",
    "home_section_items",
    "banners",
    "top10_lists",
    "top10_items",
    "sports_matches",
    "sports_competitions",
    "admin_user_roles",
    "push_campaigns",
  ],
  /** Changes arriving together cause one refresh. */
  debounceMs: 700,
  /** Background refresh while the tab is visible (users, devices: not on Realtime). */
  pollMs: 20_000,
  /** How long the "Updated" state shows on the Live badge. */
  flashMs: 1_600,
} as const;
