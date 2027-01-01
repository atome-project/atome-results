#import "../../../../templates/common/template.typ": *

#let cons-rows = csv("../results/nbody_renders/conservation_summary.csv")
#let rc-rows = csv("../results/nbody_renders/rotation_curve.csv")
#let sod-rows = csv("../results/nbody_renders/oracle_sod_convergence.csv")
#let sed-rows = csv("../results/nbody_renders/oracle_sedov_convergence.csv")
#let grav-rows = csv("../results/nbody_renders/oracle_gravity_cdf.csv")
#let dust-rows = csv("../results/nbody_renders/oracle_dust_pascucci.csv")

#show: spec-doc.with(
  title: [Multi-Population N-Body Galaxy Dynamics Study],
  subtitle: [Symplectic KDK Leapfrog, Arena Barnes--Hut Octree & Z-up HDR Splatting],
  doc-id: "ATOME-STUDY-GALAXY",
  short-title: "Galaxy N-Body Study",
  version: "v0.2",
  authors: ("atome-project",),
  date: "2026-12-30",
  abstract: [
    This report documents the N-body galaxy dynamics study in `studies/astro/galaxy/`. Consuming `atome-astro::galaxy`, the model evolves multi-component galaxies (SMBH, bulge, exponential disk, spiral star-forming gas nebulae, and dark-matter halo) using symplectic kick-drift-kick (KDK) leapfrog integration paired with either exact strict-ascending direct summation (`0`-ULP vs. `galaxy_nbody.cu`) or an arena-backed Barnes--Hut octree (`SolverKind::Tree`). Outputs include Z-up HDR splatted renders of an isolated spiral disk and a two-galaxy major merger alongside canonical conservation and rotation-curve diagnostics.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Z-up Multi-Population Galaxy Renders

Initial conditions allocate disjoint counter streams via `atome-mc-kernel`'s `StreamAllocator` and `SplitMix64`. Galactic disks lie in the `XY` plane with a Z-up orbital camera matching the simulation frame, balanced population surface-brightness scaling across particle counts, and additive Gaussian/Airy-core HDR splatting with 5-octave pyramid bloom.

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 12pt,
    image("../results/nbody_renders/spiral.png", width: 100%),
    image("../results/nbody_renders/merger.png", width: 100%),
  ),
  caption: [Z-up HDR galaxy renders (`480x360`, `4096` particles, `120` KDK steps, `--bloom`): left, isolated spiral disk (`sha256=565c7d36...`); right, prograde two-galaxy major merger with tidal tails (`sha256=5a74d614...`).],
) <fig:galaxy-renders>

= Energy Conservation & Parity Diagnostics

#figure(
  kind: table,
  table(
    columns: (1.2fr, 0.6fr, 0.5fr, 0.5fr, 0.9fr, 0.7fr, 0.8fr, 1.3fr),
    align: (left, center, right, right, right, right, right, left),
    table.header([*Scenario*], [*Solver*], [*$N$*], [*Steps*], [*$Delta E \/ |E_0|$*], [*Virial*], [*$|Delta P|$*], [*energy_bits*]),
    ..cons-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(6)),
      raw(r.at(7)),
      raw(r.at(8)),
      raw(r.at(9)),
    )).flatten(),
  ),
  caption: [Canonical two-pass reduced energy, virial ratio ($2K \/ |W|$), and linear momentum generated live by `galaxy-nbody-model --emit-csvs`. The `64`-particle direct-sum parity cluster matches CUDA C++20 `galaxy_nbody.cu` at `0` ULP.],
) <tab:galaxy-cons>

= Isolated Spiral Rotation Curve

#figure(
  kind: table,
  table(
    columns: (1fr, 1fr, 1fr),
    align: (right, right, right),
    table.header([*Radius $r_"mid"$*], [*Mean $v_"circ"$*], [*Particles*]),
    ..rc-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
    )).flatten(),
  ),
  caption: [Azimuthally averaged circular velocity profile of the evolved `4096`-particle isolated spiral disk (`r_max = 15.0`, `12` radial bins).],
) <tab:galaxy-rc>

= Quantitative External Oracles (Hydro, Gravity CDF \& Dust RT)

