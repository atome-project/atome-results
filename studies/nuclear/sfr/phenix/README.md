# Phénix `EOL` Study (`atome-results/studies/nuclear/sfr/phenix`)

Phénix end-of-life (`EOL`) `IAEA-TECDOC-1703` natural-circulation and `ACLP`
flowering validation study. Consumes
[`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s `atome-sdk`
with `features = ["sfr"]` and `atome_sdk::atome_th::{PlantLoopSolver, evaluate_core_mechanics}`.

Status: **active** (runnable study) — validates `core_map/phenix_eol.json`
(`37`-SA hexagonal core map plus natural-circulation and `ACLP` parameters),
integrates a `300 s` coastdown transient with `< 1e-12` relative energy balance
error, and evaluates `ACLP` flowering, bowing, and `CRDL` differential expansion
reactivity feedback.

| Path | Contents |
| :--- | :--- |
| `core_map/phenix_eol.json` | 37-SA Phénix `EOL` core map + `IAEA-TECDOC-1703` & `ACLP` parameters |
| `model/` | Runnable `phenix-model` crate (`cargo run -p phenix-model`) |
| `results/` | Domain-named CPU verification & benchmark CSV/SVG artifacts |
| `report/main_phenix.typ` | Standalone Typst report (`make docs-studies` → `export/main_phenix.pdf`) |

Run `cargo test -p phenix-model --locked`, `cargo run -p phenix-model --locked`, or `make docs-studies` from the repository root (`1` unit test, `1` doc-test).
