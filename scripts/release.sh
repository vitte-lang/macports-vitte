#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
"$repo_root/scripts/validate.sh"
"$repo_root/scripts/test.sh" --integration
git -C "$repo_root" diff --check

cat <<'EOF'
The local MacPorts validation and integration run passed.
This script does not create tags, GitHub releases, or official MacPorts submissions.
EOF
