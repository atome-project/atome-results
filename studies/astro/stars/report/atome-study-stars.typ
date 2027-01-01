#import "../../../../templates/common/template.typ": *

#let tov-rows = csv("../results/track_e_verify/oracle_tov_eos.csv")
#let nl-rows = csv("../results/track_e_verify/oracle_neckel_labs.csv")
#let sn-rows = csv("../results/track_e_verify/oracle_snia_w7.csv")
#let cram-rows = csv("../results/track_e_verify/oracle_cram16_bateman.csv")
#let nic-rows = csv("../results/track_e_verify/oracle_nicer_pulse.csv")

#show: spec-doc.with(
  title: [Track E Stars, Compact Objects & Transients Study],
  subtitle: [Read (2009) TOV, NICER Self-Lensing, Neckel \& Labs 1D RT, Nomoto W7 \& CRAM-16],
  doc-id: "ATOME-STUDY-STARS",
  short-title: "Track E Stars Study",
  version: "v0.2",
  authors: ("atome-project",),
  date: "2026-12-30",
  abstract: [
    This report documents the Track E astrophysics verification study in `studies/astro/stars/`, consuming `atome-astro::oracles::stars`. It covers all five pre-registered literature oracles spanning nuclear-matter TOV neutron stars (`SLy4`, `AP4`, `MPA1`, `H4`), exact 32-point Gauss--Legendre Schwarzschild light bending and Bogdanov (2019) / Beloborodov (2002) NICER waveforms, zero-parameter 1D LTE solar limb darkening (`373.7--850 nm`), coupled CRAM-16 + Arnett (1982) Type Ia `W7` light curves with Sobolev `Si II 6355 Å` line synthesis, and CRAM-16 vs. exact Bateman radioactive decay.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Piecewise-Polytropic TOV Neutron Stars (Read et al. 2009)

The TOV solver integrates the exact relativistic hydrostatic equilibrium equations using the 4-segment `SLy` low-density crust from Read et al. (2009) Table II matched continuously to the 3-piece core (`p_cut = 1.0e14 dyn cm^-2`, adaptive `dr`, 45-point `M(R)` curve).

#figure(
  kind: table,
  table(
    columns: (0.8fr, 0.9fr, 0.8fr, 0.9fr, 0.9fr, 0.8fr, 0.9fr, 0.6fr),
    align: (left, right, right, right, right, right, right, center),
    table.header([*EOS*], [*$M_"max"$*], [*Ref*], [*Rel Err*], [*$R_{1.4}$ (km)*], [*Ref*], [*Rel Err*], [*Pass*]),
    ..tov-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
      raw(r.at(7)),
    )).flatten(),
  ),
  caption: [Piecewise-polytropic TOV residuals against Read et al. (2009) Table III across `SLy4`, `AP4`, `MPA1`, and `H4` (gates: `< 1.5%` on $M_"max"$, `< 2.0%` on $R_{1.4}$).],
) <tab:stars-tov>

= Self-Lensed Millisecond Pulsar (NICER)

Using the singularity-free substitution $x = 1 - y^2$, the exact Schwarzschild light-bending and Shapiro time-delay integrals are evaluated via 32-point Gauss--Legendre quadrature and cross-checked against an independent Binet RK4 ODE integrator (`binet_max_rad_err = 1.323e-9 rad`). The 64-bin normalized waveform matches the Beloborodov (2002) / Bogdanov (2019) reference to `0.2017%` max (`0.1285%` RMS, gate `< 0.5%`), with visible surface fraction `0.7641`.

#figure(
  kind: table,
  table(
    columns: (0.6fr, 0.9fr, 1.1fr, 1.1fr),
    align: (right, right, right, right),
    table.header([*Bin*], [*Phase*], [*Flux (code units)*], [*RVM EVPA (rad)*]),
    ..nic-rows.slice(1).enumerate().filter(((i, _)) => calc.rem(i, 8) == 0).map(((_, r)) => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
    )).flatten(),
  ),
  caption: [Sampled phase-folded self-lensed X-ray flux and Radhakrishnan--Cooke RVM polarization angle (every 8th bin of the 64-bin NICER profile).],
) <tab:stars-nicer>

