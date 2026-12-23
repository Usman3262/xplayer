# Live checks for 10.4 settings list. Run from apps/admin:
#   PYTHONIOENCODING=utf-8 python supabase/tests/live_settings_check.py
import sys
sys.path.insert(0, "supabase/tests")
from _live import req, temp_admin, check, cleanup

try:
    s, d = req("GET", "/rest/v1/app_settings?select=key,category&limit=5")
    check("anon cannot list app settings", s in (401, 403) or d == [], (s, d))

    _, plain = temp_admin(None)
    s, d = req("GET", "/rest/v1/app_settings?select=key,category,description", tok=plain)
    check("plain user cannot list app settings", d == [] or s >= 400, (s, d))

    _, admin = temp_admin("admin")
    s, rows = req("GET", "/rest/v1/app_settings?select=key,category,description,value_type&order=key", tok=admin)
    check("admin with settings.read lists every setting", s == 200 and isinstance(rows, list) and len(rows) >= 10, (s, len(rows) if isinstance(rows, list) else rows))
    keys = {r["key"] for r in rows} if isinstance(rows, list) else set()
    check("list includes player and diagnostics keys", "player.live_format" in keys and "diagnostics.remote_logs" in keys, sorted(keys)[:8])
finally:
    cleanup()
