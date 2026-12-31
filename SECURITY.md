# Security Policy (`atome-results`)

## Supported Versions

| Version | Status |
| :--- | :--- |
| `0.1.x` | Supported (active validation, runner & report fixes) |
| `< 0.1.0` | Unsupported |

## Reporting a Vulnerability

Please report security issues privately by emailing **contact@buzzybis.com**. Do **not** open a public GitHub issue or pull request for an unpatched vulnerability.

Include:
- Affected runner, study, script, or release asset.
- Minimal reproduction case or malformed input triggering the issue.
- Impact assessment (arbitrary file write, checksum bypass, crash/DoS on untrusted bundle/statepoint input, misleading provenance manifest, etc.).

We aim to acknowledge reports within **72 hours** and coordinate disclosure once a fix is verified.

## Security & Integrity Posture

- **Binary archive integrity:** Large archives (`> 10 MB`: HDF5 bundles, OpenMC statepoints, compiled PDFs) are hosted on GitHub Releases with published SHA-256 manifests and verified before consumption.
- **Strict Rust runner hygiene:** All `11` workspace crates (`runners/sfr-bench`, `7` nuclear study models under `studies/nuclear/`, and `3` astrophysics study models under `studies/astro/`) enforce strict workspace lints (`clippy -D warnings`, `RUSTDOCFLAGS="-D warnings"`), `cargo-deny`, `cargo-machete`, and 90-column SPDX/banner style checks in CI.
- **Out of scope:** Upstream vulnerabilities inside `OpenMC`, `NJOY2016`, `Typst`, or system `libhdf5`; regulatory nuclear safety-licensing qualification.