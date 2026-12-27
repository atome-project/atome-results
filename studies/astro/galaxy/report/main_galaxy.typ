#import "../../../../templates/common/template.typ": *

#let cons-rows = csv("../results/nbody_renders/conservation_summary.csv")
#let rc-rows = csv("../results/nbody_renders/rotation_curve.csv")

#show: spec-doc.with(
  title: [Multi-Population N-Body Galaxy Dynamics Study],
  subtitle: [Symplectic KDK Leapfrog, Arena Barnes--Hut Octree & Z-up HDR Splatting],
  doc-id: "ATOME-STUDY-GALAXY",
  short-title: "Galaxy N-Body Study",
  version: "v0.2",
  authors: ("atome-project",),
  date: "2026-12-27",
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

= Reproducibility

```zsh
cargo test -p galaxy-nbody-model --locked
cargo run -p galaxy-nbody-model --locked
cargo run -p galaxy-nbody-model --locked -- --emit-csvs studies/astro/galaxy/results/nbody_renders
typst compile --root . studies/astro/galaxy/report/main_galaxy.typ export/main_galaxy.pdf
```
