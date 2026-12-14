# Overview — `atome-results`

**`atome-results`** hosts reactor studies, validation suites, hardware scorecards, and Typst reports for [`atome-project`](https://github.com/atome-project). This overview reflects the current state of the repository and will be updated as reactor folders, templates, and reports are migrated and added.

---

## Directory Structure

```text
.
├── CHANGELOG.md                          # Release history and version map (0.1.0 to 1.0.0)
├── LICENSE                               # MIT License (scripts and runner code)
├── Makefile                              # Commands to run studies and build PDF reports (placeholder)
├── README.md                             # Repository introduction and quick links
├── ci/                                   # Continuous integration workflows (placeholder)
├── doc/                                  # Repository documentation
│   ├── DONE-MILESTONES.md                # Completed validation milestones (M0–M9)
│   ├── LICENSE                           # CC-BY 4.0 License (documentation)
│   ├── OVERVIEW.md                       # This directory and component overview
│   ├── ROADMAP-VALIDATION-THRESHOLDS.md  # Concrete numeric pass/fail targets (M10–M35)
│   └── ROADMAP.md                        # Upcoming validation milestones (M10–M35)
├── scripts/                              # Study runners and release artifact downloaders (placeholder)
├── superphenix/                          # Superphénix 919-assembly reactor study (placeholder)
└── templates/                            # Shared Typst report templates (placeholder)
```

---

## Overview of the Repository

- **`superphenix/`** — Placeholder reactor folder for the 919-assembly Superphénix commissioning study (`CMP`, `C1D`, and `Nominal` maps, runner model, OpenMC references, outputs, and `ATOME-REPORT-01` report).
- **`templates/`** — Placeholder directory for shared Typst report layouts, notation macros, and bibliography styling.
- **`doc/`** — Holds the repository documentation and the `CC-BY 4.0` documentation license (`DONE-MILESTONES.md`, `OVERVIEW.md`, `ROADMAP.md`, `ROADMAP-VALIDATION-THRESHOLDS.md`, and `LICENSE`).
- **`ci/`** — Placeholder directory for continuous integration workflows to verify benchmark scorecards and compile Typst PDFs.
- **`scripts/`** — Placeholder directory for benchmark orchestration scripts and GitHub Release artifact downloaders.
- **`Makefile`** — Root command entry point (currently a placeholder for study and PDF report targets).
- **`CHANGELOG.md`** — Version history and shared milestone-to-version map (`0.1.0` = `M10` to `1.0.0` = `M35`).
- **`LICENSE` & `README.md`** — Repository MIT script license and landing overview page.

---

## How It Connects

`atome-results` is the final consumer combining data from `atome-ndgen` and physics from `atome-core`:

```text
atome-ndgen (HDF5 bundle) + atome-core (atome-sdk) ──▶ atome-results (Reactor studies + OpenMC reference) ──▶ CSV/SVG outputs & Typst PDFs
```

- **Dependencies:** Each reactor folder pins exact tagged versions of [`atome-ndgen`](https://github.com/atome-project/atome-ndgen) bundles and [`atome-core`](https://github.com/atome-project/atome-core) (`atome-sdk`).
- **Verification:** Deterministic results are compared directly against experimental measurements and external **OpenMC** Monte Carlo references inside each reactor directory.
- **Outputs:** Checked-in CSV/SVG summaries and release-published Typst PDF reports (large binaries `> 10 MB` live on GitHub Releases with SHA-256 checksums).