= Solar Limb Darkening (Neckel \& Labs 1994, 1D LTE RT)

Formal 1D plane-parallel LTE radiative transfer using the Krishna Swamy (1966) solar $T(tau_500)$ relation at IAU 2015 $T_"eff" = 5772 thin "K"$ and John (1988) `H^-` bound-free + free-free opacity ratios reproduces all five Neckel & Labs (1994) Table 1 wavelengths with zero fitted parameters (gate: `max_rms < 0.025`).

#figure(
  kind: table,
  table(
    columns: (1.0fr, 1.0fr),
    align: (right, right),
    table.header([*Wavelength (nm)*], [*RMS Residual*]),
    ..nl-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
    )).flatten(),
  ),
  caption: [Five-wavelength RMS residuals between zero-parameter 1D LTE formal-solution RT and Neckel & Labs (1994) Table 1 polynomials.],
) <tab:stars-nl>

= Type Ia `W7` Light Curve & `Si II 6355 Å` (Nomoto et al. 1984)

Bolometric luminosity couples live `solve_ni56_decay_cram16` abundances into an exact integrating-factor Arnett (1982) diffusion integral (`t_peak = 18.00 d`, `L_peak = 1.217e43 erg/s`, `arnett_ratio = 1.0062`, `L(60d)/L(40d) = 0.3967`). Sobolev P-Cygni synthesis driven by `w7_ejecta_shell` on a `2 Å` grid places the `Si II 6355 Å` absorption trough at `v_SiII = 10802.9 km/s`.

#figure(
  kind: table,
  table(
    columns: (0.7fr, 1.2fr, 1.1fr, 1.1fr, 1.1fr),
    align: (right, right, right, right, right),
    table.header([*Day*], [*$L_"bol"$ (erg/s)*], [*B proxy*], [*V proxy*], [*R proxy*]),
    ..sn-rows.slice(1).enumerate().filter(((i, _)) => calc.rem(i, 5) == 0).map(((_, r)) => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
    )).flatten(),
  ),
  caption: [Sampled epochs (every 5th row of 40) from the CRAM-16 + Arnett (1982) Type Ia `W7` bolometric and color-proxy light curve.],
) <tab:stars-sn>

= CRAM-16 vs. Exact Bateman Radioactive Decay

#figure(
  kind: table,
  table(
    columns: (0.7fr, 1.0fr, 1.0fr, 1.0fr, 1.0fr, 0.6fr),
    align: (right, right, right, right, right, center),
    table.header([*Day*], [*Max Abs*], [*Rel $L_infinity$*], [*Active Rel*], [*Mass Cons*], [*Pass*]),
    ..cram-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
    )).flatten(),
  ),
  caption: [CRAM-16 `56Ni -> 56Co -> 56Fe` accuracy vs. exact analytical Bateman solution across `0.5--300 d` (gates: `rel_inf < 1e-13`, active `max_rel < 1e-13`, mass-conservation `< 1e-14`). The 8-species r-process chain agrees to `2.40e-15`.],
) <tab:stars-cram>

= Reproducibility

*Note (`v0.2.0` L4 Pass 2):* All four Track E kernels (`stars_photosphere_trace`, `stars_pulsar_trace`, `stars_supernova_trace`, `stars_tde_trace`) pass the live NVIDIA L4 (`sm_89`) 5-stage certification (`0 B` spills, 4-tool `compute-sanitizer` CLEAN, `benchmarks/results_gpu/l4/astro/cert_summary.csv`). Pass 2 shared-memory scene caching delivered `45.73x` on `tde_stream` (`17,696.1 -> 386.9 ms` at `1080p`), `1.31x` on `star_wolf_rayet`, `1.29x` on `snia_w7`, `1.26x` on `kilonova_gw170817`, and `1.24x` on `type_ii_supernova`.

```zsh
cargo test -p stars-model --locked
cargo run -p stars-model --locked
cargo run -p stars-model --locked -- --emit-oracles studies/astro/stars/results/track_e_verify
typst compile --root . studies/astro/stars/report/atome-study-stars.typ export/atome-study-stars.pdf
```
