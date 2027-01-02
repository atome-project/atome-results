#import "../../../../templates/common/template.typ": *

#let parity-rows = csv("../results/mc_verify/oracle_mc_cpu_parity.csv")
#let t1-rows = csv("../results/mc_verify/oracle_mc_tier1_icsbep.csv")
#let t2-rows = csv("../results/mc_verify/oracle_mc_tier2_spx.csv")
#let t3-rows = csv("../results/mc_verify/oracle_mc_tier3_fusion.csv")

#let cpu-master = csv("../../../../benchmarks/results_cpu/apple_m2/cpu_microbench_master.csv")
#let cpu-pmu = csv("../../../../benchmarks/results_cpu/apple_m2/pmu/cpu_pmu_counters.csv")
#let ptxas-all = csv("../../../../benchmarks/results_gpu/l4/microbench_v020/ptxas_all_kernels.csv")
#let l4-mc-parity = csv("../../../../benchmarks/results_gpu/l4/mc/gpu_parity.csv")
#let l4-mc-scale = csv("../../../../benchmarks/results_gpu/l4/microbench_v020/mc/mc_gpu_scaling.csv")
#let l4-mc-tiers = csv("../../../../benchmarks/results_gpu/l4/microbench_v020/mc/mc_gpu_tiers.csv")

#let cpu-mc-rows = cpu-master.slice(1).filter(r => r.at(0) == "mc" or r.at(1).starts-with("continuous_mc"))
#let cpu-mc-pmu = cpu-pmu.slice(1).filter(r => (
  r.at(1) == "mc_cuda_bench_host"
    or r.at(1) == "continuous_mc_godiva_1t"
    or r.at(1) == "continuous_mc_godiva_4t"
))
#let mc-cu-files = (
  "compact_queue.cu",
  "reduce_tallies.cu",
  "xs_lookup.cu",
  "advance_track.cu",
  "surface_cross.cu",
  "collision.cu",
)
#let mc-ptxas = ptxas-all.slice(1).filter(r => (
  mc-cu-files.contains(r.at(0)) and r.at(2) != ""
))

