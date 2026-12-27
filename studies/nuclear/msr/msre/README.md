# ORNL `MSRE` Study (`atome-results/studies/nuclear/msr/msre`)

ORNL Molten-Salt Reactor Experiment (`MSRE`) graphite-moderated `FLiBe` study.
Consumes [`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s
`atome-sdk` with `default-features = false, features = ["msr"]`.

Status: **active** (runnable study) — loads `core_map/msre_core.json`,
builds an axisymmetric `RzMesh` `MsrCoreSpec` (`SaltComposition::Flibe`),
quantifies 6-group `U-235` circulating-precursor `beta_eff` loss
(`tau_core = 8.46 s`, `tau_loop = 16.73 s`), verifies negative fuel-salt
temperature feedback, and checks freezing, boiling, and Hastelloy-N vessel
margins via `SaltEos::flibe()` and `evaluate_msr_safety_margins`.

| Path | Contents |
| :--- | :--- |
| `core_map/msre_core.json` | Canonical `MSRE` `FLiBe` geometry, drift & safety parameters |
| `model/` | Runnable `msre-model` crate (`cargo run -p msre-model`) |
| `results/` | Domain-named CPU verification & benchmark CSV/SVG artifacts |
| `report/main_msre.typ` | Standalone Typst report (`make docs-studies` → `export/main_msre.pdf`) |

Run `cargo test -p msre-model --locked`, `cargo run -p msre-model --locked`, or `make docs-studies` from the repository root (`1` unit test, `1` doc-test).
