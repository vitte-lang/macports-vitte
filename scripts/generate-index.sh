#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
if ! command -v portindex >/dev/null 2>&1; then
    echo 'generate-index.sh: MacPorts portindex was not found; install MacPorts first.' >&2
    exit 1
fi

output=$(cd "$repo_root" && portindex -e 2>&1) || {
    printf '%s\n' "$output" >&2
    exit 1
}
printf '%s\n' "$output"

if [ ! -s "$repo_root/PortIndex" ]; then
    echo 'generate-index.sh: portindex did not create a non-empty PortIndex.' >&2
    exit 1
fi
python3 - "$repo_root/PortIndex" <<'PY'
import pathlib
import sys

index = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8", errors="replace")
entries = set()
for line in index.splitlines():
    fields = line.split()
    if len(fields) == 2 and fields[1].isdigit():
        entries.add(fields[0])
missing = [name for name in ("vitte", "vitte-qbe") if name not in entries]
if missing:
    raise SystemExit("generate-index.sh: generated PortIndex is missing: " + ", ".join(missing))
PY
