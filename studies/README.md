# Studies — `atome-results`

All reactor and physics validation studies live under **`studies/<family>/<name>/`**.

The `<family>` directory mirrors [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) reactor-family feature gates (`sfr`, `pwr`, `msr`, `lfr`, …) and keeps the top level open to future non-nuclear physics families without cluttering the repository root.

---

## Standard Per-Study Layout

Each study directory follows the same structure:

| Subdirectory | Contents |
| :--- | :--- |
| `core_map/` | Canonical geometry, assembly-map, and benchmark parameter JSON files |
| `model/` | Runnable Rust workspace crate consuming `atome-sdk` with the matching family feature (`features = ["sfr"]`, `["pwr"]`, `["msr"]`) |
| `results/` | Domain-named CPU verification and benchmark CSV/SVG artifacts |
| `report/` | Standalone Typst report compiling to `export/main_<name>.pdf` (or `export/main_results.pdf` for Superphénix) with `0` warnings |

Result directories under `results/` are always named by **physics domain** (`kernel_closures/`, `core_scorecard/`, `nodal_cmfd/`, `subchannel_zoom/`, `bepu_synthetic/`, `bepu_jeff33/`, `pin_cutouts/`, `openmc_ce_validation/`, `fullcore_workflows/`) rather than internal development phases.

---

## Active & Planned Studies (`6` Runnable Workspace Crates)

| Study | Crate | `atome-sdk` Feature | Tests (unit / doc) | Typst PDF (`make docs`) | Scope |
| :--- | :--- | :--- | :---: | :--- | :--- |
| [`studies/sfr/superphenix/`](sfr/superphenix/README.md) | `superphenix-model` | `sfr` | `0 / 1` | `export/main_results.pdf` | 919-SA Superphénix `CMP`/`C1D`/`Nominal` startup, burnup, TH, BEPU & `ATOME-REPORT-01` |
| [`studies/sfr/astrid/`](sfr/astrid/README.md) | `astrid-model` | `sfr` | `2 / 2` | `export/main_astrid.pdf` | Low-void `ASTRID` `CFV` 37-SA core with upper sodium plenum & `APOLLO3` gates |
| [`studies/sfr/phenix/`](sfr/phenix/README.md) | `phenix-model` | `sfr` | `1 / 1` | `export/main_phenix.pdf` | Phénix `EOL` `IAEA-TECDOC-1703` `300 s` natural circulation & `ACLP` flowering |
| [`studies/sfr/ebr2/`](sfr/ebr2/README.md) | `ebr2-model` | `sfr` | `1 / 1` | `export/main_ebr2.pdf` | `EBR-II` `SHRT-17` (LOF) & `SHRT-45R` (ULOF) `300 s` transients & core mechanics |
| [`studies/pwr/vera/`](pwr/vera/README.md) | `vera-model` | `pwr` | `1 / 1` | `export/main_vera.pdf` | CASL `VERA` PWR `P1`–`P5` (`Xyz3dMesh`, `GET` ADF, critical boron, `W-3`, `.vtu`) |
| [`studies/msr/msre/`](msr/msre/README.md) | `msre-model` | `msr` | `1 / 1` | `export/main_msre.pdf` | ORNL `MSRE` `FLiBe` (`RzMesh`, circulating `beta_eff`, salt EOS & temp feedback) |
| `studies/lfr/` *(planned)* | — | `lfr` | — | — | Lead-cooled fast reactor benchmarks (`ALFRED` / `MYRRHA`) |

---

## Running All 6 Studies

From the repository root:

```bash
# Run all workspace unit tests (109 active), doc-tests (21), prototype tests (3), and all 6 study binaries
make test

# Compile Superphénix monograph + all 5 additional study PDFs (0 warnings)
make docs-results docs-studies
```
