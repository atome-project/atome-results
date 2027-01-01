# Rotating Kerr Black Hole Study (`atome-results/studies/astro/black_hole/kerr`)

Rotating Kerr black hole (`M = 1`, `a* = 0.998`) study in horizon-penetrating
outgoing Kerr–Schild coordinates consuming
[`atome-astro`](https://github.com/atome-project/atome-astro) (`atome_astro::kerr`,
`atome_astro::ppm`).

Status: **active** — integrates exact 6D Hamiltonian null geodesics with RK4,
verifies Bardeen (1973) equatorial D-shadow edges (`-2.12 M .. +7.06 M` at
`a* = 0.998`) and the symmetric `a* = 0` Schwarzschild limit, applies exact
covariant Doppler/redshift into unclamped Planck blackbody emission with Lupton
`asinh` tone mapping, and verifies `0`-ULP CPU ↔ CUDA C++20 `grrt_kerr.cu` parity.

| Path | Contents |
| :--- | :--- |
| `config/kerr_bh.json` | Canonical mass, spin, disk/corona, camera, and parity config |
| `model/` | Runnable `kerr-bh-model` crate (`cargo run -p kerr-bh-model`) |
| `results/kerr_a998_planck/` | v5 `a* = 0.998` preview PNG, `bardeen_shadow.csv`, `parity_summary.csv`, and `manifest.txt` |
| `report/atome-study-kerr-bh.typ` | Standalone Typst report (`make docs-astro` → `export/atome-study-kerr-bh.pdf`) |

Run `cargo test -p kerr-bh-model --locked`,
`cargo run -p kerr-bh-model --locked`, or `make docs-astro` from the repository
root.