#figure(
  kind: table,
  table(
    columns: (0.5fr, 0.5fr, 0.7fr, 0.9fr, 0.9fr, 0.9fr, 0.9fr, 0.6fr),
    align: (right, right, right, right, right, right, right, center),
    table.header([*$m$*], [*$t_x$*], [*$N$*], [*$L_1(rho)$*], [*$L_2(rho)$*], [*$L_1(P)$*], [*$L_1(v)$*], [*Pass*]),
    ..sod-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(5)),
      raw(r.at(6)),
      raw(r.at(7)),
      raw(r.at(9)),
      raw(r.at(10)),
    )).flatten(),
  ),
  caption: [3D periodic Sod shock tube convergence sweep vs. exact Toro Riemann solution (`L1_rho` order `1.281`, finest `< 2.5%`).],
) <tab:galaxy-sod>

#figure(
  kind: table,
  table(
    columns: (0.6fr, 0.7fr, 0.8fr, 0.8fr, 0.8fr, 0.8fr, 0.8fr, 0.8fr, 0.6fr),
    align: (right, right, right, right, right, right, right, right, center),
    table.header([*Side*], [*$N$*], [*$R_1$*], [*$R_"1,ex"$*], [*$R_2$*], [*$R_"2,ex"$*], [*Exp*], [*$L_1(rho)$*], [*Pass*]),
    ..sed-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
      raw(r.at(8)),
      raw(r.at(11)),
    )).flatten(),
  ),
  caption: [3D periodic Sedov--Taylor convergence sweep vs. exact self-similar Landau \& Lifshitz §106 / Kamm \& Timmes (2007) solution.],
) <tab:galaxy-sedov>

#figure(
  kind: table,
  table(
    columns: (1.2fr, 0.6fr, 0.9fr, 0.9fr, 0.9fr, 0.9fr, 0.9fr),
    align: (left, right, right, right, right, right, right),
    table.header([*Solver*], [*$theta$*], [*p50*], [*p90*], [*p95*], [*p99*], [*RMS*]),
    ..grav-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
      raw(r.at(8)),
    )).flatten(),
  ),
  caption: [Plummer sphere ($N = 1024$) relative force-error CDF comparing `FlatLbvH` monopole and `CompactQuadLbvh` quadrupole against exact direct $O(N^2)$ summation.],
) <tab:galaxy-grav>

#figure(
  kind: table,
  table(
    columns: (0.8fr, 0.8fr, 0.9fr, 0.9fr, 0.8fr, 0.8fr, 0.9fr),
    align: (right, right, right, right, right, right, right),
    table.header([*$tau_"mid"$*], [*$i$ (deg)*], [*$tau_"an"$*], [*$tau_"grid"$*], [*$T_"an"$*], [*$T_"MC"$*], [*$|Delta T|$*]),
    ..dust-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(7)),
    )).flatten(),
  ),
  caption: [Pascucci et al. (2004) flared-disk dust RT benchmark with exact Cardelli (1989) optical/NIR extinction and Woodcock Monte Carlo transmission (note: thermal MIR/FIR dust re-emission is outside `volrt` scope).],
) <tab:galaxy-dust>

= Cosmological Extensions & L4 (`sm_89`) GPU Certification

Beyond the particle-splatted renders above, `atome-astro-galaxy` includes 3D brick-skipped volumetric dust radiative transfer (`volrt`, `Cardelli 1989` $R_V = 3.1$ extinction), elliptical cored-SIS cluster strong gravitational lensing (four perturbing member subhalos generating tangential Einstein arcs), AGN biconical ionization cones / Doppler jets / starburst H-$alpha$ superwinds, and a deterministic Hubble/JWST extragalactic deep-field sky (`extragalactic_deep_field_sky_rgb`, distant elliptical/spiral galaxies on a 6-face cubemap). All `10/10` `atome-astro` CUDA kernels pass NVIDIA L4 (`sm_89`) 5-stage certification (`0 B` spills, 4-tool `compute-sanitizer` CLEAN, `11/11` oracles PASS; `benchmarks/results_gpu/l4/astro/cert_summary.csv`). In Pass 2 (`microbench_v020`), `karras_build` (`n=4096`) improved `2.61x` (`1.022 ms`), `lbvh_gravity` (`n=16384`) `1.67x` (`8.131 ms`), and `sph_coupled` (`n=2048`) `1.64x` (`4.442 ms`).

= Reproducibility

```zsh
cargo test -p galaxy-nbody-model --locked
cargo run -p galaxy-nbody-model --locked
cargo run -p galaxy-nbody-model --locked -- --emit-csvs studies/astro/galaxy/results/nbody_renders
cargo run --release -p galaxy-nbody-model --locked -- --emit-oracles studies/astro/galaxy/results/nbody_renders
typst compile --root . studies/astro/galaxy/report/atome-study-galaxy.typ export/atome-study-galaxy.pdf
```
