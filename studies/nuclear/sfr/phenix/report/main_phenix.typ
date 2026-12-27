#import "../../../../../templates/common/template.typ": *

#show: spec-doc.with(
  title: [Phénix `EOL` Natural Circulation #linebreak() & `ACLP` Flowering Study],
  subtitle: [`IAEA-TECDOC-1703` End-of-Life Decay-Heat Removal & Wrapper-Duct Contact-Pad Reactivity Feedback],
  doc-id: "ATOME-STUDY-PHENIX",
  short-title: "Phénix EOL Study",
  version: "v0.1",
  authors: ("atome-project",),
  date: "2026-12-25",
  abstract: [
    This technical report documents the runnable Phénix end-of-life (`EOL`) study implemented in `studies/nuclear/sfr/phenix/`. Consuming `atome-sdk` (`features = ["sfr"]`) and `atome_th::{PlantLoopSolver, evaluate_core_mechanics}`, the model validates a `37`-subassembly core map (`core_map/phenix_eol.json`), integrates a `300 s` `IAEA-TECDOC-1703` natural-circulation transient with `< 1e-12` relative energy conservation error, and evaluates above-core load-pad (`ACLP`) flowering, bowing, and `CRDL` differential expansion reactivity feedback.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Core Map & Natural-Circulation Model

`core_map/phenix_eol.json` combines a schema-`1.5.0` validated `37`-SA hexagonal core layout (cold pitch `12.72 cm`, `InnerCoreMox`, `OuterCoreMox`, `RadialBlanket`, `MainControlRod`, `BackupShutdown`, and `SteelReflector`) with the `IAEA-TECDOC-1703` primary/secondary loop and `ACLP` structural-mechanics parameters.

#figure(
  kind: table,
  table(
    columns: (1.5fr, 1.0fr, 1.2fr),
    align: (left, right, left),
    table.header([*Parameter*], [*Value*], [*Units / Notes*]),
    [Subassemblies / pitch], [37 / 12.72], [hex SAs / cm cold pitch],
    [Nominal power / decay fraction], [350.0 / 4.5%], [MWth / post-scram decay],
    [Transient duration / step], [300.0 / 0.5], [s (600 backward-Euler steps)],
    [Primary nominal flow / $tau_"pump"$], [2,100 / 12.0], [kg/s / s flywheel halving],
    [`ACLP` / `TLP` elevations], [1.85 / 3.10], [m above diagrid],
  ),
  caption: [Phénix `EOL` natural-circulation and `ACLP` configuration in `core_map/phenix_eol.json`.],
) <tab:phenix-params>

= Energy Conservation & `ACLP` Flowering Feedback

During the `300 s` coastdown transient, `PlantLoopSolver` transitions smoothly from forced pumping head (`3.1e5 Pa`) to natural circulation driven by the primary density difference across the core and `IHX` elevation spans (`primary_dz_m = [1.0, 4.8, -2.1, -3.7] m`). Both single-step and cumulative relative energy balance residuals remain strictly below `1.0e-12`.

The `ACLP` mechanical evaluation applies `atome_th::evaluate_core_mechanics` across a representative 6-assembly ring at radius `0.55 m` with an inward transverse thermal gradient (`-420 K/m`), yielding positive diagrid radial strain, load-pad normal contact pressure and Coulomb-clamped tangential traction, and negative total reactivity feedback combining radial flowering and `CRDL` differential expansion.

= Reproducibility

From the `atome-results` repository root:

```zsh
cargo test -p phenix-model
cargo run -p phenix-model
```
