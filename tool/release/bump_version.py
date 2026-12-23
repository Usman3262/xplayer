#!/usr/bin/env python3
"""Show or bump phone + TV pubspec versions together.

  python3 tool/release/bump_version.py
  python3 tool/release/bump_version.py --patch
"""
from __future__ import annotations

import argparse
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FILES = [ROOT / "apps/mobile/pubspec.yaml", ROOT / "apps/tv/pubspec.yaml"]
LINE = re.compile(r"^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$", re.M)


def read(path: Path) -> tuple[int, int, int, int]:
    m = LINE.search(path.read_text())
    if not m:
        raise SystemExit(f"no version line in {path}")
    return tuple(int(x) for x in m.groups())  # type: ignore[return-value]


def write(path: Path, ver: tuple[int, int, int, int]) -> None:
    text = path.read_text()
    new, n = LINE.subn(f"version: {ver[0]}.{ver[1]}.{ver[2]}+{ver[3]}", text, count=1)
    if n != 1:
        raise SystemExit(f"could not write version in {path}")
    path.write_text(new)


def main() -> None:
    p = argparse.ArgumentParser()
    g = p.add_mutually_exclusive_group()
    g.add_argument("--patch", action="store_true")
    g.add_argument("--minor", action="store_true")
    g.add_argument("--major", action="store_true")
    args = p.parse_args()

    current = [read(f) for f in FILES]
    for f, v in zip(FILES, current):
        print(f"{f.relative_to(ROOT)}: {v[0]}.{v[1]}.{v[2]}+{v[3]}")
    if not (args.patch or args.minor or args.major):
        return

    names = {(v[0], v[1], v[2]) for v in current}
    if len(names) != 1:
        raise SystemExit("phone and TV version names differ; align them before bumping")

    major, minor, patch = current[0][0], current[0][1], current[0][2]
    if args.major:
        major, minor, patch = major + 1, 0, 0
    elif args.minor:
        minor, patch = minor + 1, 0
    else:
        patch += 1

    for f, old in zip(FILES, current):
        write(f, (major, minor, patch, old[3] + 1))
        print(f"wrote {f.relative_to(ROOT)}: {major}.{minor}.{patch}+{old[3] + 1}")


if __name__ == "__main__":
    main()
