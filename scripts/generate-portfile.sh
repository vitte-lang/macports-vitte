#!/bin/sh
set -eu
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
exec python3 "$repo_root/scripts/update-portfile.py" "$@"
