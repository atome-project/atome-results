#import "../../../../../templates/common/template.typ": *

#show: spec-doc.with(
  title: [EBR-II `SHRT-17` & `SHRT-45R` #linebreak() Loss-of-Flow Transient Study],
  subtitle: [Coupled Primary/Secondary Natural Circulation, Machine-Precision Energy Conservation & Passive Core-Mechanics Feedback],
  doc-id: "ATOME-STUDY-EBR2",
  short-title: "EBR-II SHRT Study",
  version: "v0.1",
  authors: ("atome-project",),
  date: "2026-12-25",
  abstract: [
    This technical report documents the EBR-II `SHRT-17` (protected loss-of-flow) and `SHRT-45R` (unprotected loss-of-flow) benchmark study implemented in `studies/nuclear/sfr/ebr2/`. Consuming `atome-sdk` (`features = ["sfr"]`) and `atome_th::{PlantLoopSolver, evaluate_core_mechanics}`, the model integrates a `300 s` coupled 7-node primary/secondary loop transient faster than real time with `< 1e-12` relative energy balance error, demonstrates buoyancy-driven natural-circulation establishment following primary pump coastdown, and evaluates passive radial-flowering, bowing, and `CRDL` reactivity feedback.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Benchmark Overview (`IAEA-TECDOC-1819`)

The Experimental Breeder Reactor II (`EBR-II`) Shutdown Heat Removal Tests demonstrated inherent passive safety of pool-type sodium-cooled fast reactors during total loss of forced primary flow:

- *`SHRT-17` (protected LOF):* Reactor scram occurs concurrently with loss of primary pumping power; core power drops rapidly to decay heat while pump flywheel coastdown transitions smoothly to buoyancy-driven natural circulation.
- *`SHRT-45R` (unprotected ULOF):* Reactor scram is disabled during primary pump trip; negative reactivity feedback from thermal expansion, radial core flowering, and `CRDL` insertion drives core power down passively without operator action.

#figure(
  kind: table,
  table(
    columns: (1.5fr, 1.0fr, 1.0fr),
    align: (left, right, right),
    table.header([*Parameter*], [*`SHRT-17`*], [*`SHRT-45R`*]),
    [Nominal thermal power (MWth)], [57.3], [60.0],
    [Scram active], [Yes], [No],
    [Simulation duration / step (s)], [300.0 / 0.5], [300.0 / 0.5],
    [Pump coastdown $tau_"pump"$ (s)], [8.0], [8.0],
    [Nominal primary flow (kg/s)], [540.0], [540.0],
  ),
  caption: [Scenario parameters stored in `core_map/ebr2_shrt.json`.],
) <tab:ebr2-scenarios>

= Coupled 7-Node Plant-Loop & Core-Mechanics Models

The primary/secondary system is solved with `atome_th::PlantLoopSolver`, coupling 4 primary fluid control volumes (`core`, `hot_leg`, `ihx_pri`, `cold_leg`) and 3 secondary volumes (`ihx_sec`, `sec_hot_leg`, `heat_sink`) via backward Euler so internal advection and heat-exchanger fluxes telescope identically to zero. Primary momentum balances hyperbolic flywheel pump coastdown and buoyancy head ($-sum rho_i g Delta z_i$) against laminar plus quadratic hydraulic friction.

Passive structural feedback is evaluated at the transient peak temperatures across a 6-assembly ring using `atome_th::evaluate_core_mechanics`, capturing diagrid radial expansion, Euler--Bernoulli thermal-gradient bowing, Signorini normal penalty pad contact (`ACLP`/`TLP`) with Coulomb friction clamping, and differential `CRDL`/vessel thermal insertion.

= Verification Gates

Every execution of `ebr2-model` asserts:
1. Faster-than-real-time integration (`wall_s < 300.0 s`).
2. Single-step and cumulative relative energy balance error strictly below `1.0e-12`.
3. Positive natural-circulation primary mass flow rate with buoyancy head exceeding residual pump head at `t = 300 s`.
4. Higher peak core temperature in unprotected `SHRT-45R` than protected `SHRT-17`, and negative total passive core-mechanics reactivity feedback in both transients.

= Reproducibility

From the `atome-results` repository root:

```zsh
cargo test -p ebr2-model
cargo run -p ebr2-model
```