#show: spec-doc.with(
  title: [Continuous-Energy Monte Carlo Verification Study],
  subtitle: [Architecture, Layered Formal Proofs, 0-ULP CPU/GPU Parity, Tier 1--3 Decks, M2 PMU \& L4 (`sm_89`) Silicon Certification],
  doc-id: "ATOME-STUDY-MC",
  short-title: "Continuous-Energy MC Study",
  version: "v0.2.0",
  authors: ("Ugo Gosso",),
  date: "2026-12-31",
  abstract: [
    This technical report documents the verification, formal assurance, and cross-hardware performance baseline of ATOME's Monte Carlo stack: the physics-agnostic verified substrate in `atome-mc` (`atome-mc-kernel` frozen `0.1.0`, `atome-mc-adapter`, `atome-mc-cuda`) and the continuous-energy neutronics and fusion engine in `atome-continuous-mc`. Grounded exclusively in archived `v0.2.0` CSV scorecards, it covers the 5-layer proof ledger, CPU `0`-ULP event-engine parity (`Stable` vs. `ByEnergy`), Tier 1 ICSBEP benchmarks with `atome-ndgen` CE+URR substitution residuals, the completed 9-state VPS `OpenMC 0.15.3` Superphénix campaign (`48` seeds, `3.02B` active histories, `131.5 h`), Tier 3 `14.1 MeV` D--T fusion tallies, Apple M2 Pass 3 hardware PMU counters (`xctrace`), and live NVIDIA L4 (`sm_89`) 5-stage silicon certification (`0 B` register spills across all MC entry points, `0`-error 4-tool `compute-sanitizer`, and Pass 2 weak scaling up to `2.51M p/s`). It closes with explicit disclosure of the current toy-fallback GPU deck gap awaiting external `JEFF-3.3`/`4.0` `Schema 3.0.0-ce` staging.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Architecture & Layered Formal Verification

ATOME isolates reusable stochastic transport infrastructure from nuclear and astrophysical domain logic across two decoupled layers:

- *Physics-agnostic substrate (`atome-mc`, pure Rust + header-free CUDA):* Houses `atome-mc-kernel` (`#![forbid(unsafe_code)]`, CSG geometry, ray tracking, counter-based `SplitMix64` RNG streams, disjoint `StreamAllocator`, checked prefix-sum `Compactor`, Woodcock `DeltaTracker`, and `TallyStore`), `atome-mc-adapter` (hexagonal lattice `f64 -> int` boundary outside the Creusot-verified kernel), and `atome-mc-cuda` (`96 B/particle` SoA `ParticleBank`, fail-closed `CheckedLaunch`, SHA-256 `PtxDiskCache` pinning `--fmad=false --ftz=false --prec-div=true --prec-sqrt=true`, canonical two-pass 256-lane `f64` reduction, and shared `compact_queue.cu` + `reduce_tallies.cu`). Zero nuclear or `libhdf5` dependencies enter this layer.
- *Domain continuous-energy transport (`atome-continuous-mc`):* Builds directly on `atome-mc` inside `atome-nuclear`, adding `Schema 3.0.0-ce` HDF5 cross-section ingestion, ENDF-6 `MF=4/5/6/URR` reaction kinematics, persistent 23-entry-point GPU event loops, D--T fusion breeding/heating tallies, and `4` domain `.cu` modules (`xs_lookup.cu`, `advance_track.cu`, `surface_cross.cu`, `collision.cu`).

Because stochastic reductions on massively parallel GPUs normally drift under nondeterministic CTA arrival orders, both layers enforce the same canonical two-pass 256-lane `f64` reduction contract proved CTA-permutation-invariant in Rocq (`L1_MC_Reduction.v`, `MC-RED-1`).

#figure(
  kind: table,
  table(
    columns: (1.25fr, 1.0fr, 1.05fr, 0.75fr, 1.75fr),
    align: (left, left, left, center, left),
    table.header([*Component*], [*Rocq (L1)*], [*Creusot (L2)*], [*Kani (L3)*], [*CUDA, `opgraph` & Faial (L3/L4)*]),
    [`atome-mc`], [`7` mod · `156 Qed.` (`84/84` audited)], [`185` `.coma` (`0` `#[trusted]`)], [`19` (`11+3+5`)], [`2/2` `.cu` Faial DRF, `407` `opgraph` checks (`40+40` CTA perms), `8/8` mutation-kill],
    [`atome-continuous-mc`], [Uses `atome-mc` + `atome-nuclear` L1], [Contracts in kernel substrates], [`13` real-code harnesses], [`4/4` `.cu` `0 B` spill (`sm_89`), 4-tool `compute-sanitizer` `0` errors],
  ),
  caption: [Verified `v0.2.0` formal assurance ledger for the Monte Carlo substrate and continuous-energy domain crate. All Rocq modules compile with `0 Admitted` and `0` custom axioms.],
) <tab:mc-formal>

= Event-Engine & Woodcock CPU `0`-ULP Parity

To guarantee that performance optimizations such as energy-bucket sorting never alter physics observables, ATOME tests both `Stable` (stream-index order) and `ByEnergy` (energy-sorted dispatch) event loops against the canonical CPU reference, alongside a two-region heterogeneous Woodcock delta-tracking test.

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
  caption: [Canonical CPU reference vs. event-based (`Stable` and `ByEnergy`) transport and two-region Woodcock delta-tracking parity (`oracle_mc_cpu_parity.csv`).],
) <tab:mc-parity>

Every tested case achieves *`max_ulp = 0`* bitwise equivalence. Counter-based `SplitMix64` streams decouple per-particle randomness from execution order, while two-pass deterministic reductions remove floating-point non-associativity across thread schedules.

= Tier 1 --- ICSBEP Fast-Critical Benchmarks

