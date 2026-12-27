# CASL `VERA` PWR Study (`atome-results/studies/nuclear/pwr/vera`)

CASL `VERA` PWR progression benchmarks `P1`--`P5`. Consumes
[`atome-nuclear`](https://github.com/atome-project/atome-nuclear)'s `atome-sdk`
with `default-features = false, features = ["pwr"]`.

Status: **active** (runnable study) — loads `core_map/vera_p1_p5.json`,
builds a 3D Cartesian `Xyz3dMesh` (`3 × 3 × 4` cluster) with `GET`
`FaceAdfTable` discontinuity factors and thermal upscatter, solves forward and
discrete adjoint eigenvalues, performs critical soluble-boron search via
`PwrPipeline`, checks `IAPWS-IF97` `WaterEos` and `W-3` DNBR margins, and
exports `VTK_HEXAHEDRON` (`.vtu`) fields via `atome_viz::vtk::write_vtu`.

| Path | Contents |
| :--- | :--- |
| `core_map/vera_p1_p5.json` | Canonical `VERA` `P1`--`P5` geometry, boron & limit parameters |
| `model/` | Runnable `vera-model` crate (`cargo run -p vera-model`) |
| `results/` | Domain-named CPU verification & benchmark CSV/SVG artifacts |
| `report/main_vera.typ` | Standalone Typst report (`make docs-studies` → `export/main_vera.pdf`) |

Run `cargo test -p vera-model --locked`, `cargo run -p vera-model --locked`, or `make docs-studies` from the repository root (`1` unit test incl. VTU export, `1` doc-test).
