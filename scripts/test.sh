#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
mode=${1:-unit}
port_command=${PORT:-port}
macports_prefix=${MACPORTS_PREFIX:-/opt/local}

port_cmd() {
    if [ "${MACPORTS_TEST_NO_SUDO:-0}" = 1 ]; then
        "$port_command" "$@"
    else
        sudo "$port_command" "$@"
    fi
}

case $mode in
    unit)
        "$repo_root/scripts/validate.sh"
        port_cmd clean --all vitte-qbe
        port_cmd fetch vitte-qbe
        port_cmd checksum vitte-qbe
        port_cmd test vitte-qbe
        port_cmd clean --all vitte
        port_cmd fetch vitte
        port_cmd checksum vitte
        port_cmd test vitte
        ;;
    --integration)
        "$repo_root/scripts/validate.sh"
        if "$port_command" installed vitte 2>/dev/null | grep -Eq 'vitte @'; then
            echo 'test.sh: refusing to replace an already installed Vitte port.' >&2
            echo 'Run this integration test in a disposable MacPorts installation.' >&2
            exit 1
        fi
        port_cmd clean --all vitte-qbe
        port_cmd fetch vitte-qbe
        port_cmd checksum vitte-qbe
        port_cmd test vitte-qbe
        port_cmd clean --all vitte
        port_cmd fetch vitte
        port_cmd checksum vitte
        port_cmd test vitte
        port_cmd install vitte
        port_cmd upgrade vitte

        vitte_command=$macports_prefix/bin/vitte
        if [ ! -x "$vitte_command" ]; then
            echo "test.sh: expected installed command at $vitte_command was not found." >&2
            exit 1
        fi
        "$vitte_command" --version
        "$vitte_command" doctor --verbose

        smoke_dir=$(mktemp -d "${TMPDIR:-/tmp}/vitte-macports-smoke.XXXXXX")
        trap 'rm -rf "$smoke_dir"' EXIT HUP INT TERM
        cat > "$smoke_dir/hello.vit" <<'VITTE'
proc main()
    println("macports-vitte-ok")
VITTE
        smoke_output=$(cd "$smoke_dir" && "$vitte_command" run hello.vit)
        case $smoke_output in
            *macports-vitte-ok*) ;;
            *) echo "test.sh: native smoke output did not match: $smoke_output" >&2; exit 1 ;;
        esac

        package_dir=$smoke_dir/package-manager
        mkdir -p "$package_dir"
        (cd "$package_dir" && "$vitte_command" init macports-smoke --lib)
        (cd "$package_dir" && "$vitte_command" install core)
        (cd "$package_dir" && "$vitte_command" update)
        list_output=$(cd "$package_dir" && "$vitte_command" list)
        case $list_output in
            *core*) ;;
            *) echo "test.sh: installed Core package is missing from vitte list: $list_output" >&2; exit 1 ;;
        esac
        cat > "$package_dir/core-smoke.vit" <<'VITTE'
#import <core/array>
proc main()
    mut values: i32[2] = [11, 22]
    if core_array_length_i32(values) == 2
        println("core-module-ok")
    else
        println("core-module-failed")
VITTE
        package_output=$(cd "$package_dir" && "$vitte_command" run core-smoke.vit)
        case $package_output in
            *core-module-ok*) ;;
            *) echo "test.sh: installed Core import failed: $package_output" >&2; exit 1 ;;
        esac
        (cd "$package_dir" && "$vitte_command" uninstall core)
        remaining_packages=$(cd "$package_dir" && "$vitte_command" list)
        case $remaining_packages in
            *core*) echo 'test.sh: Core remains listed after uninstall.' >&2; exit 1 ;;
        esac

        contents=$("$port_command" contents vitte)
        case $contents in
            *'/share/vitte/editors/'*|*'/share/vitte/editors') echo 'test.sh: editor files were installed.' >&2; exit 1 ;;
            *'/share/man/man1/vitte.1'*) ;;
            *) echo 'test.sh: vitte(1) manual was not installed.' >&2; exit 1 ;;
        esac
        optional_package_files=$(printf '%s\n' "$contents" | sed -nE '/\/(lib\/vitte\/package|lib\/vitte\/packages|share\/vitte\/package|share\/vitte\/packages|share\/vitte\/modules)\//p' | grep -v '/README.txt$' || true)
        if [ -n "$optional_package_files" ]; then
            echo "test.sh: optional Vitte package files were installed: $optional_package_files" >&2
            exit 1
        fi
        case $contents in *'/share/man/man1/vittec.1'*) ;; *) echo 'test.sh: vittec(1) manual was not installed.' >&2; exit 1 ;; esac
        case $contents in
            *'/share/bash-completion/completions/vitte'*) ;;
            *) echo 'test.sh: bash completion was not installed.' >&2; exit 1 ;;
        esac
        case $contents in *'/share/zsh/site-functions/_vitte'*) ;; *) echo 'test.sh: zsh completion was not installed.' >&2; exit 1 ;; esac
        case $contents in *'/share/fish/vendor_completions.d/vitte.fish'*) ;; *) echo 'test.sh: fish completion was not installed.' >&2; exit 1 ;; esac

        port_cmd uninstall vitte
        if "$port_command" installed vitte 2>/dev/null | grep -Eq 'vitte @'; then
            echo 'test.sh: Vitte remains installed after uninstall.' >&2
            exit 1
        fi
        port_cmd install vitte
        port_cmd uninstall vitte
        if "$port_command" installed vitte 2>/dev/null | grep -Eq 'vitte @'; then
            echo 'test.sh: Vitte remains installed after reinstall/uninstall.' >&2
            exit 1
        fi
        echo 'QBE/Vitte tests, install/upgrade, doctor, native compile/run, Core package-manager flow, contents, uninstall, and reinstall passed.'
        ;;
    *)
        echo "Usage: $0 [unit|--integration]" >&2
        exit 2
        ;;
esac
