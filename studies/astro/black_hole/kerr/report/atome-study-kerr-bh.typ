#import "../../../../../templates/common/template.typ": *

#let shadow-rows = csv("../results/kerr_a998_planck/bardeen_shadow.csv")
#let parity-rows = csv("../results/kerr_a998_planck/parity_summary.csv")
#let bardeen-rows = csv("../results/kerr_a998_planck/oracle_bardeen_shadow.csv")
#let eht-rows = csv("../results/kerr_a998_planck/oracle_eht_gold.csv")

#show: spec-doc.with(
  title: [Rotating Kerr Black Hole #linebreak() Outgoing Kerr--Schild Study],
  subtitle: [Exact 6D Hamiltonian RK4 Geodesics, Bardeen D-Shadow & Covariant Planck Beaming],
  doc-id: "ATOME-STUDY-BH-KERR",
  short-title: "Kerr BH Study",
  version: "v0.2",
  authors: ("atome-project",),
  date: "2026-12-30",
  abstract: [
    This report documents the rotating Kerr black hole study in `studies/astro/black_hole/kerr/`. Consuming `atome-astro::kerr` in horizon-penetrating outgoing Kerr--Schild coordinates (`spin` axis `+y`), the engine integrates exact 6D Hamiltonian null geodesics with 4th-order Runge--Kutta, reproduces Bardeen (1973) equatorial D-shadow asymmetry across spins $a^* in {0.0, 0.6, 0.998}$, evaluates unclamped covariant Planck blackbody emission with Lupton `asinh` tone mapping, and achieves exact `0`-ULP parity between Rust CPU and CUDA C++20 `grrt_kerr.cu`.
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Outgoing Kerr--Schild Formulation

In outgoing Kerr--Schild coordinates with spin axis along $+y$, the inverse metric takes the exact horizon-penetrating form $g^(mu nu) = eta^(mu nu) - 2 H l^mu l^nu$ where $l_mu = (-1, l_x, l_y, l_z)$ and $H = M r^3 / (r^4 + a^2 y^2)$. Unlike ingoing coordinates (which are regular on the future horizon $cal(H)^+$), outgoing Kerr--Schild keeps exterior backward-traced null rays nonsingular right down to $r_+ = M + sqrt(M^2 - a^2)$ with conserved Hamiltonian $cal(H) = 0$ and axial angular momentum $L_y$.

The accretion disk inner edge anchors directly at the exact Bardeen--Press--Teukolsky (1972) prograde innermost stable circular orbit $r_"isco"$ (`1.237 M` at $a^* = 0.998$, `6.000 M` at $a^* = 0$). Exact covariant redshift and relativistic Doppler beaming $g = (-k dot.c u_"obs") / (-k dot.c u_"em")$ shift the local Novikov--Thorne temperature into unclamped Planck radiance $B_lambda (lambda, g T_"emit")$, rendered through Lupton `asinh` stretch (`alpha = 4.0`, `s = 0.17`).

#figure(
  image("../results/kerr_a998_planck/kerr_a998_planck.png", width: 82%),
  caption: [v5 rotating Kerr render at extremal Thorne spin `a* = 0.998` (`480x336`, `16 spp`, `T_peak = 10492 K`, `sha256=6fb7bcac...`). Note the flattened prograde left edge of the Bardeen D-shadow, electric blue-white approaching plasma, unbroken photon ring, and dimmed receding right side.],
) <fig:kerr-planck>

= Spin-Dependent Bardeen (1973) Shadow Verification

#figure(
  kind: table,
  table(
    columns: (0.6fr, 0.8fr, 0.8fr, 0.9fr, 0.9fr, 0.8fr, 0.9fr, 0.9fr),
    align: (right, right, right, right, right, right, right, right),
    table.header([*$a^*$*], [*$r_+ / M$*], [*$r_"isco" / M$*], [*$alpha_"left" / M$*], [*$alpha_"right" / M$*], [*Width*], [*Shift*], [*max $|cal(H)|$*]),
    ..shadow-rows.slice(1).map(r => (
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
  caption: [Equatorial shadow edges and Hamiltonian conservation computed live by `kerr-bh-model --emit-shadow-csv` across Schwarzschild (`a* = 0.0`), *Interstellar* Gargantua (`a* = 0.6`), and extremal Kerr (`a* = 0.998`).],
) <tab:kerr-shadow>

= CPU $arrow.l.r$ CUDA Parity (`grrt_kerr.cu`)

#figure(
  kind: table,
  table(
    columns: (1.5fr, 0.5fr, 0.7fr, 0.5fr, 0.9fr, 0.7fr, 1.2fr),
    align: (left, right, center, right, center, right, left),
    table.header([*Check*], [*$a^*$*], [*Dims*], [*spp*], [*Tone Map*], [*max ULP*], [*red_bits*]),
    ..parity-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(11)),
    )).flatten(),
  ),
  caption: [Exact `0`-ULP agreement between `atome_astro::kerr` CPU and C++20 host emulation of header-free `kernels/grrt_kerr.cu` (`max_abs_diff=0.000e0`, `real=219`, `virtual=1991`, `boundary=59427`, `horizon=23`).],
) <tab:kerr-parity>

