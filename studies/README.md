# Studies — `atome-results`

All reactor and physics validation studies live under **`studies/<family>/<name>/`**.

The `<family>` directory mirrors [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) reactor-family feature gates (`sfr`, `pwr`, `msr`, `lfr`, …) and keeps the top level open to future non-nuclear physics families without cluttering the repository root.

---

## Standard Per-Study Layout

Each study directory follows the same structure:

| Subdirectory | Contents |
| :--- | :--- |
| `core_map/` | Canonical geometry and assembly-map JSON files |
| `model/` | Runnable Rust model crate consuming `atome-sdk` (with the matching family feature, e.g., `features = ["sfr"]`) |
| `results/` | Domain-named CPU verification and benchmark CSV/SVG artifacts |
| `report/` | Standalone Typst monograph (`main_results.typ` → `export/`) |

Result directories under `results/` are always named by **physics domain** (`core_scorecard/`, `nodal_cmfd/`, `subchannel_zoom/`, `bepu_synthetic/`, `bepu_jeff33/`, `pin_cutouts/`, `openmc_ce_validation/`, `fullcore_workflows/`) rather than internal milestone numbers.

---

## Active & Planned Studies

| Path | Family | Status | Description |
| :--- | :--- | :--- | :--- |
| [`studies/sfr/superphenix/`](sfr/superphenix/README.md) | `sfr` | Active (`v0.1.0`) | 919-assembly Superphénix `CMP` / `C1D` / `Nominal` commissioning study & `ATOME-REPORT-01` |
| `studies/sfr/phenix/` | `sfr` | Planned | Phénix `ACLP` flowering & end-of-life validation study |
| `studies/sfr/astrid/` | `sfr` | Planned (`M20`) | Low-void `ASTRID` `CFV` axially heterogeneous core |
| `studies/sfr/ebr2/` | `sfr` | Planned (`M30`) | `EBR-II` `SHRT-17` / `SHRT-45R` loss-of-flow tests |
| `studies/pwr/vera/` | `pwr` | Planned (`M20`) | CASL `VERA` PWR progression benchmarks 1–5 |
| `studies/msr/msre/` | `msr` | Planned (`M20`) | Molten-Salt Reactor Experiment benchmark |
| `studies/lfr/` | `lfr` | Planned (`M20`) | Lead-cooled fast reactor benchmarks (`ALFRED` / `MYRRHA`) |
