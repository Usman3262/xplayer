"""Live checks for 8.5 data export (account_export) and self-deletion (account-delete).
Temporary users only; anything left is deleted afterwards. Run from apps/admin:
  PYTHONIOENCODING=utf-8 python supabase/tests/live_account_delete_check.py"""
import secrets, sys
sys.path.insert(0, "supabase/tests")
from _live import req, check, cleanup, SEC, _created

FN = "/functions/v1/account-delete"


def user():
    email = f"zz-live-{secrets.token_hex(4)}@xplayer.test"
    pw = secrets.token_urlsafe(16)
    s, u = req("POST", "/auth/v1/admin/users", {"email": email, "password": pw, "email_confirm": True}, key=SEC)
    _created.append(u["id"])
    tok = req("POST", "/auth/v1/token?grant_type=password", {"email": email, "password": pw})[1]["access_token"]
    return u["id"], tok, pw, email


def rpc(fn, body, tok=None):
    return req("POST", f"/rest/v1/rpc/{fn}", body, tok=tok)


try:
    a_id, A, a_pw, a_email = user()
    b_id, B, _, _ = user()

    # Some data for A
    rpc("profiles_list", {}, A)
    s, kid = rpc("profile_create", {"p_name": "Kids", "p_kids": True}, A)
    rpc("library_push", {"p_panel": "xtream:panel.example", "p_items": [{"id": "1", "title": "Dune", "my_list": True}]}, A)
    rpc("library_push", {"p_panel": "xtream:panel.example", "p_items": [{"id": "2", "title": "Bluey"}], "p_profile": kid["id"]}, A)
    rpc("parental_pin_set", {"p_pin": "1234", "p_password": a_pw}, A)
    s, d = rpc("device_checkin", {"p_device": {"id": "zzlivedevice01", "platform": "android", "model": "Test"}, "p_signed_in": True}, A)
    check("device check-in for A", s in (200, 204), (s, d))

    s, d = rpc("account_export", {})
    check("anon cannot export", s in (401, 403, 404), (s, d))
    s, d = rpc("account_export", {}, A)
    ok = s == 200 and d["account"]["email"] == a_email and len(d["profiles"]) == 2 and len(d["library"]) == 2 and len(d["devices"]) == 1
    check("export has account, 2 profiles, 2 library rows, 1 device", ok, (s, d))
    text = str(d)
    check("export: Kids PIN only as on/off, never the hash", d.get("kids_pin_set") is True and "$2" not in text and "pin_hash" not in text, d.get("kids_pin_set"))
    check("export: no admin ids from device rows", "revoked_by" not in text, text[:200])
    s, d2 = rpc("account_export", {}, B)
    check("B's export has none of A's data", s == 200 and d2["profiles"] == [] and d2["library"] == [], (s, d2))

    s, d = req("POST", FN, {"password": a_pw})
    check("delete without a session refused", s == 401, (s, d))
    s, d = req("POST", FN, {"password": "wrong-password"}, tok=A)
    check("delete with a wrong password refused", s == 403 and d.get("error") == "wrong_password", (s, d))
    s, d = req("GET", f"/auth/v1/admin/users/{a_id}", key=SEC)
    check("A still exists after the refusals", s == 200, (s, d))

    c_id, C, c_pw, _ = user()
    rid = req("GET", "/rest/v1/admin_roles?select=id&key=eq.support_agent", key=SEC)[1][0]["id"]
    req("POST", "/rest/v1/admin_user_roles", {"user_id": c_id, "role_id": rid}, key=SEC)
    s, d = req("POST", FN, {"password": c_pw}, tok=C)
    check("admin account cannot self-delete from the app", s == 409 and d.get("error") == "admin_account", (s, d))
    s, d = req("GET", f"/auth/v1/admin/users/{c_id}", key=SEC)
    check("admin still exists", s == 200, (s, d))

    s, d = req("POST", FN, {"password": a_pw}, tok=A)
    check("delete with the password", s == 200 and d.get("ok") is True, (s, d))
    s, d = req("GET", f"/auth/v1/admin/users/{a_id}", key=SEC)
    check("auth user gone", s == 404, (s, d))
    for table, col in [("user_library", "user_id"), ("account_profiles", "user_id"), ("account_parental_pins", "user_id"),
                       ("user_devices", "user_id"), ("profiles", "id"), ("app_logs", "user_id")]:
        s, d = req("GET", f"/rest/v1/{table}?select={col}&{col}=eq.{a_id}", key=SEC)
        check(f"{table}: nothing left", s == 200 and d == [], (s, d))
    s, d = req("GET", f"/rest/v1/audit_logs?select=action,actor_id,meta&action=eq.account_self_delete&entity_id=eq.{a_id}", key=SEC)
    check("audit row written (no personal data)", s == 200 and len(d) == 1 and d[0]["actor_id"] is None, (s, d))
    s, d = rpc("account_export", {}, B)
    check("B untouched", s == 200 and d["account"]["id"] == b_id, (s, d))
    _created.remove(a_id)
finally:
    cleanup()
    sys.exit(0)
