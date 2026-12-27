#import "../../../../../templates/common/template.typ": *

#show: spec-doc.with(
  title: [ASTRID `CFV` Low-Void Sodium-Cooled #linebreak() Fast Reactor Study],
  subtitle: [Compact Axially Heterogeneous Core with Upper Sodium Plenum, Control-Bank Perturbations & APOLLO3 Validation Gates],
  doc-id: "ATOME-STUDY-ASTRID",
  short-title: "ASTRID CFV Study",
  version: "v0.1",
  authors: ("atome-project",),
  date: "2026-12-25",
  abstract: [
    This technical report documents the runnable ASTRID `CFV` (Coeur à Faible Vide) low-void sodium-cooled fast reactor study implemented in `studies/nuclear/sfr/astrid/`. Consuming `atome-sdk` with `features = ["sfr"]`, the model loads a 3-ring compact `37`-subassembly hexagonal core map (`core_map/astrid_cfv.json`), constructs a four-segment axial stack (`lower_blanket`, compact active fissile core `ic_mox`, upper sodium plenum `na_plenum`, and `upper_shield`), evaluates nominal, plenum-voided, Doppler-heated, and `CSD`-inserted steady-state eigenvalues alongside oxide-SFR thermal-hydraulic safety margins, and records the `APOLLO3` (`AP3-SFR-2019`, Faure 2019) validation thresholds.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Core Architecture & Axial Heterogeneity

The compact `CFV` concept achieves a strongly reduced or negative sodium void worth through a short active fissile height ($80.0 thin "cm"$), a lower fertile axial blanket, and an upper sodium plenum that maximizes fast-neutron axial leakage upon sodium boiling or voiding. The study core map (`core_map/astrid_cfv.json`) represents a $C_3$-symmetric 3-ring layout of `37` hexagonal subassemblies at cold pitch $17.5 thin "cm"$, loaded and validated through `atome_sdk::sfr::load_sfr_core_map`.

#figure(
  kind: table,
  table(
    columns: (1.2fr, 0.7fr, 0.8fr, 0.8fr, 1.5fr),
    align: (left, right, right, left, left),
    table.header([*Axial Segment*], [*Layers*], [*Height (cm)*], [*Active*], [*Region ID / Role*]),
    [Lower blanket], [1], [30.0], [No], [`lower_blanket` (fertile reflection)],
    [Active fissile core], [4], [80.0], [Yes], [`ic_mox` / `oc_mox` / absorber banks],
    [Upper sodium plenum], [1], [30.0], [No], [`na_plenum` (leakage enhancer)],
    [Upper axial shield], [1], [20.0], [No], [`upper_shield` (316Ti steel shielding)],
  ),
  caption: [Four-segment `AxialStackSpec::from_segments` discretization of the `CFV` study model (`7` axial layers, `259` 3D finite-volume cells).],
) <tab:astrid-axial>

#figure(
  kind: table,
  table(
    columns: (1.2fr, 0.6fr, 0.7fr, 1.3fr),
    align: (left, right, right, left),
    table.header([*Zone*], [*SAs*], [*Pins/SA*], [*Core Region / Bank*]),
    [`InnerCoreMox`], [4], [271], [`ic_mox` (rings 0--1)],
    [`OuterCoreMox`], [6], [271], [`oc_mox` (ring 2)],
    [`MainControlRod`], [6], [31], [`csd_abs` (`ScpInner` / `ScpOuter`)],
    [`BackupShutdown`], [3], [31], [`dsd_abs` (`Sac`)],
    [`SteelReflector`], [18], [0], [`rad_refl` (12), `rad_shield` (6)],
  ),
  caption: [Hexagonal assembly inventory in `core_map/astrid_cfv.json` (`37` total SAs).],
) <tab:astrid-inventory>

= Perturbation Physics & Safety Margins

Steady-state eigenvalue comparisons are executed with `SfrPipeline::solve_steady_eigen_from_region_xs` across four reactor states using a synthetic two-group fast-spectrum cross-section set designed to verify end-to-end pipeline wiring and physical reactivity signs prior to full `JEFF-3.3` `OpenMC` CE benchmarking:

- *Upper sodium-plenum voiding:* Reducing total, absorption, and scattering cross sections in `na_plenum` lowers axial reflection back into the compact fissile zone, yielding a negative plenum void reactivity shift ($Delta rho_"void" < 0$).
- *Doppler broadening:* Increasing resonance capture in `ic_mox` and `oc_mox` yields a negative fuel temperature shift ($Delta rho_"D" < 0$).
- *Control-bank insertion:* Fully inserting `CSD_INNER` and `CSD_OUTER` (`insertion_frac = 1.0`) introduces negative absorber worth ($Delta rho_"CSD" < 0$).
- *Oxide-SFR safety envelope:* `evaluate_sfr_safety_margins` confirms positive boiling, cladding, and MOX solidus margins under default nominal limits (`10 K` boiling margin, `973.15 K` cladding, `3,023.15 K` fuel).

Reactivity shifts follow the `atome-sfr` convention $Delta rho = (1 / k_"ref" - 1 / k_"pert") times 10^5$ `[pcm]`, so negative shifts correspond to $k_"pert" < k_"ref"$.

= `APOLLO3` / Faure (2019) Validation Gates

#figure(
  kind: table,
  table(
    columns: (1.6fr, 1.0fr, 1.4fr),
    align: (left, right, left),
    table.header([*Observable*], [*Gate*], [*Reference Basis*]),
    [Nominal $k_"eff"$ bias], [$<= 32 thin "pcm"$], [APOLLO3 Table 5.4 (Faure 2019)],
    [Sodium-voided $k_"eff"$ bias], [$<= 15 thin "pcm"$], [APOLLO3 Table 5.4],
    [Sodium void worth error], [$<= 47 thin "pcm"$ ($<= 2.6%$)], [APOLLO3 Table 5.4],
    [Control-rod bank worth], [$<= 1.8%$], [APOLLO3 Table 5.10],
    [Doppler constant (fissile / fertile)], [$<= 3%$ / $<= 4%$], [APOLLO3 Table 5.13],
    [Fissile power (mean / max)], [$<= 0.6%$ / $<= 2.1%$], [APOLLO3 Table 5.5],
    [Fertile power (mean / max)], [$<= 2.0%$ / $<= 5.7%$], [APOLLO3 Table 5.5],
  ),
  caption: [Validation gates encoded directly in `astrid_model::Apollo3AstridGates::faure_2019()`.],
) <tab:astrid-gates>

= Reproducibility

From the `atome-results` repository root:

```zsh
cargo test -p astrid-model
cargo run -p astrid-model
```
