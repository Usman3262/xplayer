"""Live checks for 8.8 push (tokens, campaigns, push-send function, cron).
Temporary users + rows only; everything is removed afterwards. Without the Firebase
secret the sender must mark campaigns failed with a clear message. Run from apps/admin:
  PYTHONIOENCODING=utf-8 python supabase/tests/live_push_check.py"""
import secrets, sys, time
sys.path.insert(0, "supabase/tests")
from _live import req, check, cleanup, temp_admin, SEC

FN = "/functions/v1/push-send"
TOK = lambda: "zztok-" + secrets.token_urlsafe(40)
devs, camps = [], []


def rpc(fn, body, tok=None):
    return req("POST", f"/rest/v1/rpc/{fn}", body, tok=tok)


def token_row(did):
    s, d = req("GET", f"/rest/v1/push_tokens?select=device_id,user_id,platform,country,token&device_id=eq.{did}", key=SEC)
    return d[0] if s == 200 and d else None


def campaign(cid):
    s, d = req("GET", f"/rest/v1/push_campaigns?select=*&id=eq.{cid}", key=SEC)
    return d[0] if s == 200 and d else None


try:
    u_id, U = temp_admin(None, mfa=False)
    adm_id, ADM = temp_admin("super_admin", mfa=False)
    u_email = req("GET", f"/auth/v1/admin/users/{u_id}", key=SEC)[1]["email"]

    g1, g2, ud = "zzpushguest01", "zzpushguest02", "zzpushuser001"
    devs += [g1, g2, ud]
    t1, t2, tu = TOK(), TOK(), TOK()
    s, d = rpc("push_register", {"p_device": g1, "p_token": t1, "p_platform": "android", "p_locale": "EN", "p_country": "gb"})
    check("guest registers with the anon key", s in (200, 204) and token_row(g1)["user_id"] is None, (s, d))
    check("country upper-cased", token_row(g1)["country"] == "GB", token_row(g1))
    s, d = rpc("push_register", {"p_device": "BAD ID!", "p_token": t2, "p_platform": "android"})
    check("bad device id refused", s >= 400, (s, d))
    s, d = rpc("push_register", {"p_device": g2, "p_token": "short", "p_platform": "android"})
    check("bad token refused", s >= 400, (s, d))
    rpc("push_register", {"p_device": g2, "p_token": t2, "p_platform": "ios", "p_country": "PK"})
    s, d = rpc("push_register", {"p_device": ud, "p_token": tu, "p_platform": "android", "p_country": "GB"}, U)
    check("signed-in register links the account", token_row(ud)["user_id"] == u_id, token_row(ud))
    s, d = req("GET", "/rest/v1/push_tokens?select=token")
    check("anon cannot read tokens", s >= 400 or d == [], (s, d))
    s, d = req("GET", "/rest/v1/push_tokens?select=token", tok=U)
    check("users cannot read tokens", s >= 400 or d == [], (s, d))

    # token moved to another install
    mv = "zzpushmoved01"; devs.append(mv)
    rpc("push_register", {"p_device": mv, "p_token": t2, "p_platform": "ios"})
    check("token moved → old install row removed", token_row(g2) is None and token_row(mv) is not None, token_row(g2))
    rpc("push_register", {"p_device": g2, "p_token": TOK(), "p_platform": "ios", "p_country": "PK"})

    # admin RPCs
    s, d = rpc("admin_push_create", {"p_title": "Hi", "p_body": "x"}, U)
    check("plain user cannot create campaigns", s >= 400, (s, d))
    s, d = req("GET", "/rest/v1/push_campaigns?select=id", tok=U)
    check("plain user cannot list campaigns", s >= 400 or d == [], (s, d))
    s, n_all = rpc("admin_push_estimate", {}, ADM)
    s, n_and = rpc("admin_push_estimate", {"p_platforms": ["android"], "p_countries": ["GB"]}, ADM)
    check("estimate: android + GB ≥ 2 of ours", s == 200 and n_and >= 2 and n_all >= n_and, (n_all, n_and))
    s, n_user = rpc("admin_push_estimate", {"p_user_email": u_email}, ADM)
    check("estimate: one user = 1 device", n_user == 1, n_user)
    s, n_sig = rpc("admin_push_estimate", {"p_audience": "signed_in", "p_countries": ["GB"]}, ADM)
    s, n_gst = rpc("admin_push_estimate", {"p_audience": "guests", "p_countries": ["GB"]}, ADM)
    check("estimate: signed-in vs guests split", n_sig >= 1 and n_gst >= 1, (n_sig, n_gst))
    s, d = rpc("admin_push_create", {"p_title": "Hi", "p_body": "Body", "p_user_email": "nobody-zz@xplayer.test"}, ADM)
    check("unknown user email refused", s >= 400, (s, d))
    s, d = rpc("admin_push_create", {"p_title": "Bad link", "p_body": "Body", "p_link": "javascript:alert(1)"}, ADM)
    check("bad link refused", s >= 400, (s, d))

    later = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() + 3600))
    s, c_later = rpc("admin_push_create", {"p_title": "Later", "p_body": "Body", "p_send_at": later, "p_user_email": u_email}, ADM)
    camps.append(c_later)
    s, d = rpc("admin_push_cancel", {"p_id": c_later}, ADM)
    check("cancel a scheduled campaign", campaign(c_later)["status"] == "cancelled", campaign(c_later))
    s, d = req("GET", f"/rest/v1/audit_logs?select=action&entity_id=eq.{c_later}", key=SEC)
    check("audit rows for create + cancel", s == 200 and {r["action"] for r in d} >= {"push.create", "push.cancel"}, d)

    # sender helpers are service-only
    for fn, body in [("push_claim", {}), ("push_targets", {"p_campaign": c_later}), ("push_finish", {"p_campaign": c_later, "p_targeted": 0, "p_sent": 0, "p_failed": 0, "p_dead_tokens": []})]:
        s, d = rpc(fn, body, ADM)
        check(f"{fn} not callable by users", s >= 400, (s, d))

    # function auth
    s, d = req("POST", FN, {"campaign_id": c_later}, headers={"x-cron-secret": "wrong"})
    check("push-send: wrong cron secret / no session refused", s in (401, 403), (s, d))
    s, d = req("POST", FN, {"campaign_id": c_later}, tok=U)
    check("push-send: plain user refused", s == 403, (s, d))

    # send now (admin) → without Firebase the campaign fails with a clear message
    s, c_now = rpc("admin_push_create", {"p_title": "Now", "p_body": "Body", "p_link": "/movies", "p_user_email": u_email,
                                        "p_send_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() + 600))}, ADM)
    camps.append(c_now)
    s, d = req("POST", FN, {"campaign_id": c_now}, tok=ADM)
    c = campaign(c_now)
    check("send now runs; status + message recorded", s == 200 and c["status"] in ("failed", "sent"), (s, d, c and c["status"]))
    if not d.get("configured"):
        check("no Firebase yet → failed, says so", c["status"] == "failed" and "FCM_SERVICE_ACCOUNT" in (c["error"] or ""), c)
    s, d = req("POST", FN, {"campaign_id": c_now}, tok=ADM)
    check("already sent → 409", s == 409, (s, d))

    # cron path: due campaign is picked up within ~1-2 minutes
    s, c_cron = rpc("admin_push_create", {"p_title": "Cron", "p_body": "Body", "p_user_email": u_email}, ADM)
    camps.append(c_cron)
    end = time.time() + 150
    while time.time() < end and campaign(c_cron)["status"] == "scheduled":
        time.sleep(5)
    check("cron + Vault + pg_net wake the sender", campaign(c_cron)["status"] in ("failed", "sent"), campaign(c_cron)["status"])

    # unregister
    s, d = rpc("push_unregister", {"p_device": ud})
    check("anon cannot drop a signed-in device's token", token_row(ud) is not None, (s, d))
    rpc("push_unregister", {"p_device": ud}, U)
    check("owner drops own token", token_row(ud) is None, token_row(ud))
finally:
    for did in devs:
        req("DELETE", f"/rest/v1/push_tokens?device_id=eq.{did}", key=SEC)
    for cid in camps:
        if isinstance(cid, str):
            req("DELETE", f"/rest/v1/push_campaigns?id=eq.{cid}", key=SEC)
    cleanup()
    sys.exit(0)
