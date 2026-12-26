# Architecture Guide — `atome-results`

Visual walkthrough of the multi-repo study and report pipeline, the dual-oracle & `NJOY`-free parity workflow, and CI / release artifact hygiene. For campaign details and upcoming studies, see [`CAMPAIGN-SPEC.md`](CAMPAIGN-SPEC.md), [`TODO.md`](TODO.md), [`ROADMAP.md`](ROADMAP.md), and [`ROADMAP-VALIDATION-THRESHOLDS.md`](ROADMAP-VALIDATION-THRESHOLDS.md).

---

## 1. Multi-Repo Study & Report Pipeline

<div align="center">

```mermaid
flowchart TD
    CORE["atome-core (kernel, mesh, uq, viz)"]
    NUC["atome-nuclear (solvers, sfr/pwr/msr, atome-cuda, atome-sdk)"]
    NDG["atome-ndgen (OxCaml SHA-256 HDF5 bundles)"]
    RUN["7-crate workspace: runners/sfr-bench + 6 reactor study models"]
    DATA["Domain-named CSV/SVG/VTU results (core_scorecard, nodal_cmfd, openmc_ce_validation)"]
    TYP["9 Typst PDFs (Superphenix, Benchmarks, Guide, 5 studies, Multi-Library GLLS)"]
    EXP["export/*.pdf (0 warnings) + GitHub Releases (>10 MB archives, SHA-256)"]

    CORE --> NUC
    NUC --> RUN
    NDG --> RUN
    RUN --> DATA
    DATA --> TYP
    TYP --> EXP
```

</div>

---

## 2. Dual-Oracle Validation & `NJOY`-Free Parity Flow

<div align="center">

```mermaid
flowchart TD
    DET["atome-nuclear deterministic solvers (atome-sdk)"]
    NDGN["atome-ndgen native bundles (--no-njoy, zero Fortran)"]
    NJOY["NJOY2016 bundles (legacy parity anchor)"]
    OM["OpenMC CE 0.15.3 (external oracle)"]
    MC["atome-mc CE Monte Carlo (CSV/file boundary)"]
    ICS["ICSBEP & commissioning experiments (permanent anchor)"]
    PAR["scripts/check_njoy_free_parity.sh (<10 pcm gate)"]
    DASH["atome-sfr-bench oracle-dashboard (2-sigma, N>=3 releases)"]
    PROM["Per-domain --oracle promotion (openmc | atome-mc | dual)"]

    NDGN --> PAR
    NJOY --> PAR
    PAR --> DASH
    DET --> DASH
    OM --> DASH
    MC --> DASH
    ICS --> DASH
    DASH --> PROM
```

</div>

---

## 3. CI Jobs & Release Artifact Hygiene

<div align="center">

```mermaid
flowchart TD
    PUSH["PR / Push"]
    J1["typst-reports (ubuntu): make docs (9 standalone PDFs, 0 warnings)"]
    J2["rust-check (ubuntu + macos): fmt-check, clippy, cuda-check, test (7 crates), scorecard"]
    J3["hygiene (ubuntu): shellcheck, cargo-deny, cargo-machete"]
    J4["msrv (ubuntu): Rust 1.89.0 workspace check"]
    GATE["ci-gate (single required status check)"]
    REL["GitHub Releases: bundle.h5, statepoints, PDFs >10 MB + SHA-256"]

    PUSH --> J1
    PUSH --> J2
    PUSH --> J3
    PUSH --> J4
    J1 --> GATE
    J2 --> GATE
    J3 --> GATE
    J4 --> GATE
    GATE --> REL
```

</div>
