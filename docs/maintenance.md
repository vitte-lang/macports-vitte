# MacPorts overlay maintenance

## Source audit

The Vitte Portfile pins the source snapshot at upstream commit `5aef2301e69faefe4c10c630d25e0092db7232e2`, whose `VERSION` file is `1.0_12.2026_3`. The pinned GitHub archive was downloaded from `https://github.com/vitte-lang/vitte/archive/5aef2301e69faefe4c10c630d25e0092db7232e2.tar.gz`; the Portfile records the SHA-256 digest, RMD160 digest, and exact byte size of that response.

That GitHub snapshot contains checked-in build outputs. The Vitte Portfile runs the upstream `make clean` before building. It does not install or link a checked-in executable or object file. The source release archive currently has no Git tag/release asset suitable for the Portfile, so this is deliberately described as a commit snapshot.

QBE 1.3 comes from the official `https://c9x.me/compile/release/qbe-1.3.tar.xz` archive. The matching checksums and byte size are recorded in `devel/vitte-qbe/Portfile`. The MacPorts tree inspected during this repository setup had no QBE port, so the overlay uses the distinct name `vitte-qbe` rather than claiming the `qbe` port name.

## Build mapping

The Vitte Makefile's `ARCH` values are `aarch64` for Apple Silicon and `x86_64` for Intel. MacPorts calls Apple Silicon `arm64`; the Portfile maps that value to `aarch64`. The Portfile preserves MacPorts' C compiler, optimization, preprocessor, SDK, architecture, and linker flags while adding the C11 standard, project include path, feature macro, and warning flags required by the upstream Makefile. QBE is a run dependency for native user builds and a build dependency for Vitte integration tests.

The ports are native per-host builds. They do not produce Universal 2 binaries. The declared architectures are `arm64` and `x86_64`. CI uses `macos-15` and `macos-15-intel`; no broader macOS compatibility claim is made from those runs.

## Installed content

The Vitte Portfile stages the upstream `make install` payload under `${destroot}${prefix}`, creates the `${prefix}/lib/vitte/package` namespace with a README for the CLI's package-path check, installs `vitte(1)` and `vittec(1)` manuals, generates bash/zsh/fish completions from the built CLI, installs the VFPL text, and removes `share/vitte/editors` in `post-destroot`. The package namespace contains no Core, IO, Math, or other registry package. The Makefile install target does not stage optional package source trees. The port depends on `vitte-qbe`, Python 3.13, and MacPorts' `openssl` shim (currently backed by OpenSSL 3). The CLI uses `python3` and `openssl` from `PATH`; users may need to select Python 3.13 with `port select`, and the Portfile does not change a pre-existing global selection. Tests must inspect the staged and installed payload to catch future changes to the upstream Makefile's install target.

## Updating Vitte

`scripts/generate-portfile.sh` defaults to the current upstream `main` commit; `--source-ref COMMIT_OR_TAG` selects an explicit upstream ref. The script resolves the ref through GitHub's public API, reads `VERSION` at that exact commit, downloads the commit archive over HTTPS, calculates SHA-256, RMD160, and byte size, updates the pin, and invokes MacPorts `portindex`. Review the diff, run `scripts/validate.sh`, then run `scripts/test.sh` on the supported runners before publishing the overlay change. Version `1.0_12.2026_3` is pinned with:

```sh
./scripts/generate-portfile.sh --source-ref 5aef2301e69faefe4c10c630d25e0092db7232e2
```

Do not use the script to update a non-clean or unpublished local Vitte source tree. It only tracks public upstream `main`.

## Local repository synchronization

The setup script adds the absolute checkout path as `file:///… [nosync]` before the existing sources. MacPorts resolves the first matching port in source order. The local overlay is intentionally not fetched by `port selfupdate`; `scripts/update.sh` fast-forwards the Git checkout and regenerates `PortIndex`.

Remote MacPorts sources commonly require an appropriately indexed and signed archive. This repository does not yet publish such an archive or maintain a signing key. Do not add an unsigned remote URL and describe it as a secure automatic MacPorts source.

## Tests and evidence

`scripts/validate.sh` regenerates `PortIndex` with `portindex` and runs `port lint --nitpick` for both Portfiles. `scripts/test.sh` fetches, verifies checksums, and runs each port's MacPorts test phase. The Vitte test phase puts the active Xcode Developer Directory first on `PATH` so LLDB tools are selected from one toolchain. The `--integration` mode also runs the QBE test phase, installs and exercises `port upgrade vitte` against the same source pin, runs `vitte doctor`, compiles and executes a native smoke program, downloads Core into a temporary project, tests package update/list/import/uninstall, inspects the installed file list, and uninstalls and reinstalls Vitte. The same-version `port upgrade` check verifies MacPorts' up-to-date path; it does not simulate a new Vitte version. The script verifies the installed manual pages and shell completions and checks that editor integrations and optional package trees are absent.

On 2026-12-23, the final MacPorts integration ran in an isolated MacPorts 2.12.7 prefix on macOS 26.7.4 ARM64, with Homebrew also present on the host. Both Portfiles passed `port lint --nitpick` with 0 warnings; QBE's test phase and Vitte's `make check` passed, with all 21 Vitte suites passing and 0 failures, skips, timeouts, crashes, or errors. The test then verified `vitte doctor`, native compile/run, the Core package-manager flow, installed file contents, upgrade handling, uninstall, and reinstall. The PATH put the MacPorts prefix before Homebrew.

GitHub Actions run [51198142041](https://github.com/vitte-lang/macports-vitte/actions/runs/51198142041) completed successfully on both native runners: `macos-15` ARM64 and `macos-15-intel` x86_64. That run validated the previous `_2` pin.

On 2026-12-23, the same isolated MacPorts 2.12.7 prefix was used to test the updated `1.0_12.2026_3` pin on macOS 26.7.4 ARM64. Both Portfiles passed `port lint --nitpick` with 0 warnings, QBE and Vitte port tests passed, `vitte --version` reported `vittec 1.0_12.2026_3`, and `vitte doctor`, native compile/run, the Core package-manager flow, upgrade handling, uninstall, and reinstall all passed. GitHub Actions for the `_3` pin is triggered by the packaging commit. Architecture evidence applies only to the specific runners that complete successfully; it does not establish compatibility with every macOS release.

## Preparing a MacPorts contribution

This overlay does not mean that Vitte is in the official MacPorts catalogue. The `lang/vitte` and `devel/vitte-qbe` paths were checked against `macports/macports-ports` on 2026-12-23 and neither exists there. Both Portfiles pass the local MacPorts 2.12.7 `port lint --nitpick` check, and the ARM64 and Intel integration evidence is linked above. An official submission still needs review against the current contribution instructions, including acceptance of the project maintainer identity and the custom `VFPL-1.0` license identifier. The source currently has no release tag or release archive, so a commit-pinned snapshot is used. The overlay's local `PortIndex` is not submitted to the upstream ports tree. No external pull request has been opened; the original task explicitly requires authorization before submitting one.
