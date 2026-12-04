"""Live checks for 8.4 profiles, Kids PIN and the library per profile.
Two temporary plain users (with known passwords); deleted afterwards. Run from apps/admin:
  PYTHONIOENCODING=utf-8 python supabase/tests/live_profiles_check.py"""
import secrets, sys
sys.path.insert(0, "supabase/tests")
from _live import req, check, cleanup, SEC, _created


def user():
    email = f"zz-live-{secrets.token_hex(4)}@xplayer.test"
    pw = secrets.token_urlsafe(16)
    s, u = req("POST", "/auth/v1/admin/users", {"email": email, "password": pw, "email_confirm": True,
                                                "user_metadata": {"display_name": "Sam Tester"}}, key=SEC)
    _created.append(u["id"])
    tok = req("POST", "/auth/v1/token?grant_type=password", {"email": email, "password": pw})[1]["access_token"]
    return u["id"], tok, pw


def rpc(fn, body, tok=None):
    return req("POST", f"/rest/v1/rpc/{fn}", body, tok=tok)


try:
    a_id, A, a_pw = user()
    b_id, B, _ = user()

    s, d = rpc("profiles_list", {})
    check("anon cannot list profiles", s in (401, 403, 404), (s, d))

    s, d = rpc("profiles_list", {}, A)
    check("first list creates the main profile", s == 200 and len(d) == 1 and d[0]["main"] and d[0]["name"] == "Sam Tester", (s, d))
    main_id = d[0]["id"]
    s, d = rpc("profiles_list", {}, A)
    check("list again: still one main", s == 200 and len(d) == 1, (s, d))

    s, kid = rpc("profile_create", {"p_name": "Kids", "p_kids": True}, A)
    check("create kids profile", s == 200 and kid["kids"] and not kid["main"], (s, kid))
    s, d = req("POST", "/rest/v1/account_profiles", {"user_id": a_id, "name": "Direct"}, tok=A)
    check("direct insert refused (RPC only)", s in (401, 403), (s, d))
    s, d = req("GET", "/rest/v1/account_profiles?select=id", tok=B)
    check("B sees none of A's profiles", s == 200 and d == [], (s, d))
    s, d = rpc("profile_update", {"p_id": kid["id"], "p_name": "Hacked"}, B)
    check("B cannot rename A's profile", s >= 400 and "profile_not_found" in str(d), (s, d))
    s, d = rpc("profile_delete", {"p_id": main_id}, A)
    check("main profile cannot be deleted", s >= 400 and "main_profile" in str(d), (s, d))

    s, d = rpc("profile_update", {"p_id": kid["id"], "p_avatar": "app:avatar/fox", "p_name": "Little ones"}, A)
    check("rename + avatar", s == 200 and d["name"] == "Little ones" and d["avatar"] == "app:avatar/fox", (s, d))
    s, d = rpc("profile_update", {"p_id": kid["id"], "p_avatar": "https://evil.example/x.png"}, A)
    check("foreign avatar URL refused", s >= 400, (s, d))
    s, d = rpc("profile_update", {"p_id": kid["id"], "p_locked": True}, A)
    check("lock needs a Kids PIN first", s >= 400 and "pin_required" in str(d), (s, d))

    # Limit (default 5 incl. main): 3 more fit, the next one doesn't.
    extra = [rpc("profile_create", {"p_name": f"P{i}"}, A)[0] for i in range(3)]
    s, d = rpc("profile_create", {"p_name": "Too many"}, A)
    check("profile limit enforced (5)", extra == [200, 200, 200] and s >= 400 and "profile_limit" in str(d), (extra, s, d))

    # Library per profile
    P = "xtream:panel.example"
    item = {"id": "101", "kind": "movie", "title": "Dune", "my_list": True, "at": "2026-12-01T10:00:00Z"}
    s, d = rpc("library_push", {"p_panel": P, "p_items": [item], "p_profile": kid["id"]}, A)
    check("push to the kids profile", s == 200 and d == 1, (s, d))
    s, d = rpc("library_pull", {"p_panel": P}, A)
    check("main profile (old call, no p_profile) doesn't see it", s == 200 and d == [], (s, d))
    s, d = rpc("library_pull", {"p_panel": P, "p_profile": kid["id"]}, A)
    check("kids profile sees its title", s == 200 and len(d) == 1 and d[0]["title"] == "Dune", (s, d))
    s, d = rpc("library_push", {"p_panel": P, "p_items": [item]}, A)
    check("old-style push still works (main)", s == 200 and d == 1, (s, d))
    s, d = rpc("library_push", {"p_panel": P, "p_items": [item], "p_profile": kid["id"]}, B)
    check("B cannot push into A's profile", s >= 400 and "profile_not_found" in str(d), (s, d))
    s, d = rpc("library_push", {"p_panel": P, "p_items": [item], "p_profile": main_id}, A)
    check("main profile id is not a library key (use '')", s >= 400, (s, d))

    # Kids PIN
    s, d = rpc("parental_pin_status", {}, A)
    check("no PIN yet", s == 200 and d is False, (s, d))
    s, d = rpc("parental_pin_set", {"p_pin": "1234", "p_password": "wrong-password"}, A)
    check("set PIN with a wrong password refused", s == 200 and d == "wrong_password", (s, d))
    s, d = rpc("parental_pin_set", {"p_pin": "12a4", "p_password": a_pw}, A)
    check("PIN must be 4 digits", s == 200 and d == "pin_invalid", (s, d))
    s, d = rpc("parental_pin_set", {"p_pin": "1234", "p_password": a_pw}, A)
    check("set PIN with the password", s == 200 and d == "ok", (s, d))
    s, d = rpc("parental_pin_status", {}, A)
    check("PIN on", s == 200 and d is True, (s, d))
    s, d = req("GET", "/rest/v1/account_parental_pins?select=pin_hash", tok=A)
    check("PIN hash not readable", s == 200 and d == [], (s, d))
    s, d = rpc("parental_pin_verify", {"p_pin": "1234"}, A)
    check("right PIN", s == 200 and d == "ok", (s, d))
    s, d = rpc("profile_update", {"p_id": kid["id"], "p_locked": True}, A)
    check("lock a profile once a PIN exists", s == 200 and d["locked"], (s, d))
    results = [rpc("parental_pin_verify", {"p_pin": "0000"}, A)[1] for _ in range(5)]
    check("5 wrong PINs → locked", results[:4] == ["wrong"] * 4 and results[4] == "locked", results)
    s, d = rpc("parental_pin_verify", {"p_pin": "1234"}, A)
    check("while locked, even the right PIN waits", s == 200 and d == "locked", (s, d))
    s, d = rpc("parental_pin_verify", {"p_pin": "1234"}, B)
    check("B has no PIN (separate account)", s == 200 and d == "none", (s, d))

    # Delete a profile → its library goes too
    s, d = rpc("profile_delete", {"p_id": kid["id"]}, A)
    check("delete kids profile", s in (200, 204), (s, d))
    s, d = req("GET", f"/rest/v1/user_library?select=item_id&profile_key=eq.{kid['id']}", key=SEC)
    check("its library rows are gone", s == 200 and d == [], (s, d))
    s, d = rpc("profiles_list", {}, A)
    check("4 profiles left", s == 200 and len(d) == 4, (s, d))
finally:
    cleanup()
    sys.exit(0)
