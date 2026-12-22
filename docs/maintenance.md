# MacPorts overlay maintenance

## Source audit

The Vitte Portfile pins the source snapshot at upstream commit `75ef13038aca3fd1d836380edc389bc26f9967f8`, whose `VERSION` file is `1.0_12.2026_2`. The pinned GitHub archive was downloaded from `https://github.com/vitte-lang/vitte/archive/75ef13038aca3fd1d836380edc389bc26f9967f8.tar.gz`; the Portfile records the SHA-256 digest, RMD160 digest, and exact byte size of that response.

That GitHub snapshot contains checked-in build outputs. The Vitte Portfile runs the upstream `make clean` before building. It does not install or link a checked-in executable or object file. The source release archive currently has no Git tag/release asset suitable for the Portfile, so this is deliberately described as a commit snapshot.

QBE 1.3 comes from the official `https://c9x.me/compile/release/qbe-1.3.tar.xz` archive. The matching checksums and byte size are recorded in `devel/vitte-qbe/Portfile`. The MacPorts tree inspected during this repository setup had no QBE port, so the overlay uses the distinct name `vitte-qbe` rather than claiming the `qbe` port name.

## Build mapping

The Vitte Makefile's `ARCH` values are `aarch64` for Apple Silicon and `x86_64` for Intel. MacPorts calls Apple Silicon `arm64`; the Portfile maps that value to `aarch64`. C compiler, C flags, preprocessor flags, and linker flags come from MacPorts' configure variables. QBE is a run dependency for native user builds and a build dependency for the Vitte integration tests.

The ports are native per-host builds. They do not produce Universal 2 binaries. The declared architectures are `arm64` and `x86_64`. CI uses `macos-15` and `macos-15-intel`; no broader macOS compatibility claim is made from those runs.

## Installed content

The Vitte Portfile stages the upstream `make install` payload under `${destroot}${prefix}`, installs `vitte(1)` and `vittec(1)` manuals, generates bash/zsh/fish completions from the built CLI, installs the VFPL text, and removes `share/vitte/editors` in `post-destroot`. The Makefile install target does not stage the optional package source trees. The port depends on `vitte-qbe`, Python 3.13, and MacPorts' `openssl` shim (currently backed by OpenSSL 3). The CLI uses `python3` and `openssl` from `PATH`; users may need to select Python 3.13 with `port select`, and the Portfile does not change a pre-existing global selection. Tests must inspect the staged and installed payload to catch future changes to the upstream Makefile's install target.

## Updating Vitte

`scripts/generate-portfile.sh` fetches the current upstream `main` commit through GitHub's public API, reads `VERSION` at that same commit, downloads the commit archive over HTTPS, calculates SHA-256, RMD160, and byte size, updates the pin and invokes MacPorts `portindex`. Review the diff, run `scripts/validate.sh`, then run `scripts/test.sh` on the supported runners before publishing the overlay change.

Do not use the script to update a non-clean or unpublished local Vitte source tree. It only tracks public upstream `main`.

## Local repository synchronization

The setup script adds the absolute checkout path as `file:///… [nosync]` before the existing sources. MacPorts resolves the first matching port in source order. The local overlay is intentionally not fetched by `port selfupdate`; `scripts/update.sh` fast-forwards the Git checkout and regenerates `PortIndex`.

Remote MacPorts sources commonly require an appropriately indexed and signed archive. This repository does not yet publish such an archive or maintain a signing key. Do not add an unsigned remote URL and describe it as a secure automatic MacPorts source.

## Tests and evidence

`scripts/validate.sh` regenerates `PortIndex` with `portindex` and runs `port lint --nitpick` for both Portfiles. `scripts/test.sh` fetches, verifies checksums, and runs each port's MacPorts test phase. The `--integration` mode also runs the QBE test phase, installs Vitte in a disposable MacPorts installation, runs `vitte doctor`, compiles and executes a native smoke program, downloads Core into a temporary project, tests package update/list/import/uninstall, inspects the installed file list, and uninstalls Vitte. It verifies the installed manual pages and shell completions and checks that editor integrations and optional package trees are absent.

The Vitte upstream `make check` suite was run from a clean extraction of the pinned archive on macOS ARM64 with the host's QBE 1.3. It passed 21 suites with 0 failures, 0 skipped suites, and 0 timeouts. This does not substitute for MacPorts `port lint`, MacPorts installation, or Intel CI results. The GitHub Actions workflow is the source of truth for those platform results.

## Preparing a MacPorts contribution

This overlay does not mean that Vitte is in the official MacPorts catalogue. Before a separate contribution to `macports/macports-ports`, validate the final Portfiles against current official contribution requirements, check whether `vitte` or `vitte-qbe` names have since been claimed, confirm the maintainer identity and custom-license field are accepted, and attach real ARM64 and Intel test evidence. No external pull request is created by the scripts in this repository.
