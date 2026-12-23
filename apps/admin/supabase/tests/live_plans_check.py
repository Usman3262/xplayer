"""Live checks for 9.1 plans & entitlements. Run from apps/admin:
  PYTHONIOENCODING=utf-8 python supabase/tests/live_plans_check.py

Needs apps/admin/.env.local (publishable + secret keys), same as the other live checks.
"""
import sys
sys.path.insert(0, "supabase/tests")
from _live import req, temp_admin, check, cleanup, SEC

try:
    a_id, A = temp_admin(None, mfa=False)
    b_id, B = temp_admin(None, mfa=False)
    m_id, M = temp_admin("subscription_manager")
    s_id, S = temp_admin("support_agent")

    s, d = req("POST", "/rest/v1/rpc/get_my_entitlements", {})
    check("anon cannot read entitlements", s in (401, 403, 404), (s, d))

    s, d = req("POST", "/rest/v1/rpc/get_my_entitlements", {}, tok=A)
    check("new account is on the default Free plan", s == 200 and d.get("plan_key") == "free" and d.get("granted") is False, (s, d))

    s, d = req("GET", "/rest/v1/user_entitlements?select=*", tok=A)
    check("A has no grant row yet", s == 200 and d == [], (s, d))

    s, d = req("POST", "/rest/v1/user_entitlements", {"user_id": a_id, "plan_id": d}, tok=A)
    check("client cannot insert a grant", s in (400, 401, 403, 404, 409), (s, d))

    s, plans = req("POST", "/rest/v1/rpc/admin_list_plans", {}, tok=M)
    check("subscription manager lists plans", s == 200 and any(p["key"] == "vip" for p in plans), (s, plans))
    vip = next(p["id"] for p in plans if p["key"] == "vip")
    basic = next(p["id"] for p in plans if p["key"] == "basic")

    s, d = req("POST", "/rest/v1/rpc/admin_list_plans", {}, tok=S)
    check("support agent cannot list plans", s in (401, 403), (s, d))

    email_a = req("GET", f"/auth/v1/admin/users/{a_id}", key=SEC)[1]["email"]
    s, d = req("POST", "/rest/v1/rpc/admin_grant_entitlement",
               {"p_email": email_a, "p_plan": vip, "p_days": 10, "p_note": "live"}, tok=M)
    check("manager grants VIP", s in (200, 204), (s, d))

    s, d = req("POST", "/rest/v1/rpc/get_my_entitlements", {}, tok=A)
    check("A now has VIP", s == 200 and d.get("plan_key") == "vip" and d.get("granted") is True, (s, d))

    s, d = req("POST", "/rest/v1/rpc/get_my_entitlements", {}, tok=B)
    check("B is still on Free", s == 200 and d.get("plan_key") == "free", (s, d))

    s, d = req("GET", "/rest/v1/user_entitlements?select=user_id", tok=B)
    check("B cannot see A's grant", s == 200 and d == [], (s, d))

    s, d = req("POST", "/rest/v1/rpc/admin_grant_entitlement",
               {"p_email": email_a, "p_plan": basic, "p_days": 5}, tok=S)
    check("support agent cannot grant", s in (401, 403), (s, d))

    # Basic allows 2 devices. Two check-ins succeed, the third is refused.
    for i, did in enumerate(("aaaaaaaaaaaaaaa1", "aaaaaaaaaaaaaaa2")):
        s, d = req("POST", "/rest/v1/rpc/device_checkin",
                   {"p_device": {"id": did, "platform": "android"}, "p_signed_in": True}, tok=A)
        check(f"device {i+1} within Basic limit", s == 200, (s, d))
    # Switch A to Basic (2 devices) — already has 2 from VIP; third must fail.
    req("POST", "/rest/v1/rpc/admin_grant_entitlement", {"p_email": email_a, "p_plan": basic, "p_days": 5}, tok=M)
    s, d = req("POST", "/rest/v1/rpc/device_checkin",
               {"p_device": {"id": "aaaaaaaaaaaaaaa3", "platform": "android"}, "p_signed_in": True}, tok=A)
    check("third device refused on Basic", s == 400 and "device_limit" in str(d), (s, d))

    s, d = req("POST", "/rest/v1/rpc/admin_extend_entitlement", {"p_user": a_id, "p_days": 7}, tok=M)
    check("manager extends", s in (200, 204), (s, d))
    s, d = req("POST", "/rest/v1/rpc/admin_revoke_entitlement", {"p_user": a_id, "p_note": "done"}, tok=M)
    check("manager revokes", s in (200, 204), (s, d))
    s, d = req("POST", "/rest/v1/rpc/get_my_entitlements", {}, tok=A)
    check("after revoke A is back on Free", s == 200 and d.get("plan_key") == "free", (s, d))

    s, d = req("GET", "/rest/v1/audit_logs?select=action&action=eq.entitlement.grant", key=SEC)
    check("grant written to the audit log", s == 200 and len(d) >= 1, (s, d))
finally:
    cleanup()
