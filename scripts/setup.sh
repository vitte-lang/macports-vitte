#!/bin/sh
set -eu

usage() {
    cat <<'EOF'
Usage: setup.sh [--prefix PATH] [--apply]

Register this checkout as a local, non-synchronizing MacPorts source.
Without --apply, print the exact source line and next steps.

For the standard MacPorts prefix, apply with:
  sudo ./scripts/setup.sh --apply

Use --prefix when MacPorts is installed under a nonstandard prefix.
EOF
}

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
prefix=${MACPORTS_PREFIX:-/opt/local}
apply=0

while [ "$#" -gt 0 ]; do
    case $1 in
        --prefix)
            [ "$#" -ge 2 ] || { echo 'setup.sh: --prefix requires a path' >&2; exit 2; }
            prefix=$2
            shift 2
            ;;
        --apply)
            apply=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "setup.sh: unknown argument: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

case $prefix in
    /*) ;;
    *) echo 'setup.sh: MacPorts prefix must be an absolute path' >&2; exit 2 ;;
esac

port_command=$prefix/bin/port
if [ ! -x "$port_command" ]; then
    echo "setup.sh: MacPorts was not found at $port_command. Install MacPorts under the requested prefix first." >&2
    exit 1
fi
"$port_command" version >/dev/null

if [ ! -s "$repo_root/PortIndex" ]; then
    echo 'setup.sh: PortIndex is missing. Run ./scripts/generate-index.sh first.' >&2
    exit 1
fi
if [ ! -f "$repo_root/lang/vitte/Portfile" ] || [ ! -f "$repo_root/devel/vitte-qbe/Portfile" ]; then
    echo 'setup.sh: one or more required Portfiles are missing.' >&2
    exit 1
fi

config_file=$prefix/etc/macports/sources.conf
if [ ! -f "$config_file" ] || [ -L "$config_file" ]; then
    echo "setup.sh: expected a regular MacPorts configuration file at $config_file" >&2
    exit 1
fi

repo_url=$(python3 - "$repo_root" <<'PY'
import pathlib
import sys
import urllib.parse

path = pathlib.Path(sys.argv[1]).resolve()
print("file://" + urllib.parse.quote(str(path), safe="/"))
PY
)

if [ "$apply" -eq 0 ]; then
    printf 'MacPorts source: %s [nosync]\n' "$repo_url"
    printf 'Configuration:   %s\n' "$config_file"
    printf '\nAfter reviewing the path, run:\n'
    python3 - "$0" "$prefix" <<'PY'
import shlex
import sys

print("  sudo " + shlex.join([sys.argv[1], "--prefix", sys.argv[2], "--apply"]))
PY
    printf 'Then verify with:\n  port search vitte\n  port info vitte\n'
    exit 0
fi

python3 - "$config_file" "$repo_url" <<'PY'
import os
import pathlib
import stat
import sys
import tempfile

config = pathlib.Path(sys.argv[1])
url = sys.argv[2]
entry = f"{url} [nosync]"
marker = "# Vitte MacPorts overlay (managed by macports-vitte)"

if not config.is_file() or config.is_symlink():
    raise SystemExit(f"setup.sh: refusing non-regular configuration file: {config}")
try:
    with config.open("r", encoding="utf-8", newline="") as source:
        original = source.read()
except OSError as error:
    raise SystemExit(f"setup.sh: cannot read {config}: {error}")

lines = original.splitlines(keepends=True)
for line in lines:
    active = line.split("#", 1)[0].strip()
    if active == url or active == entry:
        print("setup.sh: source is already configured; no change made")
        raise SystemExit(0)

newline = "\r\n" if "\r\n" in original else "\n"
if original and not original.endswith(("\n", "\r")):
    lines.append(newline)

insert_at = next(
    (index for index, line in enumerate(lines)
     if line.strip() and not line.lstrip().startswith("#")),
    len(lines),
)
lines[insert_at:insert_at] = [marker + newline, entry + newline]

mode = stat.S_IMODE(config.stat().st_mode)
fd, temporary_name = tempfile.mkstemp(prefix=f".{config.name}.", dir=config.parent)
try:
    with os.fdopen(fd, "w", encoding="utf-8", newline="") as temporary:
        temporary.writelines(lines)
        temporary.flush()
        os.fsync(temporary.fileno())
    os.chmod(temporary_name, mode)
    os.replace(temporary_name, config)
    directory_fd = os.open(config.parent, os.O_RDONLY)
    try:
        os.fsync(directory_fd)
    finally:
        os.close(directory_fd)
except OSError as error:
    try:
        os.unlink(temporary_name)
    except FileNotFoundError:
        pass
    raise SystemExit(f"setup.sh: cannot update {config}: {error}")

print(f"setup.sh: registered {url} [nosync] before the existing sources")
PY
