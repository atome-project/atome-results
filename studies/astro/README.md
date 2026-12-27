# Astrophysics Studies — `atome-results/studies/astro/`

All computational astrophysics and general-relativistic radiative-transfer
studies live under **`studies/astro/`**, consuming
[`atome-astro`](https://github.com/atome-project/atome-astro) atop the verified
[`atome-mc`](https://github.com/atome-project/atome-mc) Monte Carlo substrate.

---

## Active Studies (`3` Runnable Workspace Crates)

| Study | Crate | Typst PDF (`make docs-astro`) | Scope |
| :--- | :--- | :--- | :--- |
| [`studies/astro/black_hole/schwarzschild/`](black_hole/schwarzschild/README.md) | `schwarzschild-bh-model` | `export/main_schwarzschild_bh.pdf` | Non-rotating Schwarzschild (`r_s = 2M`) 3D Woodcock RT, unclamped Planck + Lupton `asinh`, A100-80GB 18K True IMAX (`58B` rays) |
| [`studies/astro/black_hole/kerr/`](black_hole/kerr/README.md) | `kerr-bh-model` | `export/main_kerr_bh.pdf` | Rotating Kerr (`a* = 0.998`) outgoing Kerr–Schild Hamiltonian RK4, Bardeen D-shadow, covariant Planck + Lupton `asinh` |
| [`studies/astro/galaxy/`](galaxy/README.md) | `galaxy-nbody-model` | `export/main_galaxy.pdf` | Multi-population Z-up N-body spiral & major merger, KDK leapfrog, arena Barnes-Hut octree, `0`-ULP direct parity |

Large binaries (`112 MiB` 18K PNG, `4–6 MiB` 4K previews, and `41–45 MiB` MP4/GIF
orbits) are archived externally with SHA-256 digests recorded in
`black_hole/schwarzschild/results/a100_18k_imax/SHA256SUMS`.

## Running All 3 Studies

```bash
cargo run -p schwarzschild-bh-model --locked
cargo run -p kerr-bh-model --locked
cargo run -p galaxy-nbody-model --locked
make docs-astro
```
