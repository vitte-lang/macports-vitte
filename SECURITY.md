# Security policy

## Supported distribution path

The Portfiles use HTTPS upstream URLs and MacPorts checksum verification. Vitte is pinned to a full upstream commit identifier; QBE is pinned to an upstream release archive. MacPorts verifies RMD160, SHA-256, and archive size before extracting either source.

The repository is currently consumed as a local Git checkout through a `file://` source marked `[nosync]`. It does not provide a signed remote MacPorts archive or a repository signing key. Do not add a remote source that bypasses MacPorts source-signature verification.

The GitHub Actions workflow requests only `contents: read`, pins its checkout and MacPorts setup actions by commit, and disables the setup action's cache. No deployment credential or signing secret is used.

## Reporting a vulnerability

Report security issues through the private vulnerability reporting feature on [GitHub](https://github.com/vitte-lang/macports-vitte/security/advisories/new). If that feature is unavailable, contact the Vitte maintainers through the contact method on [vitte-lang.org](https://vitte-lang.org/). Include affected versions, reproducible steps, and the impact. Do not publish private signing material or user data in a report.

Do not include credentials, signing keys, personal MacPorts configuration, or generated local archives in pull requests.
