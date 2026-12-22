#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
if ! command -v git >/dev/null 2>&1; then
    echo 'update.sh: git is required.' >&2
    exit 1
fi
if ! command -v portindex >/dev/null 2>&1; then
    echo 'update.sh: portindex was not found; install MacPorts first.' >&2
    exit 1
fi

if [ -d "$repo_root/.git" ] || [ -f "$repo_root/.git" ]; then
    if [ -n "$(git -C "$repo_root" status --porcelain)" ]; then
        echo 'update.sh: refusing to pull with local changes; commit or stash them first.' >&2
        exit 1
    fi
    branch=$(git -C "$repo_root" branch --show-current)
    if [ "$branch" != main ]; then
        echo "update.sh: expected branch main, found $branch." >&2
        exit 1
    fi
    git -C "$repo_root" pull --ff-only origin main
else
    echo 'update.sh: this checkout has no .git directory; update it with git first.' >&2
    exit 1
fi

"$repo_root/scripts/generate-index.sh"