Tier 1 validates spherical fast-spectrum metallic benchmarks from the International Criticality Safety Benchmark Evaluation Project (ICSBEP) — `Jezebel` (`PU-MET-FAST-001`), `Godiva` (`HEU-MET-FAST-001`), and `Flattop` — paired with `atome-ndgen` Level 2b `OpenMC 0.15.3` CE+URR substitution checks using `Schema 3.0.0-ce` HDF5 libraries.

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
  caption: [Tier 1 spherical ICSBEP benchmarks and `atome-ndgen` Level 2b `OpenMC 0.15.3` CE+URR substitution residuals (`oracle_mc_tier1_icsbep.csv`).],
) <tab:mc-tier1>

Both evaluated native OxCaml `atome-ndgen` CE+URR substitutions fall within statistical compatibility of the reference library (`Jezebel`: `+0.5 ± 52.6 pcm`; `Godiva`: `+71.0 ± 58.5 pcm`), verifying continuous-energy ACE/HDF5 table ingestion and unresolved-resonance probability-table consistency prior to full-core transport.

= Tier 2 --- Completed 9-State VPS `OpenMC 0.15.3` Superphénix Baseline

Tier 2 establishes the independent external Monte Carlo anchor for 919-assembly Superphénix validation across homogeneous (`CMP`, `C1D`, `Nominal`, void, ARI, Doppler `600 K` / `2500 K`) and explicit heterogeneous B#sub[4]C pin-cluster (`cmp_het`, `cmp_het_ari`) states. The full 9-state campaign ran across `48` independent seeds totaling *`3.02B` active histories* (`131.5 h` on a 6-core Haswell VPS), reaching `2.6`--`6.3 pcm` standard error on criticality.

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
  caption: [Completed 6-core Haswell VPS `OpenMC 0.15.3` 9-state Superphénix reference campaign (`oracle_mc_tier2_spx.csv`).],
) <tab:mc-tier2>

This archived dataset serves both deterministic solver validation (archived in `benchmarks/results_gpu/g4/v020_paper_closure/` for the companion GPU-native fast-reactor manuscript, where `DGFEM-P1` $S_N S_4 P_3$ reaches `-0.17 pcm` on `CMP` against $1.037984 plus.minus 2.6 thin "pcm"$) and the upcoming full-bundle `atome-continuous-mc` dual-oracle comparison (`--oracle dual`).

= Tier 3 --- `14.1 MeV` D--T Fusion Breeding Blankets

Tier 3 verifies non-multiplying fixed-source `14.1 MeV` D--T fusion transport tallies on liquid lithium-lead (`LiPb`) and ceramic breeding blankets, checking `TritiumBreedingTally` (`MT=105` on #super[6]Li and `MT=91`/inelastic channels on #super[7]Li) and `NuclearHeatingTally` (`MT=301`, exact 2019 SI conversion from `eV` to `J`).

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
  caption: [Tier 3 D--T fusion breeding-blanket tritium breeding ratio (`TBR`) and `KERMA` heating verification (`oracle_mc_tier3_fusion.csv`).],
) <tab:mc-tier3>

= Apple M2 CPU Pass 3 Microbenchmarks & Hardware PMU Analysis

The locked Apple M2 CPU Pass 3 baseline (`benchmarks/results_cpu/apple_m2/`) measures both the physics-agnostic `atome-mc` host primitives (`ParticleBank` push/compaction and canonical two-pass reductions) and `atome-continuous-mc` execution on `icbep-godiva` across dispatch orders and `1`--`8` CPU threads.

#figure(
  kind: table,
  table(
    columns: (1.35fr, 1.45fr, 0.9fr, 0.7fr, 0.85fr, 0.6fr),
    align: (left, left, left, right, right, center),
    table.header([*Suite*], [*Kernel / Case*], [*Scale*], [*Median (ms)*], [*Throughput*], [*Unit*]),
    ..cpu-mc-rows.map(r => (
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
    )).flatten(),
  ),
  caption: [Locked Apple M2 CPU Pass 3 microbenchmark timings for `atome-mc` host primitives and `atome-continuous-mc` (`cpu_microbench_master.csv`).],
) <tab:mc-cpu-master>

