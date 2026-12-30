# Studies — `atome-results`

All physics validation studies are separated by domain under **`studies/nuclear/`** and **`studies/astro/`**.

- **`studies/nuclear/<family>/<name>/`** mirrors [`atome-nuclear`](https://github.com/atome-project/atome-nuclear) reactor-family feature gates (`sfr`, `pwr`, `msr`, `lfr`, …).
- **`studies/astro/<domain>/`** consumes [`atome-astro`](https://github.com/atome-project/atome-astro) atop [`atome-mc`](https://github.com/atome-project/atome-mc) for general-relativistic radiative transfer and N-body galaxy dynamics; see [`studies/astro/README.md`](astro/README.md).

---

## Standard Per-Study Layout

| Subdirectory | Contents |
| :--- | :--- |
| `core_map/` or `config/` | Canonical geometry, assembly-map, or physics parameter JSON files |
| `model/` | Runnable Rust workspace crate consuming `atome-sdk` (nuclear) or `atome-astro` (astro) |
| `results/` | Domain-named verification, benchmark, and preview CSV/SVG/PNG/manifest artifacts |
| `report/` | Standalone Typst report compiling into `export/*.pdf` with `0` warnings |

Result directories under `results/` are always named by **physics domain** rather than internal development phases.

---

## Nuclear Studies (`studies/nuclear/` — `7` Runnable Workspace Crates)

| Study | Crate | `atome-sdk` Feature | Typst PDF (`make docs`) | Scope |
| :--- | :--- | :--- | :--- | :--- |
| [`studies/nuclear/sfr/superphenix/`](nuclear/sfr/superphenix/README.md) | `superphenix-model` | `sfr` | `export/main_superphenix.pdf` | 919-SA Superphénix `CMP`/`C1D`/`Nominal` startup, burnup, TH, BEPU & `ATOME-REPORT-01` |
| [`studies/nuclear/sfr/astrid/`](nuclear/sfr/astrid/README.md) | `astrid-model` | `sfr` | `export/main_astrid.pdf` | Low-void `ASTRID` `CFV` 37-SA core with upper sodium plenum & `APOLLO3` gates |
| [`studies/nuclear/sfr/phenix/`](nuclear/sfr/phenix/README.md) | `phenix-model` | `sfr` | `export/main_phenix.pdf` | Phénix `EOL` `IAEA-TECDOC-1703` `300 s` natural circulation & `ACLP` flowering |
| [`studies/nuclear/sfr/ebr2/`](nuclear/sfr/ebr2/README.md) | `ebr2-model` | `sfr` | `export/main_ebr2.pdf` | `EBR-II` `SHRT-17` (LOF) & `SHRT-45R` (ULOF) `300 s` transients & core mechanics |
| [`studies/nuclear/pwr/beavrs/`](nuclear/pwr/beavrs/README.md) | `beavrs-model` | `pwr` | — | MIT `BEAVRS` HZP Cycle 1 193-FA PWR benchmark model |
| [`studies/nuclear/pwr/vera/`](nuclear/pwr/vera/README.md) | `vera-model` | `pwr` | `export/main_vera.pdf` | CASL `VERA` PWR `P1`–`P5` (`Xyz3dMesh`, `GET` ADF, critical boron, `W-3`, `.vtu`) |
| [`studies/nuclear/msr/msre/`](nuclear/msr/msre/README.md) | `msre-model` | `msr` | `export/main_msre.pdf` | ORNL `MSRE` `FLiBe` (`RzMesh`, circulating `beta_eff`, salt EOS & temp feedback) |
| `studies/nuclear/lfr/` *(planned)* | — | `lfr` | — | Lead-cooled fast reactor benchmarks (`ALFRED` / `MYRRHA`) |

---

## Astrophysics Studies (`studies/astro/` — `4` Runnable Workspace Crates)

| Study | Crate | Dependency | Typst PDF (`make docs-astro`) | Scope |
| :--- | :--- | :--- | :--- | :--- |
| [`studies/astro/black_hole/schwarzschild/`](astro/black_hole/schwarzschild/README.md) | `schwarzschild-bh-model` | `atome-astro` | `export/main_schwarzschild_bh.pdf` | Non-rotating Schwarzschild (`r_s = 2M`) 3D Woodcock RT, Bardeen contour oracle, unclamped Planck + Lupton `asinh`, A100 18K True IMAX |
| [`studies/astro/black_hole/kerr/`](astro/black_hole/kerr/README.md) | `kerr-bh-model` | `atome-astro` | `export/main_kerr_bh.pdf` | Rotating Kerr (`a* = 0.998`) outgoing Kerr–Schild Hamiltonian RK4, 4-spin Bardeen & EHT Gold 2020 oracles |
| [`studies/astro/galaxy/`](astro/galaxy/README.md) | `galaxy-nbody-model` | `atome-astro` | `export/main_galaxy.pdf` | Z-up multi-population N-body spiral & major merger, Sod/Sedov convergence, quadrupole CDF, CCM89/Pascucci dust RT |
| [`studies/astro/stars/`](astro/stars/README.md) | `stars-model` | `atome-astro` | `export/main_stars.pdf` | Track E TOV (4 EOS), NICER GL-32 self-lensing, Neckel & Labs 5-band 1D LTE RT, Nomoto `W7`, CRAM-16 vs. Bateman |

---

## Running All Studies

From the repository root:

```bash
# Run all workspace unit/doc/prototype tests and all study binaries
make test

# Compile all 13 Typst PDFs (0 warnings)
make docs
```
