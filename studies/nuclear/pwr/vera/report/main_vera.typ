#import "../../../../../templates/common/template.typ": *

#show: spec-doc.with(
  title: [CASL `VERA` PWR Progression #linebreak() Benchmarks (`P1`--`P5`)],
  subtitle: [3D Cartesian `Xyz3dMesh`, `GET` Discontinuity Factors, Critical Soluble Boron Search, `W-3` DNBR Margins & VTK Export],
  doc-id: "ATOME-STUDY-VERA",
  short-title: "CASL VERA PWR Study",
  version: "v0.1",
  authors: ("atome-project",),
  date: "2026-12-25",
  abstract: [
    This technical report documents the runnable CASL `VERA` PWR study implemented in `studies/nuclear/pwr/vera/`. Consuming `atome-sdk` with `default-features = false, features = ["pwr"]`, the model loads canonical `VERA` `P1`--`P5` geometry and thermal-hydraulic parameters (`core_map/vera_p1_p5.json`), constructs a 3D Cartesian `Xyz3dMesh` (`3 × 3 × 4` cluster representing `P4`) with Generalized Equivalence Theory (`GET`) `FaceAdfTable` discontinuity factors and thermal upscatter enabled, performs forward/adjoint criticality and Brent critical soluble-boron search via `PwrPipeline`, evaluates `IAPWS-IF97` `WaterEos` and Westinghouse `W-3` DNBR safety margins, and verifies `VTK_HEXAHEDRON` (`.vtu`) export via `atome_viz::vtk::write_vtu`.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Benchmark Specification & Geometry

The CASL `VERA` progression benchmarks (`ORNL/TM-2012/500`) provide standardized light-water reactor verification problems ranging from a single 2D fuel pin (`P1`) and 17×17 lattice (`P2`) through a 3×3 assembly cluster (`P4`) and quarter-core hot-zero-power configuration (`P5`).

#figure(
  kind: table,
  table(
    columns: (1.5fr, 1.0fr, 1.1fr),
    align: (left, right, left),
    table.header([*Parameter*], [*Value*], [*Units / Notes*]),
    [Primary pressure], [15.5], [MPa (`PWR_NOMINAL_PRESSURE_PA`)],
    [Inlet coolant temperature], [565.0], [K (HZP reference)],
    [Pin pitch / assembly pitch], [1.26 / 21.5], [cm (`17 × 17` lattice)],
    [Active fuel height], [365.76], [cm (`4` axial layers in model)],
    [Target boron (`P2A` / `P4` / `P5`)], [1300 / 975 / 1285], [ppm (HZP reference targets)],
    [Nominal mass flux], [3,500], [`kg/(m^2 s)` (`W-3` CHF input)],
    [Reactivity / power gate], [$\pm 100$ pcm / $\pm 2\%$], [Pending full CE benchmark],
  ),
  caption: [Canonical CASL `VERA` `P1`--`P5` parameters stored in `core_map/vera_p1_p5.json`.],
) <tab:vera-params>

= Neutronics Pipeline & Soluble-Boron Search

The runnable crate `vera-model` exercises the full `atome_sdk::pwr` API surface:

1. *Cartesian discretization:* `PwrCoreSpec::uniform_lattice` creates the `3 × 3 × 4` `Xyz3dMesh` (`36` finite-volume cells, reflective boundaries) with thermal upscatter active (`with_upscatter(true)`).
2. *`GET` equivalence factors:* A non-unity interior-face thermal discontinuity pair (`0.985 / 1.015`) is applied via `FaceAdfTable` to verify discontinuous-flux face coupling.
3. *Forward/adjoint solve:* `PwrPipeline::solve_steady_eigen` solves the 2-group diffusion problem with thermal upscatter (`1 -> 0`) and checks discrete transpose adjoint parity ($|k_"adj" - k_"fwd"| < 1 thin "pcm"$).
4. *Critical soluble boron:* `PwrPipeline::find_critical_boron` drives a Brent root search on $B"-"10$ moderator absorption to reach $0.95 thin k_"unborated"$ with negative differential boron worth ($d rho / d"ppm" < 0$).

= Thermal-Hydraulic Margins & VTK Export

Coolant thermophysical properties are evaluated at `15.5 MPa` using `WaterEos` (`IAPWS-IF97`), supplying bulk density and saturation temperature for the local subcooling check. Critical heat flux is computed directly through `w3_chf_w_m2` and `evaluate_pwr_w3_margins`, confirming compliance with default `UO2` PWR limits: subcooling margin $\ge 15 thin "K"$, `DNBR` $\ge 1.30$, cladding temperature $\le 622 thin "K"$, and fuel centerline temperature $\le 2,850 thin "K"$.

In unit tests, `export_vera_flux_vtu` constructs 8-node `VTK_HEXAHEDRON` (`code = 12`) connectivity over the `Xyz3dMesh` and writes both `phi_fast` and `phi_thermal` cell-data arrays via `atome_sdk::atome_viz::vtk::write_vtu`.

= Reproducibility

From the `atome-results` repository root:

```zsh
cargo test -p vera-model
cargo run -p vera-model
```
