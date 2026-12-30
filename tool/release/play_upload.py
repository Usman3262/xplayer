#!/usr/bin/env python3
"""Upload an Onn Player app bundle to Google Play from the command line.

Uses the Play Developer API with the service account key kept outside the repo
(~/Keys/onnplayer/play-publisher.json). No extra packages: the OAuth token is
signed with `openssl`. The FIRST upload of a new app must be done in the Play
Console website; after that this script works for every release.

  python3 tool/release/play_upload.py dist/onn-player-6.0.45-play.aab \
      --track internal --notes "Bug fixes and a faster player."

Tracks: internal | alpha (closed testing) | beta (open testing) | production.
--status: completed (default) | draft | inProgress (with --fraction for staged rollout).
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import subprocess
import sys
import tempfile
import time
import urllib.parse
import urllib.request

PACKAGE = "com.onnplayer.app"
KEY_FILE = os.path.expanduser("~/Keys/onnplayer/play-publisher.json")
API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications"
UPLOAD = "https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications"
SCOPE = "https://www.googleapis.com/auth/androidpublisher"


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def access_token(key: dict) -> str:
    now = int(time.time())
    header = b64url(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claims = b64url(json.dumps({
        "iss": key["client_email"], "scope": SCOPE, "aud": key["token_uri"],
        "iat": now, "exp": now + 3600,
    }).encode())
    unsigned = f"{header}.{claims}".encode()
    with tempfile.NamedTemporaryFile("w", delete=False) as f:
        f.write(key["private_key"])
        pem = f.name
    try:
        os.chmod(pem, 0o600)
        sig = subprocess.run(["openssl", "dgst", "-sha256", "-sign", pem], input=unsigned,
                             capture_output=True, check=True).stdout
    finally:
        os.remove(pem)
    jwt = f"{header}.{claims}.{b64url(sig)}"
    body = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer", "assertion": jwt}).encode()
    with urllib.request.urlopen(urllib.request.Request(key["token_uri"], data=body), timeout=30) as r:
        return json.load(r)["access_token"]


def call(token: str, method: str, url: str, body=None, data: bytes | None = None, ctype="application/json"):
    headers = {"Authorization": f"Bearer {token}"}
    payload = data
    if body is not None:
        payload = json.dumps(body).encode()
    if payload is not None:
        headers["Content-Type"] = ctype
    req = urllib.request.Request(url, data=payload, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=900) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf8", "ignore")
        sys.exit(f"Play API {method} failed ({e.code}): {detail[:800]}")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("bundle", help="path to the .aab")
    ap.add_argument("--track", default="internal")
    ap.add_argument("--status", default="completed", choices=["completed", "draft", "inProgress", "halted"])
    ap.add_argument("--fraction", type=float, help="staged rollout share (0-1) with --status inProgress")
    ap.add_argument("--notes", default="", help="release notes (en-US)")
    ap.add_argument("--check", action="store_true", help="only check access (open + delete an edit)")
    a = ap.parse_args()

    key = json.load(open(KEY_FILE))
    token = access_token(key)
    edit = call(token, "POST", f"{API}/{PACKAGE}/edits", body={})["id"]
    if a.check:
        call(token, "DELETE", f"{API}/{PACKAGE}/edits/{edit}")
        print(f"OK: {key['client_email']} can publish {PACKAGE}")
        return

    size = os.path.getsize(a.bundle)
    print(f"Uploading {a.bundle} ({size / 1e6:.1f} MB)…")
    with open(a.bundle, "rb") as f:
        bundle = call(token, "POST", f"{UPLOAD}/{PACKAGE}/edits/{edit}/bundles?uploadType=media",
                      data=f.read(), ctype="application/octet-stream")
    code = bundle["versionCode"]
    print(f"Uploaded versionCode {code}")

    release = {"versionCodes": [str(code)], "status": a.status}
    if a.notes:
        release["releaseNotes"] = [{"language": "en-US", "text": a.notes[:500]}]
    if a.status == "inProgress" and a.fraction:
        release["userFraction"] = a.fraction
    call(token, "PUT", f"{API}/{PACKAGE}/edits/{edit}/tracks/{a.track}", body={"track": a.track, "releases": [release]})
    call(token, "POST", f"{API}/{PACKAGE}/edits/{edit}:commit")
    print(f"Done: versionCode {code} on track '{a.track}' ({a.status}).")


if __name__ == "__main__":
    main()
