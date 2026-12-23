# Live checks for 10.2 support tickets. Run from apps/admin:
#   PYTHONIOENCODING=utf-8 python supabase/tests/live_support_check.py
import secrets, sys
sys.path.insert(0, "supabase/tests")
import _live
from _live import req, temp_admin, check, cleanup

dev = "zzlive" + secrets.token_hex(6)
contact = "live" + secrets.token_hex(3)
ticket_ids = []
try:
    s, d = req("POST", "/rest/v1/rpc/submit_support_ticket", {
        "p_contact": contact,
        "p_message": "Playback stops after a minute",
        "p_kind": "help",
        "p_platform": "android",
        "p_version": "1.0.0",
        "p_device": dev,
        "p_panel": "m3u",
        "p_logs": ["PANEL ok", "GET http://hidden.example/stream", "password: secret"],
    })
    check("anon can submit a help ticket", s == 200 and isinstance(d, str) and len(d) == 36, (s, d))
    if isinstance(d, str):
        ticket_ids.append(d)

    s, d = req("POST", "/rest/v1/rpc/submit_support_ticket", {
        "p_contact": contact,
        "p_message": "Wrong poster on this movie",
        "p_kind": "title_report",
        "p_platform": "android",
        "p_device": dev,
        "p_item_id": "m1",
        "p_item_kind": "movie",
        "p_item_title": "Live Support Title",
    })
    check("title report accepted", s == 200 and isinstance(d, str), (s, d))
    if isinstance(d, str):
        ticket_ids.append(d)

    s, d = req("GET", f"/rest/v1/support_tickets?select=id,log_lines,message&device_id=eq.{dev}")
    check("anon cannot read tickets", s in (401, 403) or d == [], (s, d))

    s, rows = req("GET", f"/rest/v1/support_tickets?select=id,log_lines,kind,item_title&device_id=eq.{dev}&order=created_at", key=_live.SEC)
    logs = rows[0]["log_lines"] if isinstance(rows, list) and rows else []
    check("stream URLs and password lines are not stored", logs == ["PANEL ok"], logs)
    check("title report stored with the title", isinstance(rows, list) and any(r.get("item_title") == "Live Support Title" for r in rows), rows)

    s, d = req("POST", "/rest/v1/support_tickets", {
        "contact": "direct", "message": "direct insert",
    })
    check("direct insert refused", s >= 400, (s, d))

    _, app_user = temp_admin(None)
    s, d = req("POST", "/rest/v1/rpc/admin_list_support_tickets", {}, tok=app_user)
    check("plain user cannot list tickets", s >= 400, (s, d))

    _, support = temp_admin("support_agent")
    s, listed = req("POST", "/rest/v1/rpc/admin_list_support_tickets", {"p_search": contact, "p_limit": 10}, tok=support)
    check("support agent lists the new tickets", s == 200 and isinstance(listed, list) and len(listed) >= 2, (s, listed if not isinstance(listed, list) else len(listed)))

    tid = ticket_ids[0] if ticket_ids else None
    s, rid = req("POST", "/rest/v1/rpc/admin_reply_support_ticket", {"p_id": tid, "p_body": "Thanks, we are checking."}, tok=support)
    check("support agent can reply", s == 200 and isinstance(rid, str), (s, rid))
    s, d = req("POST", "/rest/v1/rpc/admin_set_support_status", {"p_id": tid, "p_status": "closed"}, tok=support)
    check("support agent can close a ticket", s in (200, 204), (s, d))
    s, row = req("GET", f"/rest/v1/support_tickets?select=status&id=eq.{tid}", key=_live.SEC)
    check("closed status stored", isinstance(row, list) and row and row[0]["status"] == "closed", row)

    for i in range(3):
        req("POST", "/rest/v1/rpc/submit_support_ticket", {
            "p_contact": contact, "p_message": f"extra {i}", "p_device": dev,
        })
    s, d = req("POST", "/rest/v1/rpc/submit_support_ticket", {
        "p_contact": contact, "p_message": "too many", "p_device": dev,
    })
    check("sixth ticket from the same device in an hour is refused", s >= 400, (s, d))
finally:
    if ticket_ids:
        req("DELETE", f"/rest/v1/support_replies?ticket_id=in.({','.join(ticket_ids)})", key=_live.SEC)
    req("DELETE", f"/rest/v1/support_tickets?device_id=eq.{dev}", key=_live.SEC)
    req("DELETE", f"/rest/v1/support_tickets?contact=like.live*", key=_live.SEC)
    cleanup()
