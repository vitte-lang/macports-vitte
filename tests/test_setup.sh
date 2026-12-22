#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
temporary_root=$(mktemp -d "${TMPDIR:-/tmp}/macports-vitte-setup-test.XXXXXX")
trap 'rm -rf "$temporary_root"' EXIT HUP INT TERM

test_repo="$temporary_root/repository with spaces"
test_prefix="$temporary_root/macports-prefix"
mkdir -p "$test_repo/scripts" "$test_repo/lang/vitte" "$test_repo/devel/vitte-qbe" \
    "$test_prefix/bin" "$test_prefix/etc/macports"
cp "$repo_root/scripts/setup.sh" "$test_repo/scripts/setup.sh"
printf 'generated-index\n' > "$test_repo/PortIndex"
printf 'PortSystem 1.0\n' > "$test_repo/lang/vitte/Portfile"
printf 'PortSystem 1.0\n' > "$test_repo/devel/vitte-qbe/Portfile"
cat > "$test_prefix/bin/port" <<'PORT'
#!/bin/sh
test "$1" = version
echo 'Version: test stub'
PORT
chmod 755 "$test_prefix/bin/port"
cat > "$test_prefix/etc/macports/sources.conf" <<'SOURCES'
# Keep this existing comment.
rsync://rsync.macports.org/macports/release/tarballs/ports.tar [default]
SOURCES

"$test_repo/scripts/setup.sh" --prefix "$test_prefix" --apply
python3 - "$test_repo" "$test_prefix/etc/macports/sources.conf" <<'PY'
import pathlib
import sys
import urllib.parse

repository = pathlib.Path(sys.argv[1]).resolve()
configuration = pathlib.Path(sys.argv[2]).read_text(encoding="utf-8")
url = "file://" + urllib.parse.quote(str(repository), safe="/")
expected = f"{url} [nosync]"
if expected not in configuration:
    raise SystemExit("setup test: encoded local source is missing")
if configuration.index(expected) > configuration.index("rsync://"):
    raise SystemExit("setup test: local source does not precede the default source")
if configuration.count(expected) != 1:
    raise SystemExit("setup test: source was inserted more than once")
if "# Keep this existing comment.\n" not in configuration:
    raise SystemExit("setup test: an existing comment was not preserved")
PY

before=$(shasum -a 256 "$test_prefix/etc/macports/sources.conf")
"$test_repo/scripts/setup.sh" --prefix "$test_prefix" --apply
after=$(shasum -a 256 "$test_prefix/etc/macports/sources.conf")
test "$before" = "$after"
echo 'setup.sh path quoting, source order, preservation, and idempotence passed.'
