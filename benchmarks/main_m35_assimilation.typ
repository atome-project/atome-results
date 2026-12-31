#import "../templates/common/template.typ": *
#import "../templates/common/notation.typ": *

#show: spec-doc.with(
  title: [Multi-Library `C - E` Matrix & #linebreak() `GLLS` Nuclear-Data Assimilation],
  subtitle: [Discrete-Adjoint `GPT` (`C58`) Sensitivities, Sandwich Propagation & Prior-vs-Posterior Uncertainty Reduction],
  doc-id: "ATOME-M35-01",
  short-title: "Multi-Library GLLS Assimilation",
  version: "v1.0",
  metadata-line: [ATOME-M35-01 (v1.0) · Multi-Library Schema & `GLLS` Assimilation Report],
  authors: ("Ugo Gosso",),
  abstract: [
    This standalone technical report documents the multi-library integral-benchmark comparison matrix (`JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, and `JENDL-5`) and the exact discrete-adjoint Generalized Perturbation Theory (`GPT`, Creusot contract `C58`) and Generalized Linear Least Squares (`GLLS`) nuclear-data assimilation pipeline implemented in `atome-sfr-bench multilib-glls-study`. External archive columns remain explicitly marked `pending_external_archive` until licensed evaluated libraries are processed, while the offline 4-state coupled fast-core/blanket CSR benchmark verifies generalized-adjoint orthogonality ($8.42 times 10^(-18)$), sandwich uncertainty reduction on $k_"eff"$ ($2087.5 arrow.r 247.4" pcm"$), spectral-ratio uncertainty reduction ($0.0241 arrow.r 0.0058$), and `chi^2` consistency ($chi^2_"exp": 25.544 arrow.r 0.034$, mean variance ratio $0.2279$).
  ],
  nomenclature: none,
  compact-layout: true,
  list-of-figures: false,
)

= Executive Scope & Provenance Policy

This pipeline establishes two coupled deliverables inside `runners/sfr-bench/src/studies_m35.rs`:
+ A standardized multi-library `C - E` CSV schema (`multilib_ce_matrix.csv`) covering four evaluated nuclear data libraries: `JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`, and `JENDL-5`.
+ An end-to-end exact discrete-adjoint `GPT` + sandwich propagation + `GLLS` assimilation runner emitting `glls_assimilation_summary.csv` and `glls_chi2_metrics.csv`.

#assumption("Honest External-Archive Status")[
  No external evaluated library `C - E` result is fabricated offline. In `multilib_ce_matrix.csv`, only the synthetic 4-state CSR verification rows carry computed `JEFF-3.3`-schema offsets (`offline_synthetic_gpt`). All full-core experimental benchmarks (`spx_startup_aro`, `phenix_crw_bank`, `pwr_tmi_pin_cell`, `htgr_pebble_unit`) and all non-baseline libraries (`JEFF-4.0`, `ENDF/B-VIII.1`, `JENDL-5`) carry value `NA` and status `pending_external_archive` until the corresponding evaluated archives are ingested.
]

= Mathematical Formulation

== Discrete-Adjoint `GPT` (`C58`)

For a multi-group transport eigenvalue system $(M - k^(-1) F) phi = 0$ and its discrete adjoint $(M^top - k^(-1) F^top) phi^* = 0$ transposed via Creusot-verified `C58` CSR primitives (`transpose_csr_c58`), the exact relative sensitivity of $k_"eff"$ to parameter $sigma_p$ is:
$ S_(k,p) = sigma_p k frac(chevron.l phi^*\, (k^(-1) partial_p F - partial_p M) phi chevron.r, chevron.l phi^*\, F phi chevron.r). $

For a bilinear flux response ratio $R(phi) = chevron.l s_1\, phi chevron.r / chevron.l s_2\, phi chevron.r$, `solve_gpt_response_ratio_sensitivity` solves the deflated singular generalized-adjoint equation
$ (M^top - k^(-1) F^top) Gamma^* = frac(s_1, chevron.l s_1\, phi chevron.r) - frac(s_2, chevron.l s_2\, phi chevron.r), quad chevron.l Gamma^*\, F phi chevron.r = 0, $
separating direct and indirect (flux-perturbation) sensitivity components.

== Sandwich Propagation & `GLLS` Assimilation

Given a relative sensitivity matrix $S in RR^(m times p)$, a symmetric positive-definite prior relative parameter covariance $C_x in RR^(p times p)$, an experimental relative covariance $C_e in RR^(m times m)$, and relative `C - E` residuals $d in RR^m$, the prior response covariance follows the sandwich rule $C_R = S C_x S^top$. Defining the innovation matrix $V = S C_x S^top + C_e + epsilon I$, the `GLLS` update yields:
$ delta hat(x)_"post" = C_x S^top V^(-1) d, quad C_"post" = C_x - C_x S^top V^(-1) S C_x, $
with posterior residuals $d_"post" = d - S delta hat(x)_"post"$ and consistency diagnostics:
$ chi^2_"prior" = d^top V^(-1) d, quad chi^2_"exp,post" = d_"post"^top C_e^(-1) d_"post", quad chi^2_"param,post" = delta hat(x)_"post"^top C_x^(-1) delta hat(x)_"post". $

= Multi-Library `C - E` Matrix Schema

@tab:m35-ce-schema summarizes the emitted `multilib_ce_matrix.csv` structure produced by `atome-sfr-bench multilib-glls-study <out_dir>`.

#figure(
  table(
    columns: (1.55fr, 0.55fr, 0.9fr, 0.85fr, 0.85fr, 0.85fr, 0.85fr),
    align: (left, center, left, center, center, center, center),
    table.header(
      [*Benchmark ID*], [*Domain*], [*Observable*], [*JEFF-3.3*], [*JEFF-4.0*], [*ENDF/B-VIII.1*], [*JENDL-5*],
    ),
    [`synth_core_blanket_keff`], [SFR], [`keff`], [`+0.011801` (synth)], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)],
    [`synth_core_blanket_ratio_r`], [SFR], [`spectral_ratio`], [`-0.009171` (synth)], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)],
    [`spx_startup_aro`], [SFR], [`keff`], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)],
    [`phenix_crw_bank`], [SFR], [`crw_worth_pcm`], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)],
    [`pwr_tmi_pin_cell`], [PWR], [`keff`], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)],
    [`htgr_pebble_unit`], [HTGR], [`doppler_pcm_k`], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)], [`NA` (pending)],
  ),
  caption: [Multi-library `C - E` matrix schema (`multilib_ce_matrix.csv`). Rows tagged `(synth)` exercise the offline 4-state CSR `GPT`/`GLLS` solver; rows tagged `(pending)` await external evaluated nuclear-data archive runs.],
) <tab:m35-ce-schema>

= Offline `GPT` + `GLLS` Verification Results

Running `atome-sfr-bench multilib-glls-study` on the coupled 2-region, 2-group (4-state CSR) fast-core/blanket test problem produces $k_"eff" = 1.05750205$, nominal core/blanket thermal flux ratio $R = 1.39527535$, and generalized-adjoint orthogonality error $8.420 times 10^(-18)$ (well below the $10^(-10)$ gate).

== Parameter Sensitivity & Prior-vs-Posterior Uncertainty

@tab:m35-glls-params compares prior and posterior $1 sigma$ relative parameter uncertainties alongside exact `GPT` sensitivities and posterior shifts.

#figure(
  table(
    columns: (1.45fr, 0.9fr, 0.9fr, 0.85fr, 0.85fr, 0.8fr, 0.95fr),
    align: (left, right, right, right, right, right, right),
    table.header(
      [*Parameter*], [*$S_(k,p)$*], [*$S_(R,p)$*], [*Prior $sigma$*], [*Post. $sigma$*], [*Red. (%)*], [*$delta hat(x)_"post"$*],
    ),
    [`core_sig_a_g0`], [$-0.2374$], [$-0.0293$], [`0.025000`], [`0.019358`], [`22.568`], [$-7.938 times 10^(-3)$],
    [`core_sig_a_g1`], [$-0.6399$], [$-0.5387$], [`0.020881`], [`0.005264`], [`74.791`], [$-9.392 times 10^(-3)$],
    [`core_nu_sf_g1`], [$+0.7542$], [$+0.0932$], [`0.019105`], [`0.008016`], [`58.041`], [$+1.392 times 10^(-3)$],
    [`blanket_sig_a_g1`], [$-0.1271$], [$+0.6814$], [`0.030480`], [`0.008208`], [`73.070`], [$-1.660 times 10^(-2)$],
  ),
  caption: [Prior vs. posterior parameter uncertainties and discrete-adjoint `GPT` sensitivities (`glls_assimilation_summary.csv`). Every parameter exhibits strict variance reduction under correlated SPD prior $C_x = L L^top$.],
) <tab:m35-glls-params>

== Observable Uncertainty & $chi^2$ Diagnostics

@tab:m35-chi2 reports integral-observable uncertainty reduction via sandwich propagation and the global `GLLS` consistency metrics.

#figure(
  table(
    columns: (1.8fr, 1.0fr, 1.0fr, 1.6fr),
    align: (left, right, right, left),
    table.header(
      [*Metric*], [*Prior*], [*Posterior*], [*Note*],
    ),
    [$sigma(k_"eff")$ [pcm]], [`2087.48`], [`247.40`], [$88.1%$ reduction via sandwich rule],
    [$sigma(R)$ [relative]], [`0.024056`], [`0.005807`], [$75.9%$ reduction on spectral ratio],
    [$chi^2_"exp"$], [`25.5443`], [`0.0339`], [Residual drops below experimental noise],
    [$chi^2_"prior"$ / $chi^2_"param,post"$], [`0.6023`], [`0.5684`], [$chi^2_"prior" = chi^2_"exp,post" + chi^2_"param,post"$],
    [Mean variance ratio], [`1.0000`], [`0.2279`], [`mean(C_post[i,i] / C_x[i,i])`],
  ),
  caption: [Integral observable uncertainty reduction and `chi^2` consistency summary (`glls_chi2_metrics.csv`).],
) <tab:m35-chi2>

#contract-box("Exact Chi-Squared Identity Verification")[
  The computed diagnostic metrics satisfy the exact Gauss-Markov identity:
  $ chi^2_"exp,post" + chi^2_"param,post" = 0.033911 + 0.568390 = 0.602301 = chi^2_"prior". $
]

= Reproduction & Verification Commands

```bash
# Run multi-library schema & GPT/GLLS study
cargo run -p atome-sfr-bench -- multilib-glls-study export/m35_assimilation

# Run unit tests, doctests, clippy, and compile this report
cargo test -p atome-sfr-bench --lib -- studies_m35
typst compile --root . benchmarks/main_m35_assimilation.typ export/main_m35_assimilation.pdf
```
