# atome-results

**`atome-results`** holds all reactor studies, validation benchmarks, hardware scorecards, and Typst PDF reports for the **[Atome Project](https://github.com/atome-project)**.

It is organized with **one folder per reactor** (starting with `superphenix/`), keeping reactor geometries, heavy datasets, and reports cleanly separated from the `atome-core` solver and `atome-ndgen` data compiler.

---

## Key Rules

- **One folder per reactor:** Every reactor model has its own geometry, runner configuration, reference checks, and outputs.
- **Light Git history:** Large binary files (HDF5 bundles, OpenMC statepoints over 10 MB, compiled PDFs) are stored on GitHub Releases with SHA-256 checksums instead of inside Git commits.
- **Independent checks:** OpenMC runs are stored here strictly as an external Monte Carlo reference to verify `atome-core` results.

---

## Repository Layout

| Path | Contents |
| :--- | :--- |
| `superphenix/` | Superphénix 919-assembly model, outputs, and validation study (coming with M15) |
| `templates/` | Shared Typst report templates (coming with M15) |
| `doc/` | Overview, done milestones, roadmap, validation thresholds, and documentation license |
| `ci/` | Continuous integration workflows (coming with M15) |
| `scripts/` | Benchmark runners and release artifact downloaders (coming with M15) |
| `Makefile` | Common commands to run studies and compile reports |
| `CHANGELOG.md` | Version history and release map (`0.1.0` = M10 to `1.0.0` = M35) |
| `LICENSE` | MIT License for scripts and runner code |

---

## Documentation

- [**Overview (`doc/OVERVIEW.md`)**](doc/OVERVIEW.md) — Directory structure, reactor folder layout, and how `atome-results` connects to the rest of the organization.
- [**Done Milestones (`doc/DONE-MILESTONES.md`)**](doc/DONE-MILESTONES.md) — Validation suites and reports for `M0`–`M9` already implemented and verified.
- [**Roadmap (`doc/ROADMAP.md`)**](doc/ROADMAP.md) — Validation studies and multi-reactor benchmarks from M10 (`0.1.0`) to M35 (`1.0.0`).
- [**Validation Thresholds (`doc/ROADMAP-VALIDATION-THRESHOLDS.md`)**](doc/ROADMAP-VALIDATION-THRESHOLDS.md) — Exact comparison targets against experiments and OpenMC for each milestone.
- [**Changelog (`CHANGELOG.md`)**](CHANGELOG.md) — Release history and version map (`0.1.0` = M10 to `1.0.0` = M35).

---

## Other Repositories

- [**`.github`**](https://github.com/atome-project/.github) — Organization overview, purpose, disclaimer, and contribution guide.
- [**`atome-core`**](https://github.com/atome-project/atome-core) — Rust and CUDA reactor physics solver.
- [**`atome-ndgen`**](https://github.com/atome-project/atome-ndgen) — OxCaml nuclear data compiler.

---

## Licenses

- **Code and scripts:** MIT License ([`LICENSE`](LICENSE)).
- **Documentation, figures, reports, and non-code assets:** CC-BY 4.0 ([`doc/LICENSE`](doc/LICENSE)).
