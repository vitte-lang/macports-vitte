# Changelog

## Unreleased

- Pin Vitte `1.0_12.2026_3` to upstream commit `5aef2301e69faefe4c10c630d25e0092db7232e2`; calculate the source archive checksums and size from that immutable snapshot.
- Allow the Portfile updater to select an explicit upstream tag or commit with `--source-ref`, while retaining `main` as its default.
- Add MacPorts Portfiles for Vitte and its QBE 1.3 backend dependency.
- Clean the source snapshot's checked-in build outputs before compiling, and pass MacPorts' C and linker flags with their required quoting and upstream C11/include flags.
- Keep the runtime's package namespace available without bundling optional registry packages.
- Add idempotent local-source setup, PortIndex generation, source update, validation, and disposable integration-test scripts.
- Add native ARM64 and x86_64 GitHub Actions integration jobs.
- Exercise QBE and Vitte tests, native installation, doctor, project-local Core package management, upgrade handling, uninstall, and reinstall.
- Document the overlay as separate from the official MacPorts catalogue and make its local Git synchronization behavior explicit.
