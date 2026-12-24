# Superphénix 1 Study (`atome-results/studies/sfr/superphenix`)

919-assembly Superphénix `CMP` / `C1D` / `Nominal` commissioning study consuming
[`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s `atome-sdk` with
`features = ["sfr"]` (`atome_sdk::sfr::prelude::*`).

| Path | Contents |
| :--- | :--- |
| `core_map/` | Canonical `superphenix_919.json` core map |
| `model/` | Runnable Rust binary loading `superphenix_919.json` via `atome-sdk` (`sfr`) |
| `results/` | Domain-named CPU verification & benchmark CSV/SVG artifacts |
| `report/` | `ATOME-REPORT-01` Typst monograph (`main_results.typ`) |

Run `make check-spx-model` or `make docs-results` from the repository root.
