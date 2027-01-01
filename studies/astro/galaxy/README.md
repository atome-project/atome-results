# Multi-Population N-Body Galaxy Study (`atome-results/studies/astro/galaxy`)

Multi-population Z-up N-body galaxy dynamics and HDR splatting study consuming
[`atome-astro`](https://github.com/atome-project/atome-astro) (`atome_astro::galaxy`).

Status: **active** — models isolated multi-component spiral disks (SMBH, bulge,
exponential disk, spiral gas nebulae, dark-matter halo) and prograde two-galaxy
major mergers with symplectic kick-drift-kick (KDK) leapfrog, arena Barnes-Hut
octree (`SolverKind::Tree`), strict ascending direct-sum parity
(`SolverKind::Direct`, `0`-ULP vs. `galaxy_nbody.cu`), and Z-up HDR splatting.

| Path | Contents |
| :--- | :--- |
| `config/galaxy_nbody.json` | Canonical particle counts, softening, `dt`, `theta`, and seed |
| `model/` | Runnable `galaxy-nbody-model` crate (`cargo run -p galaxy-nbody-model`) |
| `results/nbody_renders/` | Z-up `spiral.png`, `merger.png`, `conservation_summary.csv`, `rotation_curve.csv`, and `manifest.txt` |
| `report/atome-study-galaxy.typ` | Standalone Typst report (`make docs-astro` → `export/atome-study-galaxy.pdf`) |

Run `cargo test -p galaxy-nbody-model --locked`,
`cargo run -p galaxy-nbody-model --locked`, or `make docs-astro` from the
repository root.
