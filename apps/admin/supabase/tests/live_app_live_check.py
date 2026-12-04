"""Live checks for 8.7 live app (Realtime broadcast from the database).
Temporary users only; the override row is removed again. Run from apps/admin:
  PYTHONIOENCODING=utf-8 python supabase/tests/live_app_live_check.py"""
import asyncio, json, sys, threading, time
sys.path.insert(0, "supabase/tests")
import websockets
from _live import req, check, cleanup, temp_admin, U, PUB, SEC

WS = U.replace("https://", "wss://") + f"/realtime/v1/websocket?apikey={PUB}&vsn=1.0.0"


class Listener:
    """Joins one topic in a background thread and records broadcast payloads."""

    def __init__(self, topic, token=None, private=False):
        self.topic, self.token, self.private = topic, token, private
        self.events, self.join_status = [], None
        self._ready = threading.Event()
        self._stop = False
        threading.Thread(target=lambda: asyncio.run(self._run()), daemon=True).start()
        self._ready.wait(15)

    async def _run(self):
        async with websockets.connect(WS) as ws:
            payload = {"config": {"broadcast": {"self": False}, "presence": {"key": ""}, "private": self.private}}
            if self.token:
                payload["access_token"] = self.token
            await ws.send(json.dumps({"topic": f"realtime:{self.topic}", "event": "phx_join", "payload": payload, "ref": "1", "join_ref": "1"}))
            last_beat = time.time()
            while not self._stop:
                try:
                    m = json.loads(await asyncio.wait_for(ws.recv(), 1))
                except asyncio.TimeoutError:
                    m = None
                if time.time() - last_beat > 20:
                    await ws.send(json.dumps({"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": "hb"}))
                    last_beat = time.time()
                if not m:
                    continue
                if m.get("event") == "phx_reply" and m.get("ref") == "1":
                    self.join_status = m["payload"].get("status")
                    await asyncio.sleep(1.5)  # let the subscription settle
                    self._ready.set()
                elif m.get("event") == "broadcast":
                    self.events.append(m["payload"].get("payload"))
                elif m.get("event") in ("phx_error", "phx_close"):
                    self.join_status = self.join_status or "error"
                    self._ready.set()

    def wait(self, pred, seconds=8):
        end = time.time() + seconds
        while time.time() < end:
            if any(pred(e or {}) for e in self.events):
                return True
            time.sleep(0.2)
        return False

    def close(self):
        self._stop = True


def rpc(fn, body, tok=None):
    return req("POST", f"/rest/v1/rpc/{fn}", body, tok=tok)


listeners = []
try:
    a_id, A = temp_admin(None, mfa=False)
    b_id, B = temp_admin(None, mfa=False)

    cfg = Listener("app-config"); listeners.append(cfg)
    check("guest joins public app-config topic", cfg.join_status == "ok", cfg.join_status)
    la = Listener(f"user:{a_id}", A, private=True); listeners.append(la)
    check("A joins own private topic", la.join_status == "ok", la.join_status)
    spy = Listener(f"user:{a_id}", B, private=True); listeners.append(spy)
    anon_spy = Listener(f"user:{a_id}", None, private=True); listeners.append(anon_spy)

    # Config: a feature override change → message on app-config
    s, d = req("POST", "/rest/v1/feature_overrides", {"flag_key": "movies", "target_type": "user", "target_value": a_id, "enabled": True},
               key=SEC, headers={"Prefer": "return=representation"})
    ov = d[0]["id"] if s in (200, 201) else None
    check("override change → app-config message with version", cfg.wait(lambda e: "version" in e), cfg.events)
    if ov:
        req("DELETE", f"/rest/v1/feature_overrides?id=eq.{ov}", key=SEC)

    # Own rows
    rpc("library_push", {"p_panel": "xtream:panel.example", "p_items": [{"id": "1", "title": "Dune", "my_list": True}]}, A)
    check("library change → 'library' on A's topic", la.wait(lambda e: e.get("kind") == "library"), la.events)
    rpc("profiles_list", {}, A)
    check("profile created → 'profiles'", la.wait(lambda e: e.get("kind") == "profiles"), la.events)
    rpc("device_checkin", {"p_device": {"id": "zzlivedev0001", "platform": "android"}, "p_signed_in": True}, A)
    check("new device → 'devices'", la.wait(lambda e: e.get("kind") == "devices"), la.events)
    n_dev = sum(1 for e in la.events if (e or {}).get("kind") == "devices")
    time.sleep(1.2)
    rpc("device_checkin", {"p_device": {"id": "zzlivedev0001", "platform": "android"}, "p_signed_in": True}, A)
    time.sleep(4)
    check("plain check-in (last seen only) → no message (no loop)",
          sum(1 for e in la.events if (e or {}).get("kind") == "devices") == n_dev, la.events)
    rpc("device_revoke_mine", {"p_device": "zzlivedev0001"}, A)
    end = time.time() + 8
    while time.time() < end and sum(1 for e in la.events if (e or {}).get("kind") == "devices") <= n_dev:
        time.sleep(0.2)
    check("device signed out → 'devices'", sum(1 for e in la.events if (e or {}).get("kind") == "devices") > n_dev, la.events)

    check("B hears nothing on A's topic", spy.events == [], (spy.join_status, spy.events))
    check("anon hears nothing on A's topic", anon_spy.events == [], (anon_spy.join_status, anon_spy.events))
    check("payloads carry no data (kind + Realtime message id only)", all(set((e or {}).keys()) <= {"kind", "id"} for e in la.events), la.events)
finally:
    for l in listeners:
        l.close()
    cleanup()
    sys.exit(0)
