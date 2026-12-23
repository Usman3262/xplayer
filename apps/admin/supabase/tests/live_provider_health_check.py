# Live checks for 10.3 provider health. Run from apps/admin:
#   PYTHONIOENCODING=utf-8 python supabase/tests/live_provider_health_check.py
import secrets, sys
sys.path.insert(0, "supabase/tests")
import _live
from _live import req, temp_admin, check, cleanup

dev = "zzhlth" + secrets.token_hex(5)
host = "health-" + secrets.token_hex(3) + ".example"
try:
    ev = [
        {"tag": "PANEL", "msg": f"GET https://user:secret@{host}/player_api.php → HTTP 200 in 120ms"},
        {"tag": "PANEL", "msg": f"GET https://{host}/player_api.php → TIMEOUT: no answer within 8000ms"},
        {"tag": "PANEL", "msg": f"GET https://{host}/player_api.php → HTTP 429 in 40ms"},
        {"tag": "PANEL", "msg": f"GET https://{host}/player_api.php → HTTP 500 in 90ms"},
        {"tag": "PANEL", "msg": f"{host} answered HTTP 429 → no requests to it for 60s"},
        {"tag": "ERR", "msg": "player failed"},
    ]
    s, n = req("POST", "/rest/v1/rpc/log_app_events", {
        "p_device": dev, "p_session": "hlth1", "p_platform": "android",
        "p_version": "1.0.0", "p_model": "Test", "p_events": ev,
    })
    check("panel log lines stored", s == 200 and n == 6, (s, n))

    s, d = req("POST", "/rest/v1/rpc/admin_provider_health", {"p_days": 7})
    check("anon cannot read provider health", s >= 400, (s, d))

    _, plain = temp_admin(None)
    s, d = req("POST", "/rest/v1/rpc/admin_provider_health", {"p_days": 7}, tok=plain)
    check("plain user cannot read provider health", s >= 400, (s, d))
    s, d = req("GET", "/rest/v1/provider_health_daily?select=host", tok=plain)
    check("plain user cannot read daily host rows", d == [] or s >= 400, (s, d))

    _, cm = temp_admin("content_manager")
    s, overview = req("POST", "/rest/v1/rpc/admin_provider_health", {"p_days": 7}, tok=cm)
    hosts = overview.get("hosts") if isinstance(overview, dict) else None
    row = next((h for h in (hosts or []) if h.get("host") == host), None)
    check("content manager sees the host", s == 200 and row is not None, (s, hosts))
    check("host counts timeout, 429 and error; credentials not stored",
          bool(row) and row.get("timeouts") == 1 and row.get("rate_limited") == 2 and row.get("errors") == 1 and row.get("ok") == 1,
          row)
    check("stored host has no userinfo", bool(row) and "@" not in row.get("host", "") and "secret" not in str(overview), row)

    s, d = req("POST", "/rest/v1/rpc/admin_health_overview", {}, tok=cm)
    check("content manager cannot read health overview", s >= 400, (s, d))

    _, admin = temp_admin("admin")
    s, health = req("POST", "/rest/v1/rpc/admin_health_overview", {}, tok=admin)
    check("admin reads health overview", s == 200 and isinstance(health, dict) and health.get("db_ok") is True, (s, health))
    check("health overview counts recent log lines", isinstance(health, dict) and health.get("log_lines_24h", 0) >= 6, health)
finally:
    req("DELETE", f"/rest/v1/app_logs?device_id=eq.{dev}", key=_live.SEC)
    req("DELETE", f"/rest/v1/provider_health_daily?host=eq.{host}", key=_live.SEC)
    cleanup()
