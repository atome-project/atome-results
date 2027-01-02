# Superphénix 1 Study (`atome-results/studies/nuclear/sfr/superphenix`)

919-assembly Superphénix `CMP` / `C1D` / `Nominal` commissioning study consuming
[`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s `atome-sdk` with
`features = ["sfr"]` (`atome_sdk::sfr::prelude::*`).

Status: **verified** (`v0.2.0` flagship study) — loads the canonical 919-SA hexagonal
`CMP` map (`core_map/superphenix_919.json`), configures the 5-segment axial stack
(`lower_plenum`, `lower_blanket`, active `ic_mox`, `upper_blanket`, `upper_plenum`)
and 11-zone sodium orificing schedule via `superphenix-model`, and hosts the
`ATOME-REPORT-01 (v0.2.0 / snapshot report-superphenix-v0.2.0)` monograph (`33 pp.`) backed strictly by the SHA-256-verified
public Google Drive runs (`CPU` `10/10 PASS`, `GPU Blackwell G4` `16/16 PASS` in `33m 14s`).

- **Public Drive reproduction bundle:** https://drive.google.com/drive/folders/1JKvuJwnAOd1Zdfr8f2GEAUakV3whKthc (`MyDrive/atome/public/superphenix-multiphysics-report/`)
- **Immutable report snapshot:** `report-superphenix-v0.2.0` (frozen solvers: `atome-core@988a7a24`, `atome-nuclear@0f63afd7`, `atome-results@3adc2ce5`)

| Path | Contents |
| :--- | :--- |
| `core_map/` | Canonical `superphenix_919.json` (`CMP`), `superphenix_919_c1d.json`, and `superphenix_919_nominal.json` core maps |
| `model/` | Runnable `superphenix-model` crate (`cargo run -p superphenix-model`, `1` doc-test) |
| `results/v0.2.0/` | Curated `110` summary CSVs/SVGs read by `ATOME-REPORT-01` + `PROVENANCE.txt`/`SUMMARY.txt`/scoped `SHA256SUMS.txt` (`37` CPU + `77` GPU, `4.18 MB`); full `310`-file raw outputs stay on Drive |
| `results/` | Earlier domain-named CPU verification & benchmark CSV/SVG artifacts retained for sibling reports |
| `reproduce/` | Self-contained local & Colab scripts (`install_env.sh`, `run_cpu.sh`, `run_gpu.sh`, `*.ipynb`), `metadata.yml`, `REPRODUCE.md`, and `DRIVE_README.md` |
| `report/assets/` | Title-only display SVG derivative (`spx_nri_step_relaxation_labeled.svg`, leaving untouched raw Drive SVG intact, checksummed in `report/assets/SHA256SUMS.txt`) |
| `report/atome-study-superphenix.typ` | `ATOME-REPORT-01 (v0.2.0 / report-superphenix-v0.2.0)` Typst monograph (`make docs-superphenix` → `export/atome-study-superphenix.pdf`, `33 pp.`) |

From the repository root, run `make check-spx-model` (`cargo run -p superphenix-model --locked`), `cargo test -p superphenix-model --doc --locked`, or `make docs-superphenix`.
