#import "../../../../../templates/common/template.typ": *

#let a100-rows = csv("../results/a100_18k_imax/run_meta.csv")
#let parity-rows = csv("../results/planck_render/parity_summary.csv")
#let oracle-rows = csv("../results/planck_render/oracle_schwarzschild_shadow.csv")

#show: spec-doc.with(
  title: [Schwarzschild Black Hole #linebreak() 3D Woodcock Radiative Transfer Study],
  subtitle: [Unclamped Planck Blackbody Emission, Lupton `asinh` Stretch & A100-80GB 18K True IMAX],
  doc-id: "ATOME-STUDY-BH-SCHW",
  short-title: "Schwarzschild BH Study",
  version: "v0.2",
  authors: ("atome-project",),
  date: "2026-12-30",
  abstract: [
    This report documents the non-rotating Schwarzschild black hole (`r_s = 2M`) study in `studies/astro/black_hole/schwarzschild/`. Consuming `atome-astro` atop the verified `atome-mc-kernel` Woodcock delta-tracking substrate, the renderer traces curved null geodesics through a 3D Novikov--Thorne turbulent accretion disk and optically thin hot corona with provably conservative analytic majorants, unclamped Liouville-invariant Planck blackbody emission, Lupton `asinh` HDR tone mapping, `0`-ULP CPU $arrow.l.r$ CUDA C++20 parity (`grrt_woodcock.cu`), and a live `18000x12588` True IMAX benchmark on `NVIDIA A100-SXM4-80GB` (`sm_80`).
  ],
  compact-layout: true,
  list-of-figures: false,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

= Relativistic Medium & Radiative Transfer

The `SchwarzschildDiskCorona` participating medium models a geometrically thin, optically thick turbulent accretion disk ($r_"in" = 2 r_s$, $r_"out" = 14 r_s$, peak extinction $sigma_0 = 14.0$) embedded in a spherical hot corona ($1.35 r_s < r < 4.5 r_s$, $sigma_"corona" = 0.0014$, albedo $0.08$, Henyey--Greenstein asymmetry $g = 0.48$). An exact triangle-inequality segment majorant guarantees $Sigma_"maj" >= Sigma_t$ along every geodesic chord for unbiased Woodcock null-collision tracking without heap allocations.

In v5, artificial upper clamping on disk blackbody emission was removed in favor of exact Liouville-invariant Planck spectral radiance $B_lambda (lambda, T_"obs")$ evaluated at visible sRGB effective wavelengths $(650, 540, 450) thin "nm"$ (normalized so $6000 thin "K"$ emits $[1, 1, 1]$) with $T_"obs" = T_"emit" dot g_"grav" dot g_"Doppler"$. High dynamic range is compressed via Lupton et al. (2004) `asinh` stretch ($alpha = 4.0$, $s = 0.17$), preserving Planckian color from warm outer amber to cool Doppler-boosted inner white-blue.

#figure(
  image("../results/planck_render/schwarzschild_planck.png", width: 82%),
  caption: [v5 unclamped Planck + Lupton `asinh` Schwarzschild render (`480x336`, `16 spp`, `seed=0xb1ac401e`, `sha256=34f0513f...`). Unbroken `n=1` photon ring, opaque front equatorial lip, and circular event-horizon shadow; faint warm speckles inside the shadow are single real collisions in the optically thin foreground corona at `16 spp`.],
) <fig:schw-planck>

= CPU $arrow.l.r$ CUDA Parity Verification

#figure(
  kind: table,
  table(
    columns: (1.5fr, 0.7fr, 0.6fr, 0.8fr, 0.7fr, 1.3fr),
    align: (left, center, right, center, right, left),
    table.header([*Check*], [*Dims*], [*spp*], [*Tone Map*], [*max ULP*], [*red_bits*]),
    ..parity-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(10)),
    )).flatten(),
  ),
  caption: [Verified `0`-ULP parity between Rust CPU and live CUDA C++20 `grrt_woodcock.cu` host emulation (`opgraph`, `max_abs_diff=0.000e0`) and the v5 Planck render digest.],
) <tab:schw-parity>

