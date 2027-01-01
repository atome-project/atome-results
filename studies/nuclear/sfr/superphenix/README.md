# Superphénix 1 Study (`atome-results/studies/nuclear/sfr/superphenix`)

919-assembly Superphénix `CMP` / `C1D` / `Nominal` commissioning study consuming
[`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s `atome-sdk` with
`features = ["sfr"]` (`atome_sdk::sfr::prelude::*`).

Status: **active** (`v0.1.0` flagship study) — loads the canonical 919-SA hexagonal
`CMP` map (`core_map/superphenix_919.json`), configures the 5-segment axial stack
(`lower_plenum`, `lower_blanket`, active `ic_mox`, `upper_blanket`, `upper_plenum`)
and 11-zone sodium orificing schedule via `superphenix-model`, and hosts the full
domain-named CPU verification suite alongside `ATOME-REPORT-01`.

| Path | Contents |
| :--- | :--- |
| `core_map/` | Canonical `superphenix_919.json` (`CMP`), `superphenix_919_c1d.json`, and `superphenix_919_nominal.json` core maps |
| `model/` | Runnable `superphenix-model` crate (`cargo run -p superphenix-model`, `1` doc-test) |
| `results/` | Domain-named CPU verification & benchmark CSV/SVG artifacts |
| `report/atome-study-superphenix.typ` | `ATOME-REPORT-01` Typst monograph (`make docs-superphenix` → `export/atome-study-superphenix.pdf`) |

From the repository root, run `make check-spx-model` (`cargo run -p superphenix-model --locked`), `cargo test -p superphenix-model --doc --locked`, or `make docs-superphenix`.
