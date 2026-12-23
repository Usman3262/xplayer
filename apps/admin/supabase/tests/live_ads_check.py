"""Live checks for 9.3 ads & promotions. Run from apps/admin:
  PYTHONIOENCODING=utf-8 python supabase/tests/live_ads_check.py

Needs apps/admin/.env.local (publishable + secret keys), same as the other live checks.
"""
import sys
sys.path.insert(0, "supabase/tests")
from _live import req, temp_admin, check, cleanup

try:
    m_id, M = temp_admin("marketing_manager")
    s_id, S = temp_admin("support_agent")

    s, d = req("GET", "/rest/v1/ads?select=id")
    check("anon cannot list ads", s in (401, 403) or d == [], (s, d))

    s, d = req("POST", "/rest/v1/rpc/get_ads", {"p_platform": "android"})
    check("anon can call get_ads", s == 200 and isinstance(d, list), (s, d))

    s, d = req("POST", "/rest/v1/rpc/get_ads", {"p_platform": "nope"})
    check("bad platform returns empty", s == 200 and d == [], (s, d))

    s, d = req("GET", "/rest/v1/ad_placements?select=key", tok=M)
    check("marketing manager lists placements", s == 200 and {r["key"] for r in d} >= {"home_banner", "home_rail"}, (s, d))

    s, d = req("GET", "/rest/v1/ads?select=id", tok=S)
    check("support agent cannot list ads", s == 200 and d == [], (s, d))

    s, d = req("POST", "/rest/v1/rpc/admin_list_plan_keys", {}, tok=M)
    check("marketing manager lists plan keys", s == 200 and any(p["key"] == "free" for p in d), (s, d))

    s, d = req("POST", "/rest/v1/rpc/admin_list_plan_keys", {}, tok=S)
    check("support agent cannot list plan keys", s in (401, 403), (s, d))
finally:
    cleanup()
