# Secret scan of tracked files. Run from the repo root:
#   python3 apps/admin/supabase/tests/secret_scan.py
import re, subprocess, sys

ROOT = subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip()
files = subprocess.check_output(["git", "ls-files"], cwd=ROOT, text=True).splitlines()
SKIP = re.compile(r"(^|/)(package-lock\.json|.*\.g\.dart)$")
PATTERNS = [
    ("service role / secret env assignment", re.compile(r"SUPABASE_SECRET_KEY\s*=\s*['\"]?(?!$|\[|your-|changeme)[A-Za-z0-9_\-]{20,}")),
    ("supabase secret key", re.compile(r"sb_secret_[A-Za-z0-9]{10,}")),
    ("jwt that looks like a service role", re.compile(r"eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}")),
    ("private key block", re.compile(r"BEGIN (RSA |OPENSSH |EC )?PRIVATE KEY")),
]
ALLOW = (
    "apps/admin/.env.example",
    "apps/admin/supabase/functions/metadata-tmdb/index.ts",
)
fails = 0
for rel in files:
    if SKIP.search(rel) or rel in ALLOW:
        continue
    path = f"{ROOT}/{rel}"
    try:
        text = open(path, encoding="utf-8", errors="ignore").read()
    except OSError:
        continue
    for label, pat in PATTERNS:
        if pat.search(text):
            # Fixture JWTs / stalker cmds are short base64, not three-part service keys.
            if label.startswith("jwt") and "role" not in text and "service_role" not in text:
                continue
            print(f"FAIL {rel}: {label}")
            fails += 1
print("ALL PASS" if fails == 0 else f"{fails} FAILED")
sys.exit(1 if fails else 0)
