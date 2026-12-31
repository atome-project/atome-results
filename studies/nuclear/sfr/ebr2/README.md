# EBR-II `SHRT-17` & `SHRT-45R` Study (`atome-results/studies/nuclear/sfr/ebr2`)

EBR-II Shutdown Heat Removal Tests (`SHRT-17` protected LOF and `SHRT-45R`
unprotected ULOF) benchmark study. Consumes
[`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s `atome-sdk`
with `features = ["sfr"]` and `atome_sdk::atome_th::{PlantLoopSolver, evaluate_core_mechanics}`.

Status: **active** (runnable study) — loads `core_map/ebr2_shrt.json`,
executes both `300 s` transients faster than real time with `< 1e-12` relative
energy balance error, verifies buoyancy-driven natural-circulation establishment,
and evaluates passive radial-flowering, bowing, and `CRDL` reactivity feedback.

| Path | Contents |
| :--- | :--- |
| `core_map/ebr2_shrt.json` | Canonical `EBR-II` `SHRT-17` & `SHRT-45R` loop and mechanics JSON |
| `model/` | Runnable `ebr2-model` crate (`cargo run -p ebr2-model`) |
| `results/` | Domain-named CPU verification & benchmark CSV/SVG artifacts |
| `report/main_ebr2.typ` | Standalone Typst report (`make docs-studies` → `export/main_ebr2.pdf`) |

Run `cargo test -p ebr2-model --locked`, `cargo run -p ebr2-model --locked`, or `make docs-studies` from the repository root (`1` unit test, `1` doc-test).
