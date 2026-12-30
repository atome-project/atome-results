#import "../../../../templates/common/template.typ": *

#let parity-rows = csv("../results/mc_verify/oracle_mc_cpu_parity.csv")
#let t1-rows = csv("../results/mc_verify/oracle_mc_tier1_icsbep.csv")
#let t2-rows = csv("../results/mc_verify/oracle_mc_tier2_spx.csv")
#let t3-rows = csv("../results/mc_verify/oracle_mc_tier3_fusion.csv")

#show: spec-doc.with(
  title: [Continuous-Energy Monte Carlo Verification Study],
  subtitle: [CPU 0-ULP Event-Engine Parity, Tier 1--3 Benchmark Decks \& OpenMC 0.15.3 Baseline],
  doc-id: "ATOME-STUDY-MC",
  short-title: "Continuous-Energy MC Study",
  version: "v0.2",
  authors: ("atome-project",),
  date: "2026-12-30",
  abstract: [
    This technical report documents the verification study for `atome-continuous-mc` in `studies/nuclear/mc/`, built on the physics-agnostic verified `atome-mc` substrate (`atome-mc-kernel`, `atome-mc-adapter`, `atome-mc-cuda`). It seals CPU `0-ULP` event-engine parity (including energy-sorted dispatch invariance), Tier 1 ICSBEP fast-critical geometries, the completed 9-state VPS `OpenMC 0.15.3` Superphénix campaign (`3.02B` active histories, `131.5 h`), and Tier 3 `14.1 MeV` D--T fusion breeding-blanket tallies prior to live NVIDIA GPU certification via `mc_gpu_cert.sh`.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Event-Engine & Woodcock CPU Parity

#figure(
  kind: table,
  table(
    columns: (2.2fr, 0.7fr, 0.9fr, 0.9fr, 0.7fr, 0.6fr),
    align: (left, right, right, right, right, center),
    table.header([*Case*], [*Hist.*], [*CPU Ref*], [*Compared*], [*Max ULP*], [*Pass*]),
    ..parity-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
    )).flatten(),
  ),
  caption: [Canonical CPU reference vs. event-based (`Stable` and `ByEnergy`) transport and two-region Woodcock delta-tracking parity.],
) <tab:mc-parity>

= Tier 1 --- ICSBEP Fast-Critical Benchmarks

#figure(
  kind: table,
  table(
    columns: (1.2fr, 1.3fr, 0.8fr, 0.7fr, 0.7fr, 1.1fr, 0.6fr),
    align: (left, left, right, right, right, right, center),
    table.header([*Deck*], [*ICSBEP ID*], [*$k_"exp"$*], [*$sigma_"exp"$*], [*Gate*], [*L2b (pcm)*], [*Geom*]),
    ..t1-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
    )).flatten(),
  ),
  caption: [Tier 1 spherical ICSBEP benchmarks and `atome-ndgen` Level 2b `OpenMC 0.15.3` CE+URR substitution residuals.],
) <tab:mc-tier1>

= Tier 2 --- Completed 9-State VPS `OpenMC 0.15.3` Superphénix Baseline

#figure(
  kind: table,
  table(
    columns: (1.3fr, 0.6fr, 0.9fr, 0.7fr, 1.0fr, 0.8fr, 0.6fr),
    align: (left, center, right, right, right, right, center),
    table.header([*Deck*], [*Mode*], [*$k_"mean"$*], [*SE (pcm)*], [*Active Hist.*], [*Rate (p/s)*], [*Geom*]),
    ..t2-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
    )).flatten(),
  ),
  caption: [Completed 6-core Haswell VPS `OpenMC 0.15.3` 9-state Superphénix reference campaign (`48` seeds, `3.02B` active histories, `131.5 h` total wall time).],
) <tab:mc-tier2>

= Tier 3 --- `14.1 MeV` D--T Fusion Breeding Blankets

#figure(
  kind: table,
  table(
    columns: (1.4fr, 0.8fr, 0.8fr, 0.9fr, 1.0fr, 0.6fr),
    align: (left, right, right, right, right, center),
    table.header([*Deck*], [*`TBR_6`*], [*`TBR_7`*], [*`TBR` Total*], [*KERMA (MW)*], [*OK*]),
    ..t3-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
    )).flatten(),
  ),
  caption: [Tier 3 D--T fusion breeding-blanket `TritiumBreedingTally` (`MT=105/91`) and `NuclearHeatingTally` (`MT=301`, exact 2019 SI `eV -> J`) verification.],
) <tab:mc-tier3>

= Reproducibility

```zsh
cargo run -p mc-model --locked -- --emit-oracles studies/nuclear/mc/results/mc_verify
typst compile --root . studies/nuclear/mc/report/main_mc.typ export/main_mc.pdf
bash atome-nuclear/scripts/mc_gpu_cert.sh --out-dir export/mc_gpu_cert
```
