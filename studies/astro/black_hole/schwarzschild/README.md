# Schwarzschild Black Hole Study (`atome-results/studies/astro/black_hole/schwarzschild`)

Non-rotating Schwarzschild black hole (`r_s = 2M`) 3D relativistic Woodcock
radiative-transfer study consuming
[`atome-astro`](https://github.com/atome-project/atome-astro) (`atome_astro::render`,
`atome_astro::medium`, `atome_astro::ppm`).

Status: **active** — models a 3D Novikov-Thorne turbulent accretion disk plus
optically thin hot corona with provably conservative analytic majorants,
unclamped Liouville-invariant Planck blackbody emission, Lupton `asinh` tone
mapping, `0`-ULP CPU ↔ CUDA C++20 `grrt_woodcock.cu` parity, and the live
A100-SXM4-80GB True IMAX 18K (`18000x12588`, `256 spp`) benchmark.

| Path | Contents |
| :--- | :--- |
| `config/schwarzschild_bh.json` | Canonical metric, disk/corona, camera, and parity config |
| `model/` | Runnable `schwarzschild-bh-model` crate (`cargo run -p schwarzschild-bh-model`) |
| `results/a100_18k_imax/` | Live A100-SXM4-80GB `run_meta.csv`, `SHA256SUMS`, and `parity_triptych.png` |
| `results/planck_render/` | v5 unclamped Planck + Lupton `asinh` preview PNG, `manifest.txt`, and `parity_summary.csv` |
| `report/atome-study-schwarzschild-bh.typ` | Standalone Typst report (`make docs-astro` → `export/atome-study-schwarzschild-bh.pdf`) |

Run `cargo test -p schwarzschild-bh-model --locked`,
`cargo run -p schwarzschild-bh-model --locked`, or `make docs-astro` from the
repository root.