Following Pass 2/3 microarchitectural tuning (tiled staging to eliminate RFO write storms and dTLB thrashing, plus reduced single-thread memory-speculation flushes in the transport/tally loop), `continuous_mc_godiva` reaches *`10.14M p/s`* on `8` threads (`3.72×` scaling over `1T` `2.73M p/s`). @tab:mc-cpu-pmu reports the corresponding `xctrace` hardware PMU counters.

#figure(
  kind: table,
  table(
    columns: (1.55fr, 0.55fr, 0.65fr, 0.65fr, 0.65fr, 0.65fr, 0.65fr, 0.65fr, 0.65fr),
    align: (left, right, right, right, right, right, right, right, right),
    table.header([*Workload*], [*IPC*], [*L1D Ld*], [*L1D St*], [*dTLB*], [*Br MPKI*], [*MS MPMI*], [*Useful %*], [*Disc %*]),
    ..cpu-mc-pmu.map(r => (
      raw(r.at(1)),
      raw(r.at(7)),
      raw(r.at(10)),
      raw(r.at(11)),
      raw(r.at(14)),
      raw(r.at(21)),
      raw(r.at(23)),
      raw(r.at(24)),
      raw(r.at(27)),
    )).flatten(),
  ),
  caption: [Locked Apple M2 `xctrace` hardware PMU counters (`cpu_pmu_counters.csv`). `L1D Ld/St`, `dTLB`, and `Br` are misses per 1k retired instructions (`MPKI`); `MS MPMI` = memory-speculation flushes per 1M instructions.],
) <tab:mc-cpu-pmu>

The substrate benchmark `mc_cuda_bench_host` sustains *`4.410 IPC`* (`57.6%` TMA Useful, `0.9%` Discarded, `0.379` dTLB MPKI, and `0.17` MemSpec MPMI), completely eliminating the Pass 1 staging bottleneck. On `continuous_mc_godiva`, `1T` (`3.405 IPC`, `2.794` L1D MPKI) and `4T` (`3.379 IPC`, `2.992` L1D MPKI) match closely with no false-sharing collapse; the modest dTLB MPKI rise (`0.623 -> 0.934`) reflects aggregate per-thread lookup-table pages and remains below the `1.0` yellow threshold.

= Live NVIDIA L4 (`sm_89`) Silicon Certification & Weak Scaling

All `6` Monte Carlo CUDA files (`2` substrate + `4` continuous-energy) passed the 5-stage live NVIDIA L4 (`sm_89`, CUDA `13.0`, driver `580.82.07`) certification protocol:

1. *Stage 1 --- Hardened `nvcc -cubin -Xptxas=-v` (`sm_89`):* @tab:mc-ptxas audits every compiled entry point directly from `ptxas_all_kernels.csv`. Zero register spill stores and zero spill loads appear anywhere.
2. *Stage 2 --- Live GPU unit tests & parity (`ATOME_REQUIRE_GPU=1`):* `atome_mc_cuda` and `atome_continuous_mc` test suites pass cleanly; `gpu_parity.csv` (`slab_and_sort`, `1024` histories × `4` batches) verifies *`max_ulp = 0`* and *`sort_ulp = 0`*.
3. *Stage 3 --- 4-tool `compute-sanitizer` sweep:* `memcheck`, `racecheck`, `synccheck`, and `initcheck` report *`0` errors* on both `atome_mc_cuda` and `atome_continuous_mc` test binaries.
4. *Stage 4 --- Tier 1--3 deck execution:* All `14/14` decks execute end-to-end on L4 under `PASS_TOY_FALLBACK` (see Chapter 8 disclosure).
5. *Stage 5 --- Pass 2 weak scaling & dispatch ablation:* @tab:mc-l4-scale and @tab:mc-l4-tiers archive the `microbench_v020` throughput curves.

#figure(
  kind: table,
  table(
    columns: (1.3fr, 1.9fr, 0.55fr, 0.7fr, 0.7fr, 0.65fr, 0.65fr),
    align: (left, left, right, right, right, right, right),
    table.header([*CUDA File*], [*Kernel Entry Point*], [*Regs*], [*SMEM (B)*], [*Stack (B)*], [*Spill St*], [*Spill Ld*]),
    ..mc-ptxas.map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
    )).flatten(),
  ),
  caption: [Complete `sm_89` `ptxas` register, shared-memory, stack, and spill audit across all `6` MC CUDA files (`ptxas_all_kernels.csv`; internal trig slowpath helper rows omitted).],
) <tab:mc-ptxas>

