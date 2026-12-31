# ASTRID `CFV` Study (`atome-results/studies/nuclear/sfr/astrid`)

Low-void ASTRID `CFV` axially heterogeneous sodium core (upper sodium plenum)
study. Consumes
[`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s `atome-sdk`
with `features = ["sfr"]` (`atome_sdk::sfr::prelude::*`).

Status: **active** (runnable study) — loads a `C3`-symmetric 3-ring
`37`-subassembly core map (`core_map/astrid_cfv.json`), builds a 4-segment
`AxialStackSpec::from_segments` stack (`lower_blanket` + compact active fissile
core + `na_plenum` + `upper_shield`), runs nominal / sodium-plenum-voided /
Doppler-heated / `CSD`-inserted eigenvalue solves via `SfrPipeline`, checks
oxide-SFR safety margins, and encodes `APOLLO3` / Faure (2019) validation gates:
`<= 32 / 15 pcm` nominal/voided, void worth `<= 47 pcm` (`<= 2.6%`), rod worth
`<= 1.8%`, Doppler `<= 3% / 4%`, fissile mean `<= 0.6%`.

| Path | Contents |
| :--- | :--- |
| `core_map/astrid_cfv.json` | 3-ring compact `CFV` hexagonal core map (`37` SAs, pitch `17.5 cm`) |
| `model/` | Runnable `astrid-model` crate (`cargo run -p astrid-model`) |
| `results/` | Domain-named CPU verification & benchmark CSV/SVG artifacts |
| `report/main_astrid.typ` | Standalone Typst report (`make docs-studies` → `export/main_astrid.pdf`) |

Run `cargo test -p astrid-model --locked`, `cargo run -p astrid-model --locked`, or `make docs-studies` from the repository root (`2` unit tests, `2` doc-tests).
