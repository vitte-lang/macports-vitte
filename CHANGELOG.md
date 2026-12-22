# Changelog

## Unreleased

- Add MacPorts Portfiles for Vitte and its QBE 1.3 backend dependency.
- Pin the Vitte source snapshot to upstream commit `b6bae0af3315496fad1a513712fe809aedfbbb20` and record verified SHA-256, RMD160, and archive size.
- Clean the source snapshot's checked-in build outputs before compiling, and pass MacPorts' C and linker flags with their required quoting and upstream C11/include flags.
- Keep the runtime's package namespace available without bundling optional registry packages.
- Add idempotent local-source setup, PortIndex generation, source update, validation, and disposable integration-test scripts.
- Add native ARM64 and x86_64 GitHub Actions integration jobs.
- Exercise QBE and Vitte tests, native installation, doctor, project-local Core package management, upgrade handling, uninstall, and reinstall.
- Document the overlay as separate from the official MacPorts catalogue and make its local Git synchronization behavior explicit.
