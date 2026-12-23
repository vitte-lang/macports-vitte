#!/usr/bin/env python3
"""Pin the current upstream Vitte commit and its actual GitHub archive hashes."""

from __future__ import annotations

import hashlib
import argparse
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
PORTFILE = ROOT / "lang" / "vitte" / "Portfile"
API_BASE = "https://api.github.com/repos/vitte-lang/vitte/commits/"
RAW_BASE = "https://raw.githubusercontent.com/vitte-lang/vitte"
ARCHIVE_BASE = "https://github.com/vitte-lang/vitte/archive"


def get(url: str) -> bytes:
    request = urllib.request.Request(
        url,
        headers={
            "Accept": "application/vnd.github+json",
            "User-Agent": "macports-vitte-update/1",
        },
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return response.read()


def replace_once(contents: str, pattern: str, replacement: str, label: str) -> str:
    updated, count = re.subn(pattern, replacement, contents, count=1, flags=re.MULTILINE)
    if count != 1:
        raise RuntimeError(f"expected exactly one {label} field in {PORTFILE}")
    return updated


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--source-ref",
        default="main",
        help="upstream Vitte branch, tag, or commit to pin (default: main)",
    )
    args = parser.parse_args()

    if not shutil_which("portindex"):
        raise RuntimeError("portindex was not found; install MacPorts before updating")

    source_ref = urllib.parse.quote(args.source_ref, safe="")
    commit_info = json.loads(get(f"{API_BASE}{source_ref}"))
    commit = commit_info.get("sha", "")
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise RuntimeError("GitHub did not return a full immutable commit identifier")

    version = get(f"{RAW_BASE}/{commit}/VERSION").decode("utf-8").strip()
    if not re.fullmatch(r"[A-Za-z0-9._+-]+", version):
        raise RuntimeError(f"upstream VERSION is not a valid MacPorts version token: {version!r}")

    archive = get(f"{ARCHIVE_BASE}/{commit}.tar.gz")
    sha256 = hashlib.sha256(archive).hexdigest()
    rmd160 = hashlib.new("ripemd160", archive).hexdigest()
    size = len(archive)

    previous = PORTFILE.read_text(encoding="utf-8")
    updated = replace_once(previous, r"^version\s+\S+$", f"version                 {version}", "version")
    updated = replace_once(updated, r"^set git_commit\s+\S+$", f"set git_commit          {commit}", "git_commit")
    checksum_pattern = r"^checksums\s+rmd160\s+\S+\s+\\\n\s+sha256\s+\S+\s+\\\n\s+size\s+\d+$"
    line_continuation = chr(92) + "\n"
    checksum_block = (
        f"checksums               rmd160  {rmd160} " + line_continuation
        + f"                        sha256  {sha256} " + line_continuation
        + f"                        size    {size}"
    )
    updated = replace_once(updated, checksum_pattern, checksum_block, "checksums")

    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=PORTFILE.parent, delete=False) as temporary:
        temporary.write(updated)
        temporary.flush()
        os.fsync(temporary.fileno())
        os.fchmod(temporary.fileno(), PORTFILE.stat().st_mode & 0o777)
        pathlib.Path(temporary.name).replace(PORTFILE)

    try:
        result = subprocess.run(["portindex", "-e"], cwd=ROOT, check=False)
        if result.returncode != 0:
            raise RuntimeError("portindex failed after updating the Vitte Portfile")
        index = (ROOT / "PortIndex").read_text(encoding="utf-8", errors="replace")
        entries = {
            fields[0]
            for line in index.splitlines()
            if len(fields := line.split()) == 2 and fields[1].isdigit()
        }
        if not {"vitte", "vitte-qbe"}.issubset(entries):
            raise RuntimeError("generated PortIndex is missing one or more Vitte ports")
    except Exception:
        PORTFILE.write_text(previous, encoding="utf-8")
        subprocess.run(["portindex", "-e"], cwd=ROOT, check=False)
        raise

    print(f"Vitte source pinned to {commit} ({version})")
    print(f"sha256 {sha256}")
    print(f"rmd160 {rmd160}")
    print(f"size {size}")
    return 0


def shutil_which(command: str) -> str | None:
    import shutil

    return shutil.which(command)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError, ValueError, json.JSONDecodeError) as error:
        print(f"update-portfile.py: {error}", file=sys.stderr)
        raise SystemExit(1)
