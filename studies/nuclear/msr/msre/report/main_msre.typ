#import "../../../../../templates/common/template.typ": *

#show: spec-doc.with(
  title: [ORNL `MSRE` Graphite-Moderated #linebreak() `FLiBe` Molten-Salt Reactor Study],
  subtitle: [Circulating-Fuel Delayed-Neutron Precursor Drift, Salt EOS Safety Margins & Negative Temperature Feedback],
  doc-id: "ATOME-STUDY-MSRE",
  short-title: "ORNL MSRE Study",
  version: "v0.1",
  authors: ("atome-project",),
  date: "2026-12-25",
  abstract: [
    This technical report documents the runnable ORNL Molten-Salt Reactor Experiment (`MSRE`) study implemented in `studies/nuclear/msr/msre/`. Consuming `atome-sdk` with `default-features = false, features = ["msr"]`, the model loads canonical `FLiBe` core and circulation parameters (`core_map/msre_core.json`), constructs an axisymmetric `RzMesh` `MsrCoreSpec`, evaluates 6-group `U-235` delayed-neutron precursor drift (`tau_core = 8.46 s`, `tau_loop = 16.73 s`), verifies a strictly negative fuel-salt temperature reactivity coefficient under `FLiBe` density expansion, and checks freezing, boiling, and Hastelloy-N vessel safety margins via `SaltEos::flibe()`.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Core Specification & Salt Loop Parameters

The `8 MWth` ORNL `MSRE` circulated `LiF-BeF2-ZrF4-UF4` (`FLiBe`) carrier salt through a cylindrical graphite-moderated core at near-atmospheric pressure (`0.1 MPa`), providing the canonical experimental benchmark for circulating liquid-fuel reactor kinetics.

#figure(
  kind: table,
  table(
    columns: (1.5fr, 1.0fr, 1.2fr),
    align: (left, right, left),
    table.header([*Parameter*], [*Value*], [*Units / Reference*]),
    [Carrier salt / pressure], [`FLiBe` / 0.1], [MPa (`MSR_NOMINAL_PRESSURE_PA`)],
    [Nominal salt temperature], [908.15], [K (635 °C average)],
    [Inlet / outlet / vessel], [894.15 / 927.15 / 933.15], [K (nominal power)],
    [Core radius / height], [70.0 / 162.56], [cm (`4 × 4` `RzMesh`)],
    [Residence times ($tau_c$, $tau_l$)], [8.46 / 16.73], [s (core / external loop)],
    [Safety limits], [50 K / 200 K / 973.15 K], [freeze / boil / Hastelloy-N],
  ),
  caption: [Canonical ORNL `MSRE` parameters loaded from `core_map/msre_core.json`.],
) <tab:msre-params>

= Circulating-Fuel Precursor Drift Physics

Because delayed-neutron precursors drift out of the core into the heat-exchanger loop, the effective delayed-neutron fraction decreases relative to a static core according to the well-mixed core / plug-flow external-loop model implemented in `atome_msr::effective_beta_eff`:

$ f_i = frac(1, 1 + frac(1 - e^(-lambda_i tau_l), lambda_i tau_c)), quad beta_("eff",i) = beta_i f_i. $

Long-lived precursor groups ($lambda_i tau_c << 1$) decay predominantly in the external loop and experience the largest fractional loss, whereas short-lived groups ($lambda_i tau_c >> 1$) decay almost entirely inside the active core. With `U-235` 6-group parameters (`beta_static ≈ 650 pcm`), `tau_core = 8.46 s` and `tau_loop = 16.73 s` produce a pronounced reactivity loss comparable to the historical ORNL measured zero-power shift ($approx 212 thin "pcm"$).

= Salt EOS Margins & Temperature Feedback

`SaltEos::flibe()` supplies molten-salt density, thermal conductivity, and atmospheric boiling temperature. Using `MsrPipeline::evaluate_safety_margins`, the nominal operating window satisfies all three design limits:

- *Freezing margin:* Salt inlet remains well above the `FLiBe` liquidus plus the `50 K` minimum margin.
- *Boiling margin:* Salt outlet lies hundreds of kelvins below the atmospheric boiling point plus the `200 K` minimum margin.
- *Hastelloy-N vessel margin:* Peak wall temperature remains below `973.15 K` (`700 °C`).

Solving the 2-group `RzMesh` eigenvalue problem at nominal temperature and at $+50 thin "K"$ (scaling fuel-salt macroscopic fission and absorption cross sections by $rho("FLiBe", T + 50 thin "K") / rho("FLiBe", T)$ while holding graphite moderation constant) confirms both tight forward/adjoint eigenvalue parity ($|k_"adj" - k_"fwd"| < 1 thin "pcm"$) and a strictly negative fuel-salt temperature reactivity coefficient.

= Reproducibility

From the `atome-results` repository root:

```zsh
cargo test -p msre-model
cargo run -p msre-model
```
