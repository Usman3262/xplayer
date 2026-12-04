"""Live checks for 8.6 My devices (device_rename_mine, device_revoke_mine, device_revoke_others_mine).
Temporary users only. Run from apps/admin:
  PYTHONIOENCODING=utf-8 python supabase/tests/live_my_devices_check.py"""
import sys
sys.path.insert(0, "supabase/tests")
from _live import req, check, cleanup, temp_admin


def rpc(fn, body, tok=None):
    return req("POST", f"/rest/v1/rpc/{fn}", body, tok=tok)


def checkin(tok, did, signed_in=False):
    return rpc("device_checkin", {"p_device": {"id": did, "platform": "android", "model": "Test"}, "p_signed_in": signed_in}, tok)


def mine(tok):
    s, d = req("GET", "/rest/v1/user_devices?select=device_id,name,revoked_at&order=device_id", tok=tok)
    return {r["device_id"]: r for r in d} if s == 200 else {}


try:
    a_id, A = temp_admin(None, mfa=False)
    b_id, B = temp_admin(None, mfa=False)
    for did in ("zzphone0001", "zztablet001", "zztv00000001"):
        checkin(A, did, True)
    checkin(B, "zzbphone001", True)

    s, d = rpc("device_rename_mine", {"p_device": "zzphone0001", "p_name": "  Kitchen phone "})
    check("anon cannot rename", s in (401, 403, 404), (s, d))
    s, d = rpc("device_rename_mine", {"p_device": "zzphone0001", "p_name": "  Kitchen phone "}, A)
    check("rename own device (trimmed)", s in (200, 204) and mine(A)["zzphone0001"]["name"] == "Kitchen phone", (s, d))
    s, d = rpc("device_rename_mine", {"p_device": "zzphone0001", "p_name": "x" * 41}, A)
    check("name over 40 refused", s >= 400, (s, d))
    s, d = rpc("device_rename_mine", {"p_device": "zzbphone001", "p_name": "mine now"}, A)
    check("cannot rename another user's device", s >= 400 and mine(B)["zzbphone001"]["name"] != "mine now", (s, d))
    s, d = req("PATCH", "/rest/v1/user_devices?device_id=eq.zzphone0001", {"name": "direct"}, tok=A)
    check("no direct table writes", mine(A)["zzphone0001"]["name"] == "Kitchen phone", (s, d))

    s, d = rpc("device_revoke_mine", {"p_device": "zztv00000001"}, A)
    check("revoke one own device", mine(A)["zztv00000001"]["revoked_at"] is not None, (s, d))
    s, d = checkin(A, "zztv00000001")
    check("revoked device told on check-in", s == 200 and d.get("revoked") is True, (s, d))

    s, d = rpc("device_revoke_others_mine", {"p_keep": "zzphone0001"}, A)
    m = mine(A)
    check("sign out others: 1 revoked (tablet)", s == 200 and d == 1, (s, d))
    check("kept this device", m["zzphone0001"]["revoked_at"] is None and m["zztablet001"]["revoked_at"] is not None, m)
    check("other user untouched", mine(B)["zzbphone001"]["revoked_at"] is None, mine(B))
    s, d = rpc("device_revoke_others_mine", {"p_keep": "zzphone0001"})
    check("anon cannot revoke", s in (401, 403, 404), (s, d))
finally:
    cleanup()
    sys.exit(0)