= Quantitative External Oracles (Bardeen 1973 \& EHT Gold 2020)

#figure(
  kind: table,
  table(
    columns: (0.7fr, 0.7fr, 1.1fr, 1.1fr, 1.0fr, 1.0fr, 0.6fr),
    align: (right, right, right, right, right, right, center),
    table.header([*$a^*$*], [*Angles*], [*Max Rel Err*], [*RMS Rel Err*], [*$alpha_"left"\/M$*], [*$alpha_"right"\/M$*], [*Pass*]),
    ..bardeen-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
    )).flatten(),
  ),
  caption: [Asymptotic 4-spin Bardeen (1973) shadow contour oracle ($r_"cam" = 10^5 M$, `32` polar angles, gate: `max_rel_err < 1e-4`).],
) <tab:kerr-bardeen-oracle>

#figure(
  kind: table,
  table(
    columns: (0.7fr, 1.0fr, 0.8fr, 0.8fr, 0.8fr, 0.8fr, 0.7fr, 0.8fr, 0.8fr),
    align: (right, right, right, right, right, right, right, right, right),
    table.header([*GHz*], [*Flux*], [*$|m|$*], [*$v$*], [*$d\/M$*], [*$w\/M$*], [*$w\/d$*], [*$|beta_2|$*], [*Viol*]),
    ..eht-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
      raw(r.at(9)),
      raw(r.at(11)),
    )).flatten(),
  ),
  caption: [EHT Gold (2020) / `ipole` polarized cross-benchmark metrics at `86`, `230`, and `345 GHz` (`pw_drift = 5.224e-15`, `faraday_err = 0.0`).],
) <tab:kerr-eht-oracle>

= Reproducibility

*Note (`v0.2.0` L4 Pass 2):* `kerr_grrt` passes the live NVIDIA L4 (`sm_89`) 5-stage certification (`0 B` spills, 4-tool `compute-sanitizer` CLEAN, `benchmarks/results_gpu/l4/astro/cert_summary.csv`), reaching `4.2x` (`kerr_slowlight_flare`), `4.5x` (`kerr_grmhd_mad`), and `3.7x` (`kerr_pol_230ghz`) over tuned Apple M2 CPU Pass 3 (`kerr_grrt` CPU Pass 3 itself achieved `2.08x` at `0`-ULP parity).

```zsh
cargo test -p kerr-bh-model --locked
cargo run -p kerr-bh-model --locked
cargo run -p kerr-bh-model --locked -- --emit-shadow-csv studies/astro/black_hole/kerr/results/kerr_a998_planck/bardeen_shadow.csv
cargo run -p kerr-bh-model --locked -- --emit-oracles studies/astro/black_hole/kerr/results/kerr_a998_planck
typst compile --root . studies/astro/black_hole/kerr/report/atome-study-kerr-bh.typ export/atome-study-kerr-bh.pdf
```
