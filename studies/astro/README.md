# Astrophysics Studies — `atome-results/studies/astro/`

All computational astrophysics and general-relativistic radiative-transfer
studies live under **`studies/astro/`**, consuming
[`atome-astro`](https://github.com/atome-project/atome-astro) atop the verified
[`atome-mc`](https://github.com/atome-project/atome-mc) Monte Carlo substrate.

---

## Active Studies (`4` Runnable Workspace Crates)

| Study | Crate | Typst PDF (`make docs-astro`) | Scope |
| :--- | :--- | :--- | :--- |
| [`studies/astro/black_hole/schwarzschild/`](black_hole/schwarzschild/README.md) | `schwarzschild-bh-model` | `export/atome-study-schwarzschild-bh.pdf` | Non-rotating Schwarzschild (`r_s = 2M`) 3D Woodcock RT, Bardeen contour oracle, unclamped Planck + Lupton `asinh`, A100-80GB 18K True IMAX (`58B` rays) |
| [`studies/astro/black_hole/kerr/`](black_hole/kerr/README.md) | `kerr-bh-model` | `export/atome-study-kerr-bh.pdf` | Rotating Kerr (`a* = 0.998`) outgoing Kerr–Schild Hamiltonian RK4, 4-spin Bardeen oracle, EHT Gold 2020 `86/230/345 GHz`, covariant Planck + Lupton `asinh` |
| [`studies/astro/galaxy/`](galaxy/README.md) | `galaxy-nbody-model` | `export/atome-study-galaxy.pdf` | Multi-population Z-up N-body spiral & major merger, Sod/Sedov convergence, quadrupole CDF, CCM89/Pascucci optical/NIR dust RT |
| [`studies/astro/stars/`](stars/README.md) | `stars-model` | `export/atome-study-stars.pdf` | Track E Read (2009) 4-EOS TOV, NICER GL-32 self-lensing, Neckel & Labs 5-band 1D LTE RT, Nomoto `W7` + Arnett, CRAM-16 vs. Bateman |

Large binaries (`112 MiB` 18K PNG, `4–6 MiB` 4K previews, and `41–45 MiB` MP4/GIF
orbits) are archived externally with SHA-256 digests recorded in
`black_hole/schwarzschild/results/a100_18k_imax/SHA256SUMS`.

## Running All 4 Studies

```bash
cargo run -p schwarzschild-bh-model --locked
cargo run -p kerr-bh-model --locked
cargo run -p galaxy-nbody-model --locked
cargo run -p stars-model --locked
make docs-astro
```
