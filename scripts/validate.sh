#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
port_command=${PORT:-port}

command -v portindex >/dev/null 2>&1 || {
    echo 'validate.sh: MacPorts portindex is required.' >&2
    exit 1
}
command -v "$port_command" >/dev/null 2>&1 || {
    echo "validate.sh: MacPorts command not found: $port_command" >&2
    exit 1
}

"$repo_root/scripts/generate-index.sh"
"$repo_root/tests/test_setup.sh"
for port_directory in "$repo_root/lang/vitte" "$repo_root/devel/vitte-qbe"; do
    echo "Linting $(basename "$port_directory")"
    (cd "$port_directory" && "$port_command" lint --nitpick)
done

echo 'MacPorts Portfiles and generated PortIndex passed validation.'