#figure(
  image("../results/a100_18k_imax/parity_triptych.png", width: 96%),
  caption: [Live A100-SXM4-80GB 3-panel parity triptych (`512x384`, `8 spp`): CPU | GPU | `100x` residual. Identical PPM SHA-256 (`559d7de6...`) and `red_bits` (`0x40e6e5c0916b3e5e`), yielding `334.33x` GPU speedup (`0.0731 s` vs. `24.4348 s`).],
) <fig:schw-triptych>

= A100-SXM4-80GB True IMAX 18K Benchmark

All `8/8` `compute-sanitizer` runs (`memcheck`, `racecheck`, `synccheck`, `initcheck` on both `atome-mc-cuda` and `atome-astro-rt`) reported zero errors and zero hazards, with `0 B` register spills. Large binary outputs (`112 MiB` 18K PNG, `4--6 MiB` 4K previews, `41--45 MiB` MP4/GIF orbits) are tracked externally by SHA-256 in `results/a100_18k_imax/SHA256SUMS`.

#figure(
  kind: table,
  table(
    columns: (1.0fr, 1.0fr, 0.6fr, 0.8fr, 0.8fr, 0.9fr, 0.9fr),
    align: (left, center, right, right, right, right, right),
    table.header([*Stage*], [*Dims*], [*spp*], [*Wall (s)*], [*Render (s)*], [*Mrays/s*], [*RSS (KB)*]),
    ..a100-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
      raw(r.at(7)),
    )).flatten(),
  ),
  caption: [Measured `NVIDIA A100-SXM4-80GB` (`sm_80`, `astro_a100_20261227_1812`) throughput and peak host memory across parity, convergence, 4K hero, True IMAX 18K (`58B` rays, peak `89.58 Mrays/s`), and 360-frame 1080p orbit.],
) <tab:schw-a100>

= Asymptotic Bardeen (1973) Shadow Oracle ($a^* = 0$)

#figure(
  kind: table,
  table(
    columns: (0.7fr, 0.7fr, 1.1fr, 1.1fr, 1.0fr, 1.0fr, 0.6fr),
    align: (right, right, right, right, right, right, center),
    table.header([*$a^*$*], [*Angles*], [*Max Rel Err*], [*RMS Rel Err*], [*$alpha_"left"\/M$*], [*$alpha_"right"\/M$*], [*Pass*]),
    ..oracle-rows.slice(1).map(r => (
      raw(r.at(0)),
      raw(r.at(1)),
      raw(r.at(2)),
      raw(r.at(3)),
      raw(r.at(4)),
      raw(r.at(5)),
      raw(r.at(6)),
    )).flatten(),
  ),
  caption: [Asymptotic shadow contour check at $r_"cam" = 10^5 M$ against exact Schwarzschild radius $3 sqrt(3) M$ (`oracle_schwarzschild_shadow.csv`, gate: `max_rel_err < 1e-4`).],
) <tab:schw-oracle>

= Reproducibility

*Note (`v0.2.0` L4 Pass 2):* All `10/10` `atome-astro` CUDA kernels also pass the live NVIDIA L4 (`sm_89`) 5-stage certification (`0 B` spills, 4-tool `compute-sanitizer` CLEAN, `11/11` oracles PASS; `benchmarks/results_gpu/l4/astro/cert_summary.csv`), achieving `3.7x` speedup on `schwarzschild_grrt` (`256x144`, `54.57 ms`) over tuned Apple M2 CPU Pass 3.

```zsh
cargo test -p schwarzschild-bh-model --locked
cargo run -p schwarzschild-bh-model --locked
cargo run -p schwarzschild-bh-model --locked -- --emit-oracles studies/astro/black_hole/schwarzschild/results/planck_render
typst compile --root . studies/astro/black_hole/schwarzschild/report/atome-study-schwarzschild-bh.typ export/atome-study-schwarzschild-bh.pdf
```