#figure(
  kind: table,
  table(
    columns: (1.0fr, 0.75fr, 0.85fr, 0.9fr, 0.75fr, 0.95fr, 0.65fr, 0.75fr),
    align: (left, center, right, right, right, right, right, right),
    table.header([*Deck*], [*Order*], [*Hist/Batch*], [*Active Hist.*], [*Wall (s)*], [*Rate (p/s)*], [*Rounds*], [*VRAM (MiB)*]),
    ..l4-mc-scale.map(r => (
      raw(r.at(0)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(7)),
      raw(r.at(8)),
      raw(r.at(9)),
      raw(r.at(10)),
    )).flatten(),
  ),
  caption: [Pass 2 NVIDIA L4 (`sm_89`) weak scaling and dispatch-order ablation on `spx-cmp-het` (`mc_gpu_scaling.csv`). GPU parity check (`gpu_parity.csv`): `max_ulp = `#raw(l4-mc-parity.at(1).at(3)), `sort_ulp = `#raw(l4-mc-parity.at(1).at(4)).],
) <tab:mc-l4-scale>

#figure(
  kind: table,
  table(
    columns: (1.3fr, 0.75fr, 0.95fr, 0.95fr, 0.8fr, 0.95fr, 0.7fr),
    align: (left, center, right, right, right, right, right),
    table.header([*Deck*], [*Order*], [*Hist/Batch*], [*Active Hist.*], [*Wall (s)*], [*Rate (p/s)*], [*Rounds*]),
    ..l4-mc-tiers.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(2)),
      raw(r.at(5)),
      raw(r.at(6)),
      raw(r.at(9)),
      raw(r.at(10)),
      raw(r.at(11)),
    )).flatten(),
  ),
  caption: [Representative Tier 1--3 L4 (`sm_89`) throughput snapshot at `100k` histories/batch (`mc_gpu_tiers.csv`; `is_toy_xs = true`).],
) <tab:mc-l4-tiers>

On `spx-cmp-het`, throughput scales *`17.6×`* from `10k` (`143k p/s`) to `1M` histories/batch (`2.51M p/s`, `183.11 MiB` estimated VRAM) as launch overhead amortizes across Ada Lovelace's `58` SMs. Sorting by energy (`order=energy`) incurs ~`2×` overhead on this geometry without yet improving memory coalescing enough to pay back sort cost, so `auto` dispatch correctly selects `stable` (`2.51M p/s`). On compact spherical (`icbep-godiva`) and fixed-source (`fusion-dt-lipb`) toy-XS decks, L4 reaches `26.7M p/s` and `10.8M p/s` respectively.

= Scope Boundaries, Known Gaps & Reproducibility

- *Toy-fallback disclosure (Stage 4):* All `14/14` Tier 1--3 decks executed on L4 in `PASS_TOY_FALLBACK` (`missing_nuclide_in_bundle`) because external `JEFF-3.3`/`4.0` `Schema 3.0.0-ce` HDF5 bundles were not staged on the Colab runner. Silicon safety, `0`-ULP determinism, and weak-scaling mechanics are certified, *not* full-bundle CE physics accuracy on GPU.
- *Hardware scope:* Live MC GPU measurements currently cover NVIDIA L4 (`sm_89`). Dedicated Blackwell (`sm_120`) and/or A100 full-bundle CE runs remain required prior to Paper 3 submission.
- *Proof boundary:* Formal proofs verify host-side discrete, algebraic, indexing, reduction-permutation, and launch-descriptor invariants — not NVIDIA PTX compiler correctness.

```zsh
cargo run -p mc-model --locked -- --emit-oracles studies/nuclear/mc/results/mc_verify
make docs-mc
bash atome-nuclear/scripts/mc_gpu_cert.sh --out-dir export/mc_gpu_cert
```
