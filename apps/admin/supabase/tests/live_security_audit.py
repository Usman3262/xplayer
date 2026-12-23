# 10.5 live security audit. Run from apps/admin:
#   PYTHONIOENCODING=utf-8 python supabase/tests/live_security_audit.py
import json, secrets, sys
sys.path.insert(0, "supabase/tests")
import _live
from _live import req, temp_admin, check, cleanup

TABLES = [
    "account_parental_pins", "account_profiles", "ad_placements", "admin_permissions",
    "admin_role_permissions", "admin_roles", "admin_user_roles", "ads", "analytics_daily",
    "analytics_device_days", "analytics_events", "analytics_title_daily", "app_logs",
    "app_settings", "app_themes", "app_versions", "audit_logs", "banners", "config_versions",
    "countries", "coupon_redemptions", "coupon_settings", "coupons", "entitlement_events",
    "feature_flags", "feature_overrides", "genres", "global_channels", "global_episodes",
    "global_movies", "global_seasons", "global_series", "home_section_items", "home_sections",
    "languages", "maintenance_windows", "metadata_misses", "metadata_sync_state",
    "movie_genres", "notification_reads", "onboarding_panel_types", "plans", "profiles",
    "provider_health_daily", "push_campaigns", "push_tokens", "rpc_hits", "series_genres",
    "sports_competitions", "sports_events", "sports_lineups", "sports_match_channels",
    "sports_matches", "sports_standings", "sports_sync_state", "sports_teams",
    "support_replies", "support_tickets", "top10_items", "top10_lists", "user_devices",
    "user_entitlements", "user_library",
]
PUBLIC_READ = {
    "countries", "genres", "languages", "global_movies", "movie_genres", "global_series",
    "series_genres", "global_seasons", "global_episodes", "global_channels",
    "sports_competitions", "sports_teams", "sports_matches", "sports_lineups",
    "sports_events", "sports_standings", "sports_match_channels",
}
SENSITIVE = [t for t in TABLES if t not in PUBLIC_READ]

try:
    leaked = []
    for table in SENSITIVE:
        s, d = req("GET", f"/rest/v1/{table}?select=*&limit=1")
        if not (s in (401, 403) or d == []):
            leaked.append((table, s, d if not isinstance(d, list) else f"{len(d)} rows"))
    check("anon cannot read sensitive tables", not leaked, leaked[:8])

    s, d = req("POST", "/rest/v1/rpc/_live_config_changed", {})
    check("anon cannot call internal live trigger helper", s >= 400, (s, d))
    s, d = req("POST", "/rest/v1/rpc/config_item_visible", {
        "x": {}, "p_platform": "android", "p_country": "US", "p_signed_in": False, "p_now": "2026-12-23T00:00:00Z",
    })
    check("anon cannot call config_item_visible", s >= 400, (s, d))

    s, buckets = req("GET", "/storage/v1/bucket", key=_live.SEC)
    names = [b.get("id") for b in buckets] if isinstance(buckets, list) else []
    check("only the app-assets bucket exists", names == ["app-assets"], names)
    s, d = req("POST", "/storage/v1/object/app-assets/audit-should-fail.txt", raw=b"nope", content_type="text/plain")
    check("anon cannot upload to app-assets", s >= 400, (s, d))

    global_dev = "zzaud" + secrets.token_hex(5)
    dev = global_dev
    token = "t" * 40
    last = None
    for i in range(21):
        last = req("POST", "/rest/v1/rpc/push_register", {
            "p_device": dev, "p_token": token, "p_platform": "android",
        })
    check("21st push register in a minute is refused", last[0] >= 400, last)

    _, user = temp_admin(None)
    last = None
    for i in range(11):
        last = req("POST", "/rest/v1/rpc/redeem_coupon", {"p_code": "NOPECODE"}, tok=user)
    check("11th coupon attempt in a minute is refused", last[0] == 200 and isinstance(last[1], dict) and "Too many" in str(last[1].get("error")), last)
finally:
    if "dev" in dir():
        req("DELETE", f"/rest/v1/push_tokens?device_id=eq.{dev}", key=_live.SEC)
    cleanup()
