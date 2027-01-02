#import "../../../../../templates/common/template.typ": *
#import "../../../../../templates/common/notation.typ": *

#show: spec-doc.with(
  title: [Multiphysics Verification #linebreak() and Full-Core Simulation #linebreak() of the Superphénix Fast Reactor],
  subtitle: [Code Verification, 3D Transport & Nodal Acceleration, 919-Assembly Neutronics, Depletion, Multi-Scale Thermal-Hydraulics & Uncertainty Quantification],
  doc-id: "ATOME-REPORT-01",
  short-title: "Superphénix Multiphysics Verification & Simulation Monograph",
  version: "v0.2.0",
  metadata-line: [ATOME-REPORT-01 (v0.2.0 / snapshot report-superphenix-v0.2.0) #sym.dot.c Verification & Simulation Monograph],
  authors: ("Ugo Gosso",),
  date: "2027-01-02",
  abstract: [
    This monograph presents a multiphysics code-verification and full-core simulation study of large MOX-fueled Sodium-Cooled Fast Reactors (SFRs) anchored on the $3.0 thin "GW"_"th"$ 919-assembly Superphénix core @ponomarev2022_p1 @garcia2019. All tables and figures derive from the frozen `v0.2.0` *Atome* solvers (`atome-core@988a7a24`, `atome-nuclear@0f63afd7`, `atome-results@3adc2ce5`) executed in two SHA-256-verified campaigns (`GPU Extreme`, `NVIDIA RTX PRO 6000 Blackwell`, `16/16 PASS`; `CPU Standard`, `10/10 PASS`) and linked to this source via annotated Git tag `report-superphenix-v0.2.0`. Synthetic verification fixtures (Chapters 2, 3.3, 4.1--4.2, 5.1, 6.1--6.3, 7.1, 7.4) are kept distinct from full-core `22`-nuclide `JEFF-3.3` `33`-group demonstrations (Chapters 3.1--3.2, 4.3, 5.3, 6.4, 7.2--7.3, 8, 9.2).

    Key full-core results include `300-EFPD` 3D burnup (`19.58 s`, `BR = 1.0278`), whole-core `117,493`-pin / `237,318`-subchannel Tier 2b thermal-hydraulics (`3.22 GiB` VRAM), faster-than-real-time 3D `100 s` `CRW`/`ULOF` transients (`2.71`#sym.times/`3.08`#sym.times RT), `93`-replica `JEFF-3.3` Wilks `95/95` steady ensembles, 7-SA Tier 3 Voronoi pin cutouts, and `10/10` FP64 CPU-oracle parity ($Delta #keff = 4.22 times 10^(-15)$). This report addresses numerical verification, conservation, cross-architecture equivalence, and parametric UQ; independent external physical validation and regulatory qualification lie outside this standalone bundle.
  ],
  nomenclature: [
    #set text(size: 7.8pt)
    #set par(leading: 0.48em, spacing: 0.55em)
    #set table(inset: (x: 4.5pt, y: 2.6pt))
    == Core Symbols & Units
    #table(
      columns: (1.15fr, 2.55fr, 1.05fr),
      align: (left, left, left),
      table.header([*Symbol*], [*Definition / Physical Meaning*], [*Units*]),
      [$#keff, #keffAdj$], [Forward and discrete-adjoint effective multiplication factors], [dimensionless],
      [$rho, Delta rho$], [Reactivity $(1 - 1\/#keff) times 10^5$ and reactivity shift], [pcm ($10^(-5)$)],
      [$#beff, #LambdaGen$], [Adjoint-weighted effective delayed fraction and prompt generation time], [pcm, s],
      [$phi_(0,g), phi_(2,g), hat(phi)_(0,g)$], [Scalar, second-order #SP3, and composite zeroth ($phi_(0,g) + 2 phi_(2,g)$) group fluxes], [$"cm"^(-2) dot.op "s"^(-1)$],
      [$D_(0,g), D_(2,g)$], [#SP3 diffusion coefficients $1\/(3 Sigma_("tr",g))$ and $9\/(35 Sigma_(t 3,g))$], [cm],
      [$K_D$], [Fuel Doppler constant $Delta rho \/ ln(T_2 \/ T_1)$], [pcm],
      [$#BR, #IBG, #EBG$], [Breeding ratio ($1 + #IBG + #EBG$), core internal and blanket external gains], [dimensionless],
      [$k, g, h$], [Stationary `KGH` coefficients for $Delta T_"in"$, $Delta(Delta T_c)$, and $Delta P \/ P_0$], [pcm/K, pcm/K, pcm/%],
      [$T_"f,max", T_"ci,max", T_"Na", Delta T_"sub"$], [Peak fuel, inner clad, coolant sodium, and boiling subcooling temperatures], [K],
      [$r_s$], [Spearman rank correlation coefficient (`N = 93` ensemble)], [dimensionless],
      [$P_"1s", P_"2s"$], [Exact nonparametric Wilks one-sided and two-sided coverage probabilities], [dimensionless / %],
      [`EFPD`, `GWd/tHM`], [Effective full-power days and specific heavy-metal burnup], [d, GWd/tHM],
    )
    #v(0.7em)
    == Solver, Library & Reactor Acronyms
    #table(
      columns: (0.95fr, 3.80fr),
      align: (left, left),
      table.header([*Acronym*], [*Meaning*]),
      [`SP3`, `FVM`, `NEM`], [Simplified $P_3$ angular transport; Finite Volume Method; Trigonal-$Z$ Nodal Expansion Method],
      [`odCMFD`], [Optimally damped Coarse-Mesh Finite Difference acceleration],
      [`PCQM`, `BDF-2`], [Predictor--Corrector Quasi-Static Method; 2nd-order Backward Differentiation Formula],
      [`CRAM-16`], [16th-order Chebyshev Rational Approximation Method for Bateman depletion],
      [`JEFF-3.3`, `PCHIP`, `SPH`], [Evaluated nuclear data library; monotonic interpolation; Superhomogenization equivalence],
      [`CMP`, `C1D`, `Nominal`], [Canonical 919-assembly Superphénix start-up core loading configurations],
      [`SCP`, `SAC`, `DIMEP`], [Main control rods (`21`); backup shutdown rods (`3`); steel start-up diluent assemblies (`18`)],
      [`ACLP`, `CRDL`], [Above-core load-pad flowering; control-rod driveline thermal expansion],
      [`CRW`, `ULOF`, `NRI`], [Control-rod withdrawal; unprotected loss of flow; negative reactivity insertion],
      [`BEPU`, `SRS`, `i.i.d.`], [Best-Estimate Plus Uncertainty; Simple Random Sampling; independent identically distributed],
      [`ATG`, `PAV-TT`], [Arithmetic Tensor Geometry; Positivity-preserving Adaptive Variational Tensor-Train],
      [`TDMA`, `CSR`, `SoA`], [Tridiagonal Matrix Algorithm; Compressed Sparse Row; Structure-of-Arrays],
      [`HAL`], [Hyper Articles en Ligne open scientific archive],
    )
  ],
  compact-layout: true,
  list-of-figures: true,
  list-of-tables: true,
  chapter-pagebreaks: false,
  compact-frontmatter: true,
  chapter-banners: true,
)

// ============================================================================
// FORMATTING HELPERS (pure ASCII + native Typst symbols; box-wrapped numbers)
// ============================================================================
#let fmt-int-str(s) = {
  let n = s.len()
  if n <= 3 {
    s
  } else {
    let out = ""
    for i in range(n) {
      if i > 0 and calc.rem(n - i, 3) == 0 {
        out = out + ","
      }
      out = out + s.at(i)
    }
    out
  }
}

#let fint(val) = {
  let n = int(calc.round(float(val)))
  let neg = n < 0
  let s = fmt-int-str(str(calc.abs(n)))
  if neg { box[#sym.minus#s] } else { box[#s] }
}

#let fnum(val, dec: 2, plus: false) = {
  let x = float(val)
  let neg = x < 0.0
  let ax = calc.abs(x)
  let p = int(calc.pow(10, dec))
  let rounded = int(calc.round(ax * float(p)))
  let is-zero = rounded == 0
  let sign = if neg and not is-zero {
    sym.minus
  } else if plus and not is-zero {
    "+"
  } else {
    ""
  }
  if dec == 0 {
    box[#sign#fmt-int-str(str(rounded))]
  } else {
    let ipart = calc.quo(rounded, p)
    let fpart = calc.rem(rounded, p)
    let fs = str(fpart)
    let fpad = "0" * (dec - fs.len()) + fs
    box[#sign#fmt-int-str(str(ipart)).#fpad]
  }
}

#let snum(val, sig: 3, plus: false) = {
  let x = float(val)
  if x == 0.0 {
    box[0]
  } else {
    box(sci(val, sig: sig, plus: plus))
  }
}

#let kv-map(rows) = {
  let d = (:)
  for i in range(1, rows.len()) {
    let r = rows.at(i)
    d.insert(r.at(0), r.at(1))
  }
  d
}

#let has-output-row(rows, key) = {
  let found = false
  for i in range(1, rows.len()) {
    if rows.at(i).at(0) == key { found = true }
  }
  found
}

#let find-output-row(rows, key) = {
  let out = rows.at(1)
  for i in range(1, rows.len()) {
    if rows.at(i).at(0) == key { out = rows.at(i) }
  }
  out
}

#let spearman-of(rows, output-key, param-name) = {
  let hdr = rows.at(0)
  let row = find-output-row(rows, output-key)
  let col = "spearman_" + param-name
  let val = "0.0"
  for j in range(hdr.len()) {
    if hdr.at(j) == col { val = row.at(j) }
  }
  val
}

#let top-spearman(rows, row) = {
  let hdr = rows.at(0)
  let best-name = "none"
  let best-val = 0.0
  for j in range(hdr.len()) {
    let h = hdr.at(j)
    if h.starts-with("spearman_") {
      let v = float(row.at(j))
      if calc.abs(v) >= calc.abs(best-val) {
        best-val = v
        best-name = h.trim("spearman_", at: start)
      }
    }
  }
  [#raw(best-name) (#fnum(str(best-val), dec: 2, plus: true))]
}

#let sym-gpu = text(fill: rgb("#1d4ed8"), weight: "bold")[#sym.diamond.filled]
#let sym-cpu = text(fill: rgb("#d97706"), weight: "bold")[#sym.circle.filled]

// ============================================================================
// AUTHORITATIVE v0.2.0 PUBLIC DRIVE DATA ROOTS (SHA-256 verified)
// ============================================================================
#let gpu-root = "../results/v0.2.0/gpu/"
#let cpu-root = "../results/v0.2.0/cpu/"
#let rag-root = gpu-root + "report_assets_gpu/"
#let cra-root = cpu-root + "report_assets/"

// Provenance & Suite Summaries
#let gpu-suite-rows = csv(rag-root + "m0_m8_suite.csv")
#let gpu-prec = kv-map(csv(rag-root + "precision_config.csv"))
#let cpu-prec = kv-map(csv(cra-root + "precision_config.csv"))
#let gpu-run-meta = csv(rag-root + "run_meta.csv").at(1)
#let cpu-run-meta = csv(cra-root + "th_demo/run_meta.csv").at(1)

#let find-suite-row(stage) = {
  let out = gpu-suite-rows.at(1)
  for i in range(1, gpu-suite-rows.len()) {
    if gpu-suite-rows.at(i).at(0) == stage { out = gpu-suite-rows.at(i) }
  }
  out
}

#let hw-strip-gpu(stage-label, wall-s, vram-mib: "N/A", bw-gbps: "N/A", note: none) = {
  block(
    width: 100%,
    breakable: false,
    inset: (x: 8pt, y: 4.5pt),
    above: 3.5pt,
    below: 5pt,
    radius: 3pt,
    fill: luma(248),
    stroke: (left: 2.5pt + rgb("#1d4ed8"), rest: 0.5pt + luma(210)),
    text(size: 7.9pt)[
      #sym-gpu *G4-CUDA (`Extreme`)* #sym.dot.c *Stage:* #raw(stage-label)
      #sym.dot.c *Solver:* #fnum(wall-s, dec: 2) s
      #if vram-mib != "N/A" [ #sym.dot.c *VRAM:* #fnum(vram-mib, dec: 1) MiB]
      #if bw-gbps != "N/A" [ #sym.dot.c *Kernel BW:* #fnum(bw-gbps, dec: 1) GB/s]
      #if note != none [ #sym.dot.c #note]
    ],
  )
}

#let hw-strip-cpu(stage-label, wall-s, note: none) = {
  block(
    width: 100%,
    breakable: false,
    inset: (x: 8pt, y: 4.5pt),
    above: 3.5pt,
    below: 5pt,
    radius: 3pt,
    fill: luma(248),
    stroke: (left: 2.5pt + rgb("#d97706"), rest: 0.5pt + luma(210)),
    text(size: 7.9pt)[
      #sym-cpu *CPU-STD (`Standard`)* #sym.dot.c *Stage:* #raw(stage-label)
      #sym.dot.c *Solver:* #fnum(wall-s, dec: 2) s
      #if note != none [ #sym.dot.c #note]
    ],
  )
}

// Chapter 2--6 Datasets (GPU Extreme CSVs)
#let kr = csv(rag-root + "eigen_demo/kinetics.csv").at(1)
#let breeding-rows = csv(rag-root + "deplete_demo/breeding.csv")
#let ts-rows = csv(rag-root + "deplete_demo/timeseries.csv")
#let th-summary = csv(rag-root + "th_demo/th_summary.csv").at(1)
#let th-channels = csv(rag-root + "th_demo/channels.csv")
#let trans-summary = csv(rag-root + "transient_demo/transient_summary.csv").at(1)
#let kgh-summary = csv(rag-root + "kgh_bench/kgh_summary.csv").at(1)
#let m7a-card = csv(rag-root + "m7a_scorecard/scorecard.csv").at(1)
#let spx-summary = csv(rag-root + "m7a_scorecard/spx_startup/spx_startup_summary.csv").at(1)
#let spx-pin-recon = csv(rag-root + "m7a_scorecard/spx_startup/spx_pin_recon_summary.csv")
#let oecd-cores = csv(rag-root + "m7a_scorecard/oecd_burnup/oecd_cores_summary.csv")
#let phenix-summary = csv(rag-root + "m7a_scorecard/phenix_crw/phenix_crw_summary.csv").at(1)
#let m7b-summary = csv(rag-root + "m7b_bench/m7b_summary.csv").at(1)
#let m7b-conv-rows = csv(rag-root + "m7b_bench/m7b_convergence.csv")
#let m7b-cmfd-rows = csv(rag-root + "m7b_bench/m7b_cmfd_bench.csv")
#let m7b-cusp-rows = csv(rag-root + "m7b_bench/m7b_cusping_scurve.csv")
#let m7b-cusp-max-art = calc.max(..range(1, m7b-cusp-rows.len()).map(i => float(m7b-cusp-rows.at(i).at(5))))
#let sec-nz = int(int(m7b-summary.at(20)) / (int(m7b-summary.at(19)) * 24))
#let sec-hex1-cells = int(m7b-summary.at(19)) * sec-nz
#let sec-tri1-cells = int(m7b-summary.at(19)) * 6 * sec-nz
#let cont-nz = int(int(m7b-summary.at(63)) / (int(m7b-summary.at(19)) * 6))
#let cont-cells = int(m7b-summary.at(63))

// Depletion checkpoint sampling (<= 13 rows)
#let deplete-n-states = breeding-rows.len() - 1
#let deplete-stride = if deplete-n-states <= 13 { 1 } else { int(calc.ceil((deplete-n-states - 1) / 12)) }
#let deplete-indices = {
  let idxs = ()
  let i = 1
  while i < breeding-rows.len() {
    idxs.push(i)
    i += deplete-stride
  }
  if idxs.last() != breeding-rows.len() - 1 {
    idxs.push(breeding-rows.len() - 1)
  }
  idxs
}

// Chapter 4.3 & 6.4 Full-Core 3D 33G JEFF-3.3 Benchmarks
#let dep3d-gpu = csv(gpu-root + "deplete_3d/deplete_3d_summary.csv").at(1)
#let dep3d-gpu-meta = csv(gpu-root + "deplete_3d/run_meta.csv").at(1)
#let dep3d-cpu = csv(cpu-root + "deplete_3d/deplete_3d_summary.csv").at(1)
#let tr3d-gpu-rows = csv(gpu-root + "transient_3d/transient_3d_summary.csv")
#let tr3d-gpu-meta = csv(gpu-root + "transient_3d/run_meta.csv").at(1)
#let tr3d-cpu-rows = csv(cpu-root + "transient_3d/transient_3d_summary.csv")

// Chapter 5.2 & 5.3 Subchannel Zoom & Full-Core GPU Coupling
#let m8a-summary = csv(rag-root + "m8a_bench/m8a_summary.csv").at(1)
#let m8a-zoom-rows = csv(rag-root + "m8a_bench/m8a_zoom_assemblies.csv")
#let m8a-hot-row = m8a-zoom-rows.at(1)
#let m8b-kv = kv-map(csv(rag-root + "m8b_summary.csv"))

// Chapter 7 BEPU & ATG Datasets
#let m8c-sum-rows = csv(rag-root + "m8c_bench/m8c_summary.csv")
#let m8c-scurve-row = csv(rag-root + "m8c_bench/scurve/scurve_summary.csv").at(1)
#let m8c-steady-rows = csv(rag-root + "m8c_bench/steady/summary.csv")
#let m8c-steady-nom = csv(rag-root + "m8c_bench/steady/nominal.csv").at(1)
#let m8c-steady-k-nom = float(m8c-steady-nom.at(0))
#let m8c-steady-k-std-pcm = float(find-output-row(m8c-steady-rows, "k_hot").at(4)) * 1.0e5
#let m8c-steady-rho-std-pcm = m8c-steady-k-std-pcm / (m8c-steady-k-nom * m8c-steady-k-nom)
#let m8c-crw-rows = csv(rag-root + "m8c_bench/transient_crw/summary.csv")
#let m8c-ulof-rows = csv(rag-root + "m8c_bench/transient_ulof/summary.csv")

#let hero-a-tel = csv(gpu-root + "bepu_regime_a/g4_hero_telemetry.csv").at(1)
#let hero-b-tel = csv(gpu-root + "bepu_regime_b/g4_hero_telemetry.csv").at(1)
#let hero-a-par = csv(gpu-root + "bepu_regime_a/parity_check.csv").at(1)
#let hero-b-par = csv(gpu-root + "bepu_regime_b/parity_check.csv").at(1)
#let hero-a-rows = csv(gpu-root + "bepu_regime_a/summary.csv")
#let hero-b-rows = csv(gpu-root + "bepu_regime_b/summary.csv")
#let hero-a-nom = csv(gpu-root + "bepu_regime_a/nominal.csv").at(1)
#let hero-b-nom = csv(gpu-root + "bepu_regime_b/nominal.csv").at(1)
#let hero-a-ovh = float(hero-a-tel.at(18)) - float(hero-a-tel.at(19)) - float(hero-a-tel.at(20))
#let hero-b-ovh = float(hero-b-tel.at(18)) - float(hero-b-tel.at(19)) - float(hero-b-tel.at(20))
#let hero-a-k-nom = float(hero-a-nom.at(0))
#let hero-b-k-nom = float(hero-b-nom.at(0))
#let hero-a-sk-pcm = float(find-output-row(hero-a-rows, "k_hot").at(4)) * 1.0e5
#let hero-b-sk-pcm = float(find-output-row(hero-b-rows, "k_hot").at(4)) * 1.0e5
#let hero-a-sr-pcm = hero-a-sk-pcm / (hero-a-k-nom * hero-a-k-nom)
#let hero-b-sr-pcm = hero-b-sk-pcm / (hero-b-k-nom * hero-b-k-nom)

// Dynamic cross-tier deltas (m8)
#let dt-na-t2b-vs-t1 = float(find-output-row(hero-a-rows, "t_na_out_max_k").at(3)) - float(find-output-row(m8c-steady-rows, "t_na_out_max_k").at(3))
#let dt-clad-t2b-vs-t1 = float(find-output-row(hero-a-rows, "t_clad_inner_peak_k").at(3)) - float(find-output-row(m8c-steady-rows, "t_clad_inner_peak_k").at(3))
#let dt-clad-t2b-vs-b = float(find-output-row(hero-a-rows, "t_clad_inner_peak_k").at(3)) - float(find-output-row(hero-b-rows, "t_clad_inner_peak_k").at(3))
#let dt-fuel-mean-t2b-vs-t1 = float(find-output-row(hero-a-rows, "t_fuel_peak_k").at(3)) - float(find-output-row(m8c-steady-rows, "t_fuel_peak_k").at(3))
#let dt-fuel-1s-t2b-vs-t1 = float(find-output-row(hero-a-rows, "t_fuel_peak_k").at(7)) - float(find-output-row(m8c-steady-rows, "t_fuel_peak_k").at(7))
#let dt-fuel-2s-t2b-vs-t1 = float(find-output-row(hero-a-rows, "t_fuel_peak_k").at(10)) - float(find-output-row(m8c-steady-rows, "t_fuel_peak_k").at(10))
#let dpin-pct-t2b-vs-t1 = 100.0 * (float(find-output-row(hero-a-rows, "peak_pin_w").at(3)) - float(find-output-row(m8c-steady-rows, "peak_pin_w").at(3))) / float(find-output-row(m8c-steady-rows, "peak_pin_w").at(3))
#let dk-20l-vs-40l-pcm = (float(find-output-row(hero-b-rows, "k_hot").at(3)) - float(find-output-row(m8c-steady-rows, "k_hot").at(3))) * 1.0e5
#let dt-fuel-20l-vs-40l = float(find-output-row(hero-b-rows, "t_fuel_peak_k").at(3)) - float(find-output-row(m8c-steady-rows, "t_fuel_peak_k").at(3))

#let atg-sum-rows = csv(gpu-root + "atg_bench/atg_vs_wave4_summary.csv")

// Chapter 8 Tier 3 Pin Cutouts (v0.2.0 JEFF-3.3 33G PCHIP + 6-point ablation)
#let m9-dir = gpu-root + "pin_cutouts/"
#let m9-meta = csv(m9-dir + "run_meta.csv").at(1)
#let m9-summary-rows = csv(m9-dir + "m9_summary.csv")
#let m9-a = m9-summary-rows.at(1)
#let m9-b = m9-summary-rows.at(2)
#let m9-ab-rows = csv(m9-dir + "m9_ablation_summary.csv")
#let m9-sa-a-rows = csv(m9-dir + "m9_ring4_scp_7sa_sa_comparison.csv")
#let m9-sa-b-rows = csv(m9-dir + "m9_outer_scp_dimep_7sa_sa_comparison.csv")
#let m9-a-496-dt = float(m9-sa-a-rows.at(1).at(7)) - float(m9-sa-a-rows.at(1).at(6))
#let m9-b-t1-mw = range(1, m9-sa-b-rows.len()).map(i => float(m9-sa-b-rows.at(i).at(4))).sum()
#let m9-b-t3-mw = range(1, m9-sa-b-rows.len()).map(i => float(m9-sa-b-rows.at(i).at(5))).sum()
#let m9-b-dpwr-pct = 100.0 * (m9-b-t3-mw - m9-b-t1-mw) / m9-b-t1-mw
#let m9-b-183-dt = float(m9-sa-b-rows.at(3).at(7)) - float(m9-sa-b-rows.at(3).at(6))

// Chapter 9 Parity, Multi-Preset Commissioning & Heterogeneous SPH
#let oracle-rows = csv(gpu-root + "oracle_parity/m8b_oracle_parity.csv")
#let oracle-meta = csv(gpu-root + "oracle_parity/run_meta.csv").at(1)
#let spx-ce-gpu = csv(gpu-root + "spx_ce_bench/spx_ce_summary.csv")
#let spx-ce-cross = csv(gpu-root + "spx_ce_bench/spx_ce_cross_presets.csv")
#let spx-ce-cpu = csv(cpu-root + "spx_ce_bench/spx_ce_summary.csv")
#let spx-ce-gpu-wall = float(spx-ce-gpu.at(1).at(25)) + float(spx-ce-gpu.at(2).at(25)) + float(spx-ce-gpu.at(3).at(25))
#let spx-ce-cpu-wall = float(spx-ce-cpu.at(1).at(25)) + float(spx-ce-cpu.at(2).at(25)) + float(spx-ce-cpu.at(3).at(25))
#let het-sph = csv(cpu-root + "spx_het_sph/spx_het_sph_summary.csv").at(1)

// Suite row lookups for hw-strips
#let sw-viz = find-suite-row("viz_demo")
#let sw-eigen = find-suite-row("eigen_demo")
#let sw-deplete = find-suite-row("deplete_demo")
#let sw-th = find-suite-row("th_demo")
#let sw-trans = find-suite-row("transient_demo")
#let sw-kgh = find-suite-row("kgh_bench")
#let sw-m7a = find-suite-row("m7a_scorecard")
#let sw-m7b = find-suite-row("m7b_bench")
#let sw-m8a = find-suite-row("m8a_bench")
#let sw-m8b = find-suite-row("m8b_bench")
#let sw-m8c-sc = find-suite-row("m8c_scurve")
#let sw-m8c-st = find-suite-row("m8c_steady")
#let sw-m8c-tr = find-suite-row("m8c_transient")

#show figure.where(kind: image): set figure(placement: none)
#show figure.caption: set block(breakable: false, sticky: true)
#set table.header(repeat: true)
#show figure: set block(above: 6.5pt, below: 6.5pt)
#set place(clearance: 8pt)
#set table(inset: (x: 4.5pt, y: 3.3pt))

= Simulation Scope, Mathematical Formulation & Provenance

Simulating a $3.0 thin "GW"_"th"$-class Sodium-Cooled Fast Reactor requires coupling steep fast-spectrum leakage gradients, heterogeneous blanket plutonium breeding, wire-wrapped subassembly thermal-hydraulics, and nonlinear reactivity feedback over timescales spanning milliseconds to years. This monograph (`ATOME-REPORT-01`, `v0.2.0`) documents the numerical convergence, conservation accuracy, cross-architecture equivalence, and parametric uncertainty propagation produced exclusively by the frozen `v0.2.0` release of *Atome* (`atome-core`, `atome-nuclear`, and `atome-results`).

== Provenance, Annotated Tagging & HAL Metadata

To remove any ambiguity between executable solver provenance and document-source revision, this monograph distinguishes two annotated Git references:
- *Frozen Solver Release (`v0.2.0`):* every CSV table and `28` of `29` SVG figures are loaded unmodified from the tagged `v0.2.0` solver outputs (`atome-core@988a7a24`, `atome-nuclear@0f63afd7`, `atome-results@3adc2ce5`); the sole display derivative is @fig:nri-aclp left (`report/assets/spx_nri_step_relaxation_labeled.svg`, SHA-256 `cd8d0311`, checksummed in `report/assets/SHA256SUMS.txt`), a title-only relabeling of the untouched raw Drive SVG (`spx_nri_step_relaxation.svg`, SHA-256 `f0b2dcdf`).
- *Report Snapshot Tag (`report-superphenix-v0.2.0`):* the initial `v0.2.0` code tag on `atome-results` predates this rebuilt monograph (`atome-study-superphenix.typ`). Annotated Git tag #link("https://github.com/atome-project/atome-results/releases/tag/report-superphenix-v0.2.0")[`report-superphenix-v0.2.0`] identifies the exact Typst source, shared template, curated `110`-file `results/v0.2.0/` subset, scoped `SHA256SUMS.txt`, display-derivative checksum manifest, reproduction scripts, and `metadata.yml`; archival integrity is verified against the target commit SHA and released PDF SHA-256 recorded in the GitHub release manifest.

Complete raw outputs (`146` CPU + `164` GPU files, including oracle JSON fixtures, replica dumps, `.atgtt` archives, and logs) reside in the public Google Drive bundle (#link("https://drive.google.com/drive/folders/1JKvuJwnAOd1Zdfr8f2GEAUakV3whKthc")[`superphenix-multiphysics-report`]); input tarballs remain on GitHub Release #link("https://github.com/atome-project/atome-results/releases/tag/v0.2.0")[`atome-results v0.2.0`]. No historical, pre-freeze, or external unarchived runs appear in this document. To reproduce from scratch:

```zsh
bash install_env.sh --gpu   # or --cpu (clones and builds frozen v0.2.0 tags)
INPUT_DIR=./inputs OUT_DIR=./results bash run_gpu.sh   # 16/16 PASS (33m 14s on G4)
INPUT_DIR=./inputs OUT_DIR=./results bash run_cpu.sh   # 10/10 PASS (Standard tier)
git -C atome-results checkout report-superphenix-v0.2.0
make -C atome-results docs-superphenix
```

#block(
  width: 100%,
  breakable: false,
  inset: (x: 8pt, y: 4.5pt),
  above: 4pt,
  below: 5pt,
  radius: 3pt,
  fill: luma(248),
  stroke: (left: 2.5pt + luma(110), rest: 0.5pt + luma(210)),
  text(size: 7.7pt)[
    *HAL Archival Metadata:* ID `ATOME-REPORT-01` #sym.dot.c Author: Ugo Gosso (`contact@atome-project.org`) #sym.dot.c Domain: Physics `[physics]` / Nuclear Reactor Physics / Computational Physics #sym.dot.c License: *CC-BY-4.0* (monograph & cover emblem `templates/assets/logo_atome.svg`, original Atome Project artwork by Ugo Gosso) / *MIT* (source code) #sym.dot.c Snapshot: `report-superphenix-v0.2.0`.
  ],
)

All quantitative tables use fixed-point decimal notation for $O(1)$--$O(10^4)$ physical observables (#keff to `6` decimal places, temperatures and `pcm` to `1`--`2`, percentages to `2`, breeding metrics to `4`, wall times to `1`--`2`), reserving normalized scientific notation strictly for machine-precision residuals, tolerances, and magnitudes below $10^(-2)$ or at least $10^5$. Discrete counts are exact integers.

#block(
  width: 100%,
  breakable: false,
  inset: (x: 8pt, y: 5pt),
  above: 4pt,
  below: 6pt,
  radius: 3pt,
  fill: luma(248),
  stroke: (left: 2.5pt + luma(90), rest: 0.5pt + luma(210)),
  text(size: 8.0pt)[
    *Verified `v0.2.0` Execution Hardware (Public Drive Bundle):*
    - #sym-gpu *G4-CUDA (`Extreme`):* #gpu-run-meta.at(1) #sym.dot.c #gpu-run-meta.at(2) (#gpu-run-meta.at(3) threads, #fnum(gpu-run-meta.at(4), dec: 2) GiB RAM) #sym.dot.c #gpu-run-meta.at(5) (#raw(gpu-run-meta.at(9)), `97,887 MiB`, driver #raw(gpu-run-meta.at(10)), CUDA #raw(gpu-run-meta.at(11)), ECC #raw(gpu-run-meta.at(12))) #sym.dot.c `2027-01-02T05:22:54Z` #sym.dot.c `16/16 PASS` (`failed_count = 0`).
    - #sym-cpu *CPU-STD (`Standard`):* #cpu-run-meta.at(1) #sym.dot.c #cpu-run-meta.at(2) (#cpu-run-meta.at(3) threads, #fnum(cpu-run-meta.at(4), dec: 2) GiB RAM) #sym.dot.c `2027-01-01T18:06:42Z` #sym.dot.c `10/10 PASS` (`failed_count = 0`).
  ],
)

== Governing Equations & Statistical Formulation

Full derivations, algorithmic pseudocode, and interface specifications reside in companion documents `ATOME-SPEC-01` and `ATOME-SPEC-02` (plus `ATOME-GUIDE-01`). For self-contained assessment of Chapters 2--9, the core equations executed by *Atome* `v0.2.0` are summarized below.

*1. Multi-Group #SP3 Transport & `odCMFD` Acceleration.* Writing the composite zeroth moment $hat(phi)_(0,g) = phi_(0,g) + 2 phi_(2,g)$ and diffusion coefficients $D_(0,g) = 1 \/ (3 Sigma_("tr",g))$ and $D_(2,g) = 9 \/ (35 Sigma_(t 3,g))$, the steady-state multi-group #SP3 system @gelbard1960 @brantley2000 solves:
$ -divg (D_(0,g) grad hat(phi)_(0,g)) + Sigma_(r,g) (hat(phi)_(0,g) - 2 phi_(2,g)) = S_(0,g) + chi_(p,g) / #keff F_0, $
$ -divg (D_(2,g) grad phi_(2,g)) + (Sigma_(t 2,g) + 4/5 Sigma_(r,g)) phi_(2,g) - 2/5 Sigma_(r,g) hat(phi)_(0,g) = 2/5 S_(0,g) - 2/5 chi_(p,g) / #keff F_0, $
where $S_(0,g) = sum_(g' eq.not g) Sigma_(s 0, g' -> g) (hat(phi)_(0,g') - 2 phi_(2,g'))$ and $F_0 = sum_(g'=1)^G nu Sigma_(f,g') (hat(phi)_(0,g') - 2 phi_(2,g'))$, closed by $2 times 2$ Marshak boundary operators on vacuum/albedo faces and discrete transposed adjoint operators $(Mmat^T, Fmat^T)$. Coarse-mesh `odCMFD` @zhu2016 enforces fine-to-coarse current equivalence across face $f = (i, j)$ via $J_f = -tilde(D)_f (overline(phi)_j - overline(phi)_i) + hat(D)_f (overline(phi)_j + overline(phi)_i)$.

*2. `PCQM` Kinetics & Stationary `KGH` Balance.* Transient neutronics factorizes the time-dependent flux as $Phi(rvec, E, t) = p(t) Psi(rvec, E, t)$ @dulla2008 subject to adjoint normalization $inner(PhiAdj0, Vmat^(-1) Psi) = c_"norm"$, coupling point-kinetics amplitude equations (8-group delayed precursors, #beff, #LambdaGen) to infrequent implicit shape solves (`Radau IIA` / `BDF-2`). Around a stationary plant state, the linearized reactivity balance reads $Delta rho = k thin Delta T_"in" + g thin Delta(Delta T_c) + h thin (Delta P \/ P_0)$, with $Delta P \/ P_0$ expressed in percent so $h$ carries units of `pcm/%`.

*3. Bateman Depletion (`CRAM-16`) & Breeding Decomposition.* Nuclide transmutation integrates $dv(Nvec, t) = Amat(phi) Nvec$ using the 16th-order Chebyshev rational approximation @isotalo2016 @pusa2016:
$ Nvec(t + Delta t) approx alpha_0 Nvec(t) + 2 RealPart sum_(k=1)^8 alpha_k (Amat(phi) Delta t - theta_k Imat)^(-1) Nvec(t), $
coupled to third-order `LE/QI` or `CE/LI` flux--number-density stepping. Plutonium breeding decomposes as $#BR = 1 + #IBG + #EBG$ (core internal and blanket external breeding gains).

*4. Wire-Wrapped Liquid-Sodium TH & Radial Pin Conduction.* Each axial channel or subchannel satisfies conservative steady/transient liquid-sodium enthalpy balance @fink1995 with Cheng--Todreas friction, turbulent mixing, and peripheral swirl @cheng1986, coupled to 1D cylindrical pellet--gap--cladding radial conduction (`TDMA`, MOX conductivity @carbajo2001, Ross--Stoute gap conductance $#hgap$ @ross1962).

*5. Nonparametric Wilks Tolerance Coverage.* For $N$ independent identically distributed (i.i.d.) ensemble replicas, the exact confidence achieved at population quantile $gamma = 0.95$ is:
$ P_"1s" thin (N, m, gamma) = 1 - sum_(j=0)^(m-1) binom(N, j) (1 - gamma)^j gamma^(N - j), quad P_"2s" thin (N, gamma) = 1 - gamma^N - N (1 - gamma) gamma^(N - 1). $
At $N = 93$, both second-order one-sided ($m = 2$) and simultaneous first-order two-sided ($m = 1$) bounds satisfy $P gt.eq 95.00%$ @wilks1941 @glaeser2008. For an i.i.d. sample of $N = 64$ ($m = 2$), the reference value is only $P_"1s" thin (64, 2, 0.95) = 83.61%$; adaptively screened subsets (#sym.section 7.5) are non-i.i.d. and carry no formal Wilks coverage.

== Verification Boundary, Convergence Summary & Study Roadmap

*Verification vs. Independent Physical Validation.* Numerical verification (machine-precision conservation, discrete adjoint duality, spatial/temporal convergence, and CPU/GPU parity) confirms that *Atome* solves its discrete equations consistently; it does *not* establish physical reactor validity. Independent physical validation (`OpenMC` continuous-energy Monte Carlo cross-codes and calculation-versus-experiment plant comparisons) is outside this standalone `v0.2.0` bundle.

*Measured Discretization Convergence vs. Open Axes.* Within `v0.2.0`: (i) *spatial refinement* is verified on the 7-hex `Tri(1)` axial/radial sweep against `180`-plane & `Tri(4)` (`120,960`-cell) references (Ch. 2.3), on full-core `Hex1`/`Tri(1)`/`Tri(2)` (`18L`/`40L`/`80L`) nodal checks (Ch. 3.3), and via `33G` `20L` vs. `40L` Tier 1 full-core axial sensitivity ($Delta k = #fnum(dk-20l-vs-40l-pcm, dec: 1, plus: true) thin "pcm"$, $Delta T_"f,max" = #fnum(dt-fuel-20l-vs-40l, dec: 1, plus: true) thin "K"$, Secs. 7.2--7.3); (ii) *temporal refinement* is verified by matching adaptive `PCQM` against `4,800`-step `Direct BDF-2` (#fnum(trans-summary.at(5), dec: 4)% peak power, #fnum(trans-summary.at(8), dec: 4)% energy, Ch. 6.2). *Open axes* deferred to future releases are: `1968G` #sym.arrow.r `33G` energy-group collapse sensitivity, depletion step-size convergence on `deplete_3d`, and independent `OpenMC` CE / experimental `C - E` validation inside a self-contained bundle.

@tab:roadmap distinguishes synthetic *verification fixtures* (built-in 1G/2G or `ECCO-33` tables, e.g. $k = 0.2625$ sub-core, $k = 0.7769$ compact `RZ` depletion, $k = 1.3423$ `KGH` fixture) from *full-core production demonstrations* using the live `v0.2.0` 22-nuclide `JEFF-3.3` @plompen2020 Schema `2.0.0` `1968G` #sym.arrow.r `33G` PCHIP library (`JEFF-3.3-ECCO1968-SPX-V15+LOCAL33-PCHIP+CM-superphenix_919+COV`, `NJOY2016` @macfarlane2017 `2016.80` `PURR` + `iwt = -4` + `ERRORR` `MF=31/33/35` + `OpenMC 0.15.3` @romano2015 pin form factors & volume-weighted `SPH` @hebert1993).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.5pt)
    #set table(inset: (x: 4pt, y: 2.8pt))
    #table(
      columns: (0.62fr, 1.35fr, 1.05fr, 0.95fr, 0.98fr),
      align: (left, left, left, left, left),
      table.header([*Sec.*], [*Study*], [*Cross-Section Library*], [*Primary Mesh*], [*Benchmark Class*]),
      [2.1--2.2], [Fixed-source & 7-hex adjoint #SP3], [Built-in 1G/2G], [`Tri(14)x200`, `250x500`], [Verification fixture],
      [2.3], [Trigonal-$Z$ `NEM` & `odCMFD`], [Built-in 2G / `ECCO-33`], [7-hex / 307 / 91 / 919 SA], [Verification fixture],
      [3.1--3.2], [Superphénix start-up & `117,493` pins], [`JEFF-3.3` 33G PCHIP], [`Tri(1)x40L` (220,560)], [Full-core production],
      [3.3], [Nodal #SP3 & rod-cusping sweep], [Built-in 2G (`18L`/`40L`/`80L`)], [`Hex1`/`Tri(1)`/`Tri(2)`], [Verification fixture],
      [4.1--4.2], [`120-EFPD` MOX & OECD 3-core], [Built-in fast XS], [`200x200` / `140x140 RZ`], [Verification fixture],
      [4.3], [Full-core 3D `300-EFPD` depletion], [`JEFF-3.3` 33G PCHIP], [`Hex1x18L` (583 zones)], [Full-core production],
      [5.1], [48-ring multi-channel equilibrium], [Built-in 2G], [`48x1000 RZ` (200-sh)], [Verification fixture],
      [5.2], [`546`-subchannel 37-SA zoom], [Built-in 2G + Cheng--Todreas], [`37x546` (20,202 sc)], [Full-core TH zoom],
      [5.3], [Whole-core GPU 117k-pin / 237k-sc], [`JEFF-3.3` 33G PCHIP], [`220,560x33G` + `60L` TH], [Full-core production],
      [6.1--6.3], [`KGH`, `+1.15 $` burst, `NRI`/`ACLP`], [Built-in 2G / `RZ`], [`48x1000` / `16x40` / `16x36`], [Verification fixture],
      [6.4], [Full-core 3D `100 s` `CRW` & `ULOF`], [`JEFF-3.3` 33G PCHIP], [`Hex1x18L` (16,542)], [Full-core production],
      [7.1], [21-pt `21-SCP` batched S-curve], [`Built-in ECCO-33` (10-reg)], [`Tri(1)x40Lx33G` (21L)], [Solver scaling sweep],
      [7.2--7.3], [93-rep steady BEPU (T1 / T2b / 59L)], [`JEFF-3.3` 33G PCHIP + COV], [`Tri(1)x40L` / `20L`], [Full-core UQ],
      [7.4], [93-rep `100 s` `CRW`/`ULOF` BEPU], [`Built-in 2G` + 9 synth. UQ], [`8x18 RZ` Phénix (93 rep)], [Verification transient UQ],
      [7.5], [`ATG` 5-insight & BEPU screening], [`JEFF-3.3` 33G + `regime_b`], [`33G`/`64x64`/59L], [Kernel & UQ accel.],
      [8.1--8.2], [7-SA explicit pin cutouts & `A0`--`A4`], [`JEFF-3.3` 33G PCHIP + SPH], [`Tri(1)x40L` (300k/292k)], [Tier 3 local cutout],
      [9.1], [4-suite CPU-oracle parity], [SHA-256 FP64 fixtures], [`SpMV`/`Conf1`/`CRAM`/TH], [Numerical oracle],
      [9.2], [`C1D`/`CMP`/`Nominal` & `B4C` `SPH`], [`JEFF-3.3` 33G PCHIP], [919 SA + pin-cluster], [Commissioning suite],
    )
  ],
  caption: [Executive roadmap distinguishing numerical verification fixtures from full-core `v0.2.0` `JEFF-3.3` production and UQ studies across Chapters 2--9. Illustrative CPU SVGs in Chapters 2--6 are rendered at `Standard` tier for compact visual display and labeled in their captions.],
) <tab:roadmap>

#let provenance-rows = (
  (sym-gpu, [Fixed-Source Spatial #SP3 (`viz_demo`)], sw-viz.at(6), sw-viz.at(7), sw-viz.at(5)),
  (sym-gpu, [3D Criticality & Adjoint (`eigen_demo`)], sw-eigen.at(6), sw-eigen.at(7), sw-eigen.at(5)),
  (sym-gpu, [`120-EFPD` MOX Depletion (`deplete_demo`)], sw-deplete.at(6), sw-deplete.at(7), sw-deplete.at(5)),
  (sym-gpu, [Core-Wide Multi-Channel TH (`th_demo`)], sw-th.at(6), sw-th.at(7), sw-th.at(5)),
  (sym-gpu, [Prompt Rod Ejection (`transient_demo`)], sw-trans.at(6), sw-trans.at(7), sw-trans.at(5)),
  (sym-gpu, [Stationary `KGH` Feedbacks (`kgh_bench`)], sw-kgh.at(6), sw-kgh.at(7), sw-kgh.at(5)),
  (sym-gpu, [Superphénix 3D Start-Up (`m7a_scorecard`)], sw-m7a.at(6), sw-m7a.at(7), sw-m7a.at(5)),
  (sym-gpu, [Nodal #SP3 & `odCMFD` (`m7b_bench`)], sw-m7b.at(6), sw-m7b.at(7), sw-m7b.at(5)),
  (sym-gpu, [`546`-Subchannel 37-SA Zoom (`m8a_bench`)], sw-m8a.at(6), sw-m8a.at(7), sw-m8a.at(5)),
  (sym-gpu, [Full-Core GPU 117k-Pin Suite (`m8b_bench`)], sw-m8b.at(6), sw-m8b.at(7), sw-m8b.at(5)),
  (sym-gpu, [33G Batched `21-SCP` S-Curve (`m8c_scurve`)], sw-m8c-sc.at(6), sw-m8c-sc.at(7), sw-m8c-sc.at(5)),
  (sym-gpu, [93-Rep `JEFF-3.3` Steady BEPU (`m8c_steady`)], sw-m8c-st.at(6), sw-m8c-st.at(7), sw-m8c-st.at(5)),
  (sym-gpu, [93-Rep `CRW`/`ULOF` BEPU (`m8c_transient`)], sw-m8c-tr.at(6), sw-m8c-tr.at(7), sw-m8c-tr.at(5)),
  (sym-gpu, [Hero Tier 2b BEPU `32Lx3B` (`bepu_regime_a`)], str(float(hero-a-tel.at(14)) * 1024.0), "N/A", hero-a-tel.at(18)),
  (sym-gpu, [Hero 59-Lane BEPU `59Lx2B` (`bepu_regime_b`)], str(float(hero-b-tel.at(14)) * 1024.0), "N/A", hero-b-tel.at(18)),
  (sym-gpu, [Tier 3 7-SA Pin Cutouts + `A0`--`A4` (`pin_cutouts`)], m9-meta.at(13), m9-meta.at(14), str(float(m9-meta.at(8)) / 1000.0)),
  (sym-gpu, [Multi-Preset `C1D`/`CMP`/`Nom` (`spx_ce_bench`)], "N/A", "N/A", str(spx-ce-gpu-wall)),
  (sym-gpu, [3D `300-EFPD` Depletion (`deplete_3d`)], dep3d-gpu-meta.at(13), dep3d-gpu-meta.at(14), dep3d-gpu.at(21)),
  (sym-gpu, [3D `100 s` `CRW`+`ULOF` (`transient_3d`)], tr3d-gpu-meta.at(13), tr3d-gpu-meta.at(14), str(float(tr3d-gpu-meta.at(8)) / 1000.0)),
  (sym-gpu, [`ATG` 5-Insight Suite (`atg_bench`)], "N/A", "N/A", "202.80"),
  (sym-gpu, [4-Suite CPU-Oracle Parity (`oracle_parity`)], oracle-meta.at(13), oracle-meta.at(14), str(float(oracle-meta.at(8)) / 1000.0)),
  (sym-cpu, [Heterogeneous `B4C` `SPH` Closure (`spx_het_sph`)], "N/A", "N/A", het-sph.at(7)),
)

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.4pt)
    #set table(inset: (x: 4.5pt, y: 2.5pt))
    #table(
      columns: (0.28fr, 2.15fr, 0.80fr, 0.84fr, 0.65fr),
      align: (center, left, right, right, right),
      table.header([*HW*], [*`v0.2.0` Benchmark Stage*], [*Peak VRAM (MiB)*], [*Kernel BW (GB/s)*], [*Solver (s)*]),
      ..for r in provenance-rows {
        (
          r.at(0),
          r.at(1),
          if r.at(2) != "N/A" { fnum(r.at(2), dec: 1) } else { [---] },
          if r.at(3) != "N/A" { fnum(r.at(3), dec: 1) } else { [---] },
          if float(r.at(4)) < 0.01 { snum(r.at(4), sig: 2) } else { fnum(r.at(4), dec: 2) },
        )
      },
    )
  ],
  caption: [Complete `v0.2.0` execution and telemetry provenance from the verified public Drive bundle (`results/v0.2.0/{gpu,cpu}/`). #sym-gpu denotes `G4-CUDA` (`Extreme`, `16/16 PASS`, `33m 14s` total incl. compilation/IO); #sym-cpu denotes `CPU-STD` (`Standard`, `10/10 PASS`). `atg_bench` solver wall (`202.80 s`) is the aggregated 5-insight suite time (`204 s` stage wall in `SUMMARY.txt`).],
) <tab:provenance>

= Multi-Group Neutron Transport, Discrete Adjoint & Nodal Acceleration

== Fixed-Source Multi-Dimensional #SP3 Spatial Transport

#hw-strip-gpu("viz_demo", sw-viz.at(5), vram-mib: sw-viz.at(6), note: [Extreme `Tri(14)x200` + `RZ 250x500`])

Two heterogeneous fixed-source verification fixtures exercise the unified FVM-#SP3 discretization on both extruded 3D hexagonal wedges (`7` hex assemblies subdivided at `Tri(14)` #sym.times `200` axial layers = `1,646,400` cells, $approx 0.43 thin "cm"$ centroid spacing, $Delta z = 0.50 thin "cm"$, `8,232` midplane triangles; central MOX driver ringed by outer blanket) and an ultra-fine `250` #sym.times `500` cylindrical `RZ` mesh (`125,000` cells at isotropic `0.20 cm` #sym.times `0.20 cm` resolution). As expected physically, the scalar flux $phi_0$ peaks smoothly in the central fissile region (@fig:transport-hex left, @fig:transport-rz left, @fig:transport-radial), whereas the second-order angular transport moment $phi_2$ localizes sharply along material discontinuities and vacuum boundaries where $P_1$ diffusion breaks down (@fig:transport-hex right, @fig:transport-rz right).

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "viz_demo/hexz_midplane_phi0.svg", width: 100%),
    image(cra-root + "viz_demo/hexz_midplane_phi2.svg", width: 100%),
  ),
  caption: [3D Hex-Z midplane scalar flux $phi_0$ (left) and anisotropic #SP3 correction $phi_2$ (right, zero-centered `RdBu`). Heavy black lines mark zone boundaries. _(Visual SVG from `CPU-STD` `Tri(8)x120` run.)_],
) <fig:transport-hex>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "viz_demo/rz_phi0_heatmap.svg", width: 100%),
    image(cra-root + "viz_demo/rz_phi2_heatmap.svg", width: 100%),
  ),
  caption: [2D cylindrical `RZ` scalar flux $phi_0(r, z)$ (left) and boundary/interface-driven #SP3 second moment $phi_2(r, z)$ (right). _(Visual SVG from `CPU-STD` `80x160` run.)_],
) <fig:transport-rz>

#figure(
  image(cra-root + "viz_demo/radial_flux.svg", width: 52%),
  caption: [Midplane radial scalar flux profile $phi_0(r, z_"mid")$ extracted from the fixed-source `RZ` solve. _(Visual SVG from `CPU-STD` `80x160` run.)_],
) <fig:transport-radial>

== Three-Dimensional Criticality, Adjoint Importance & Kinetics Parameters

#hw-strip-gpu("eigen_demo", sw-eigen.at(5), vram-mib: sw-eigen.at(6), bw-gbps: sw-eigen.at(7), note: [Extreme `Tri(14)x200`])

A 2-group `TransportSP3` forward and transposed discrete adjoint solve executes in `Extreme` mode ($k_"tol" = 1.0 times 10^(-14)$) on a `7`-hex (`Tri(14)` #sym.times `200` axial layers = `1,646,400` wedge cells, $Delta z = 0.60 thin "cm"$, `120 cm` active height, pitch `18 cm`) heterogeneous verification fixture normalized to $P_"th" = 3.0 thin "GW"_"th"$. Concentrating full plant power into a 7-assembly sub-core yields a deliberately low sub-core eigenvalue (#keff `=` #fnum(kr.at(0), dec: 6)) and elevated peak power density ($approx 1.17 times 10^5 thin "W/cm"^3$); exact discrete transpose parity ($(cal(M)^T, cal(F)^T)$) verifies forward--adjoint duality to machine precision (@tab:kinetics, @fig:eigen-flux-adj, @fig:eigen-power-axial).

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (1.65fr, 1.15fr, 1.20fr),
      align: (left, right, left),
      table.header([*Observable*], [*Value*], [*Notes / Gate*]),
      [Forward criticality #keff], [#fnum(kr.at(0), dec: 6)], [2-group `HexZ` sub-core fixture],
      [Discrete adjoint #keffAdj], [#fnum(kr.at(1), dec: 6)], [Transposed $(cal(M)^T, cal(F)^T)$],
      [Adjoint mismatch $abs(#keffAdj - #keff)$ (pcm)], [#snum(kr.at(2), sig: 4)], [Gate $abs(Delta k) < 1.0 times 10^(-11)$ ($1.0 times 10^(-6) thin "pcm"$)],
      [Effective delayed fraction #beff (pcm)], [#fnum(kr.at(3), dec: 2)], [Adjoint-weighted #beff],
      [Prompt generation time #LambdaGen (s)], [#snum(kr.at(4), sig: 4)], [Adjoint $1 \/ v_g$ weighting],
      [Normalized thermal power $P_"th"$ (W)], [#snum(kr.at(5), sig: 3)], [Full-core power normalization],
    )
  ],
  caption: [Forward criticality, discrete adjoint, and point-kinetics observables on the 7-hex `Tri(14)x200` verification fixture (`results/v0.2.0/gpu/report_assets_gpu/eigen_demo/kinetics.csv`).],
) <tab:kinetics>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "eigen_demo/hexz_midplane_phi0_g0.svg", width: 100%),
    image(cra-root + "eigen_demo/hexz_midplane_adj0_g0.svg", width: 100%),
  ),
  caption: [3D Hex-Z midplane fast-group ($g = 1$) forward scalar flux #phi0g(1) (left, `Viridis`) and discrete adjoint importance $phi_(0,1)^dagger$ (right, `Plasma`). _(Visual SVG from `CPU-STD` `Tri(8)x120` run.)_],
) <fig:eigen-flux-adj>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    align: horizon,
    image(cra-root + "eigen_demo/hexz_midplane_power.svg", width: 100%),
    image(cra-root + "eigen_demo/axial_flux.svg", width: 100%),
  ),
  caption: [Midplane fission power density (left, `Inferno`) and axial layer-averaged fast scalar flux profile $chevron.l phi_(0,1) chevron.r (z)$ (right). _(Visual SVG from `CPU-STD` `Tri(8)x120` run.)_],
) <fig:eigen-power-axial>

== Trigonal-$Z$ Nodal #SP3 Convergence & Coarse-Mesh (`odCMFD`) Acceleration

#hw-strip-gpu("m7b_bench", sw-m7b.at(5), vram-mib: sw-m7b.at(6), bw-gbps: sw-m7b.at(7), note: [Extreme `NEM` + `odCMFD`])

The nodal transport and acceleration suite pairs CMFD-accelerated Level 2 Trigonal-$Z$ Nodal Expansion Method (`TrigonalNemSolver` @duerigen2012) with 1-group and 2-group Optimally Damped `CMFD` (`odCMFD` @zhu2016; detailed equations appear in `ATOME-SPEC-02` #sym.section 1.3 and #sym.section 2.4). On a 7-hex `Tri(1)` heterogeneous 3D core (`MOX` driver, axial blankets, perimeter `B4C` absorber), refining active and blanket planes proportionally at $N_z^"act" \/ N_z^"blk" = 4$ against `180`-plane `(120, 30)` `Tri(1)` axial and fine `Tri(4)` (`120,960`-cell) references yields monotonic multi-order error reduction (@tab:nodal-conv, @fig:nodal-conv).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.2pt)
    #set table(inset: (x: 2.5pt, y: 3.0pt))
    #table(
      columns: (0.56fr, 0.46fr, 1.00fr, 1.00fr, 0.85fr, 0.80fr, 0.80fr, 0.88fr, 0.82fr, 0.72fr),
      align: (right, right, right, right, right, right, right, right, right, right),
      table.header(
        [*$N_z^"act"\/"tot"$*], [*Cells*], [*`FVM` #keff*], [*`NEM` #keff*], [*`FVM` ax. (pcm)*], [*`NEM` ax. (pcm)*], [*Ax. Red. (#sym.times)*], [*`FVM` Ref (pcm)*], [*`NEM` Ref (pcm)*], [*Ref Red. (#sym.times)*],
      ),
      ..for i in range(1, m7b-conv-rows.len()) {
        let r = m7b-conv-rows.at(i)
        (
          [#r.at(0)/#r.at(1)],
          fint(r.at(2)),
          fnum(r.at(3), dec: 6),
          fnum(r.at(4), dec: 6),
          fnum(r.at(5), dec: 2),
          fnum(r.at(6), dec: 4),
          fnum(r.at(7), dec: 1),
          fnum(r.at(8), dec: 1),
          fnum(r.at(9), dec: 1),
          fnum(r.at(10), dec: 2),
        )
      },
    )
  ],
  caption: [7-hex `Tri(1)` 3D #SP3 proportional blanket refinement sweep (`m7b_convergence.csv`) comparing `FVM-SP3` and `TrigonalNemSolver` against `180`-plane `Tri(1)` and fine radial `Tri(4)` (`120,960`-cell) references. Eigenvalue shifts are $abs(Delta k) times 10^5$ [pcm].],
) <tab:nodal-conv>

#figure(
  image(cra-root + "m7b_validation/m7b_nem_vs_fvm_convergence.svg", width: 52%),
  caption: [Proportional axial/blanket refinement convergence of Level 2 Trigonal-$Z$ `NEM` vs. Level 1 `FVM-SP3`. _(Visual SVG from `CPU-STD` `ref_tri=3` run.)_],
) <fig:nodal-conv>

Pairing fine-group #SP3 sweeps with `1G-CMFD` or `2G-CMFD` (`fast_split = 11` on `ECCO-33` @rimpault2002) preserves exact fixed-point eigenvalues ($abs(Delta #keff) < 1.0 times 10^(-12)$) across `2G-HexZ` (`307`-hex #sym.times `6`), `ECCO-33-HexZ` (`91`-hex #sym.times `6`), and full 919-SA `SPX-919-33G` (`16,542` cells #sym.times `33` groups, @tab:cmfd, @fig:cmfd-speedup). On `SPX-919-33G`, `1G-CMFD` reduces fine sweeps by #fnum(m7b-cmfd-rows.at(8).at(9), dec: 2)#sym.times (#m7b-cmfd-rows.at(7).at(8) #sym.arrow.r #m7b-cmfd-rows.at(8).at(8)) and achieves #fnum(m7b-cmfd-rows.at(8).at(11), dec: 2)#sym.times wall speedup (#fnum(float(m7b-cmfd-rows.at(8).at(10)) / 1000.0, dec: 3) s vs. #fnum(float(m7b-cmfd-rows.at(7).at(10)) / 1000.0, dec: 3) s), whereas `2G-CMFD` cuts sweeps #fnum(m7b-cmfd-rows.at(9).at(9), dec: 2)#sym.times while incurring host-side coarse-solve overhead at `16,542` cells.

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.2pt)
    #set table(inset: (x: 2.3pt, y: 2.9pt))
    #table(
      columns: (0.95fr, 0.30fr, 0.52fr, 0.72fr, 0.96fr, 0.88fr, 0.88fr, 0.52fr, 0.68fr, 0.78fr, 0.68fr),
      align: (left, right, right, left, right, right, right, right, right, right, right),
      table.header(
        [*Case*], [*$G$*], [*Cells*], [*Solver*], [*#keff*], [*$abs(Delta #keff)$*], [*#Phi $L_2$*], [*Sweeps*], [*Red. (#sym.times)*], [*Wall (ms)*], [*Speedup*],
      ),
      ..for i in range(1, m7b-cmfd-rows.len()) {
        let r = m7b-cmfd-rows.at(i)
        (
          [#raw(r.at(0))],
          [#r.at(1)],
          fint(r.at(2)),
          [#raw(r.at(3))],
          fnum(r.at(4), dec: 6),
          snum(r.at(5), sig: 3),
          snum(r.at(6), sig: 3),
          [#r.at(8)],
          fnum(r.at(9), dec: 2),
          fnum(r.at(10), dec: 1),
          [#fnum(r.at(11), dec: 2)#sym.times],
        )
      },
    )
  ],
  caption: [Baseline `Wielandt` vs. `1G-CMFD` and `2G-CMFD` #SP3 eigenvalue convergence, sweep reduction, and wall-clock speedup (`m7b_cmfd_bench.csv`).],
) <tab:cmfd>

#figure(
  image(rag-root + "m7b_bench/m7b_cmfd_speedup.svg", width: 96%),
  caption: [Fine-group sweep reduction (left) and `log10` wall-clock speedup (right) for `1G-CMFD` and `2G-CMFD` relative to `Wielandt` (`m7b_cmfd_speedup.svg`).],
) <fig:cmfd-speedup>

= Full-Core 3D Superphénix Neutronics, Pin Reconstruction & Control-Rod Physics

== Canonical 919-Assembly Equilibrium, Sector Symmetry & Reactivity Coefficients

#hw-strip-gpu("m7a_scorecard", sw-m7a.at(5), vram-mib: sw-m7a.at(6), note: [`Tri(1)x40L`, live `JEFF-3.3` `33G` PCHIP])

Full-core Superphénix start-up neutronics scales to the canonical 919-assembly `CMP` honeycomb (`studies/nuclear/sfr/superphenix/core_map/superphenix_919.json`, `SHA-256: 083d6b65...`, matching the commissioning loading plan @garcia2019 @ponomarev2022_p1: `190` `IC` MOX, `168` `OC` MOX, `225` `RB` $attach("U", tl: 238)$ blanket, `21` `SCP` main control rods in a `6`-rod Ring-`4` inner hexagon + `15`-rod `IC`/`OC` outer curtain, `3` `SAC` backup shutdown rods, `18` `DIMEP` diluents in `3` Ring-`2` central + `15` outer pairs, `3` protruding `NG` neutron guides, and `291` steel reflectors, folded to `294` reflectors in the @ponomarev2022_p1 simplification). On `G4-CUDA` (`Extreme`), the start-up scorecard executes on the live `v0.2.0` 22-nuclide `JEFF-3.3` `33`-group PCHIP library (`bundle_sha256: ae46fbfe...`) across #raw(spx-summary.at(23) + "x" + spx-summary.at(2) + "L") (#fint(spx-summary.at(1)) 3D cells, `941` explicit `TDMA` pins, `117,493` reconstructed pins, $3.00 thin "GW"_"th"$, $16,400 thin "kg/s"$ sodium flow), yielding `Conf1` ARO #keff `=` #fnum(spx-summary.at(5), dec: 6), `Conf2` `40%` `SCP` #keff `=` #fnum(spx-summary.at(6), dec: 6), exact $C_3$ `120`-degree sector parity (#snum(spx-summary.at(22), sig: 3) pcm), Doppler constant $K_D = #fnum(spx-summary.at(10), dec: 2) thin "pcm"$, sodium void worth #fnum(spx-summary.at(11), dec: 2, plus: true) pcm (whole core) / #fnum(spx-summary.at(12), dec: 2, plus: true) pcm (`IC`), and `21-SCP` bank worth #fnum(spx-summary.at(13), dec: 2) pcm (@tab:spx-core, @fig:spx-core-power, @fig:spx-scurve).

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (1.68fr, 1.15fr, 1.17fr),
      align: (left, right, left),
      table.header([*Observable*], [*Value*], [*Model / Gate*]),
      [3D core geometry (SAs / cells / axial)], [#spx-summary.at(0) / #fint(spx-summary.at(1)) / #spx-summary.at(2)], [Canonical 919-hex #raw(spx-summary.at(23)) `33G`],
      [Reconstructed pins / Explicit `TDMA` pins], [#fint(spx-summary.at(3)) / #fint(spx-summary.at(4))], [MOX + radial blanket pins],
      [Start-up #keff (`Conf1` ARO / `Conf2` 40% `SCP`)], [#fnum(spx-summary.at(5), dec: 6) / #fnum(spx-summary.at(6), dec: 6)], [Schema `2.0.0` `JEFF-3.3` `33G`],
      [Adjoint mismatch $abs(#keffAdj - #keff)$ (pcm)], [#snum(spx-summary.at(7), sig: 3)], [Gate $< 1.0 times 10^(-4) thin "pcm"$],
      [1/3 sector (`307`-SA) vs. `919`-SA parity (pcm)], [#snum(spx-summary.at(22), sig: 3)], [Exact $C_3$ $< 1.0 times 10^(-3) thin "pcm"$],
      [Kinetics (#beff `pcm` / #LambdaGen `s`)], [#fnum(spx-summary.at(8), dec: 2) / #snum(spx-summary.at(9), sig: 4)], [Discrete adjoint bilinear weights],
      [Doppler constant $K_D$ (pcm)], [#fnum(spx-summary.at(10), dec: 2)], [$Delta rho \/ ln(T_2\/T_1)$ (`33G`)],
      [Na void worth: whole core / `IC` (pcm)], [#fnum(spx-summary.at(11), dec: 2, plus: true) / #fnum(spx-summary.at(12), dec: 2, plus: true)], [Spectral hardening (`33G`)],
      [`21-SCP` full-insertion bank worth (pcm)], [#fnum(spx-summary.at(13), dec: 2)], [21-point S-curve (`0%`--`100%`)],
      [Radial blanket coolant flow share (%)], [#fnum(spx-summary.at(15), dec: 2)%], [4-zone MOX + 3-zone `RB`],
      [Peak fuel avg / hotspot pin temp. (K)], [#fnum(spx-summary.at(16), dec: 1) / #fnum(spx-summary.at(17), dec: 1)], [Below `3,023 K` MOX solidus],
      [Peak inner clad / max Na outlet temp. (K)], [#fnum(spx-summary.at(18), dec: 1) / #fnum(spx-summary.at(19), dec: 1)], [Within 316Ti / Na limits],
      [TH energy balance / Pin-recon cons. err.], [#snum(spx-summary.at(14), sig: 3) / #snum(spx-summary.at(20), sig: 3)], [Both $< 1.0 times 10^(-12)$],
    )
  ],
  caption: [Full-core 919-assembly Superphénix start-up observables (`Tri(1)x40L`, `33G` `JEFF-3.3` PCHIP, `3.00 GWth`) from `spx_startup_summary.csv`.],
) <tab:spx-core>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "m7a_scorecard/spx_startup/spx_core_zones.svg", width: 100%),
    image(cra-root + "m7a_scorecard/spx_startup/spx_assembly_power.svg", width: 100%),
  ),
  caption: [Canonical 919-assembly Superphénix `CMP` zone map (left) and coupled ARO HFP assembly power map (right; matching #fnum(spx-pin-recon.at(1).at(4), dec: 2) vs. #fnum(spx-pin-recon.at(2).at(4), dec: 2) kW peak pins in the `33G` scorecard). _(Power map SVG from `CPU-STD` `2G` `Standard` run.)_],
) <fig:spx-core-power>

#figure(
  image(rag-root + "m7a_scorecard/spx_startup/spx_csd_scurve.svg", width: 52%),
  caption: [Warm-started `21`-point `21-SCP` integral reactivity worth S-curve (`0%`--`100%` insertion) across the 919-assembly Superphénix core on `JEFF-3.3` `33G` (`spx_csd_scurve.svg`).],
) <fig:spx-scurve>

== Whole-Core `117,493`-Pin Power Reconstruction & Orificed Flow Distribution

Individual pin powers across all `117,493` fuel and blanket pins (`51,490` `IC_MOX` + `45,528` `OC_MOX` + `20,475` `RB_UO2`) are reconstructed via `OpenMC 0.15.3` form factors embedded in the `JEFF-3.3` Schema `2.0.0` library, conserving assembly energy to #snum(spx-summary.at(20), sig: 3) across all `583` fueled subassemblies (@tab:spx-pins). Four-zone graded MOX (`ASS1`--`ASS4`, $K_"orif" = 10.0\/16.5\/13.5\/38.0$) and three-zone radial blanket orificing ($K_"orif" = 280\/660\/"3,400"$) direct #fnum(spx-summary.at(15), dec: 2)% of primary sodium to the radial blanket while flattening MOX sodium outlet temperatures (@fig:spx-pin-tna).

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (0.85fr, 0.65fr, 0.85fr, 0.88fr, 0.96fr, 1.04fr, 1.06fr),
      align: (left, right, right, right, right, right, right),
      table.header(
        [*Core Zone*], [*SAs*], [*Pins*], [*Max $F_q$*], [*Peak Pin (kW)*], [*Zone Power (MW)*], [*Max Cons. Err.*],
      ),
      ..for i in range(1, spx-pin-recon.len()) {
        let r = spx-pin-recon.at(i)
        (
          [#raw(r.at(0))],
          fint(r.at(1)),
          fint(r.at(2)),
          fnum(r.at(3), dec: 4),
          fnum(r.at(4), dec: 2),
          fnum(r.at(5), dec: 2),
          snum(r.at(6), sig: 3),
        )
      },
    )
  ],
  caption: [Schema `2.0.0` pin-power reconstruction inventory, intra-assembly peaking, zone power split, and energy conservation across all `117,493` pins (`spx_pin_recon_summary.csv`).],
) <tab:spx-pins>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "m7a_scorecard/spx_startup/spx_peak_pin_fq.svg", width: 100%),
    image(cra-root + "m7a_scorecard/spx_startup/spx_t_na_outlet.svg", width: 100%),
  ),
  caption: [Reconstructed intra-assembly peaking factor $F_q$ (left) and subassembly liquid-sodium outlet temperatures $T_"Na,out"$ (right). _(Visual SVGs from `CPU-STD` `2G` `Standard` run.)_],
) <fig:spx-pin-tna>

== Full-Core Nodal #SP3 Accuracy & Control-Rod Cusping Mitigation

On the built-in 2-group Superphénix Start-Up verification fixture (`18L`, `40L`, and `80L` axial stacks; distinct from the 33-group `JEFF-3.3` core of #sym.section 3.1), CMFD-accelerated Level 2 `TrigonalNemSolver` (`Full3d`, `AxialOnly`, `RadialOnly`) is benchmarked against a fine #raw(str(sec-nz) + "L") `Tri(2)` `FVM` reference (#fint(m7b-summary.at(20)) cells, #keff `=` #fnum(m7b-summary.at(21), dec: 6)) and a #raw(str(cont-nz) + "L") `Tri(1)` axial continuum check (#fint(cont-cells) cells, #keff `=` #fnum(m7b-summary.at(64), dec: 6)). `Tri(1)` `Full3d` `NEM` cuts assembly power `RMS` discrepancy from `Hex1` `FVM`'s #fnum(m7b-summary.at(26), dec: 2)% down to #fnum(m7b-summary.at(41), dec: 2)% (max #fnum(m7b-summary.at(40), dec: 2)%), while bilinear `AxialRodWeights` across a `101`-point (`1%` increment) stroke removes stair-stepped cusping artifacts of up to #fnum(m7b-cusp-max-art, dec: 1) pcm (@tab:spx-nodal, @fig:spx-nodal-cusp).

#[
  #show figure.where(kind: table): set block(breakable: true)
  #figure(
    kind: table,
    block[
      #set text(size: 7.7pt)
      #set table(inset: (x: 3.8pt, y: 2.8pt))
      #table(
        columns: (1.72fr, 1.24fr, 1.12fr),
        align: (left, right, left),
        table.header([*Observable (Built-in 2G Fixture)*], [*Value*], [*Solver / Gate*]),
        [18-layer 919-SA mesh (SAs / cells / axial)], [#m7b-summary.at(0) / #fint(m7b-summary.at(1)) / #m7b-summary.at(2)], [`Hex1` `2.00 m` stack],
        [`Conf1` ARO #keff (`FVM` / `1G-CMFD` / `NEM`)], [#fnum(m7b-summary.at(3), dec: 6) / #fnum(m7b-summary.at(5), dec: 6) / #fnum(m7b-summary.at(7), dec: 6)], [`CMFD` #snum(m7b-summary.at(11), sig: 3) pcm],
        [`Conf2` 40% `SCP` #keff (`FVM` / `1G-CMFD` / `NEM`)], [#fnum(m7b-summary.at(4), dec: 6) / #fnum(m7b-summary.at(6), dec: 6) / #fnum(m7b-summary.at(8), dec: 6)], [Consistent bank swing],
        [Discrete adjoint mismatch (`FVM` / `NEM`, pcm)], [#snum(m7b-summary.at(9), sig: 3) / #snum(m7b-summary.at(10), sig: 3)], [Gate $< 1.0 times 10^(-6) thin "pcm"$],
        [Kinetics #beff (`FVM` / `NEM`, pcm)], [#fnum(m7b-summary.at(12), dec: 2) / #fnum(m7b-summary.at(13), dec: 2)], [Adjoint-weighted bilinear],
        [919-SA power diff `NEM` vs. `FVM` (max / `RMS`)], [#fnum(m7b-summary.at(17), dec: 2)% / #fnum(m7b-summary.at(18), dec: 2)%], [`583` fueled SAs (`18L`)],
        [Full #raw(str(sec-nz) + "L") `Tri(2)` `FVM` ref. #keff], [#fnum(m7b-summary.at(21), dec: 6)], [#fint(m7b-summary.at(20)) cells (#fnum(float(m7b-summary.at(22)) / 1000.0, dec: 2) s)],
        [`Hex1` `FVM` vs. `Tri(2)` ($Delta rho$ / max / `RMS`)], [#fnum(m7b-summary.at(24), dec: 1, plus: true) pcm / #fnum(m7b-summary.at(25), dec: 2)% / #fnum(m7b-summary.at(26), dec: 2)%], [#fint(sec-hex1-cells) cells (#fnum(m7b-summary.at(27), dec: 1) ms)],
        [`Hex1` `NEM` `Full3d` vs. `Tri(2)`], [#fnum(m7b-summary.at(29), dec: 1, plus: true) pcm / #fnum(m7b-summary.at(30), dec: 2)% / #fnum(m7b-summary.at(31), dec: 2)%], [#fint(sec-hex1-cells) cells (#fnum(float(m7b-summary.at(32)) / 1000.0, dec: 2) s)],
        [`Hex1` `NEM` `AxialOnly` vs. `Tri(2)`], [#fnum(m7b-summary.at(44), dec: 1, plus: true) pcm / #fnum(m7b-summary.at(45), dec: 2)% / #fnum(m7b-summary.at(46), dec: 2)%], [#fint(sec-hex1-cells) cells (#fnum(float(m7b-summary.at(47)) / 1000.0, dec: 2) s)],
        [`Hex1` `NEM` `RadialOnly` vs. `Tri(2)`], [#fnum(m7b-summary.at(49), dec: 1, plus: true) pcm / #fnum(m7b-summary.at(50), dec: 2)% / #fnum(m7b-summary.at(51), dec: 2)%], [#fint(sec-hex1-cells) cells (#fnum(float(m7b-summary.at(52)) / 1000.0, dec: 2) s)],
        [`Tri(1)` `FVM` vs. `Tri(2)`], [#fnum(m7b-summary.at(34), dec: 1, plus: true) pcm / #fnum(m7b-summary.at(35), dec: 2)% / #fnum(m7b-summary.at(36), dec: 2)%], [#fint(sec-tri1-cells) cells (#fnum(float(m7b-summary.at(37)) / 1000.0, dec: 2) s)],
        [`Tri(1)` `NEM` `Full3d` vs. `Tri(2)`], [#fnum(m7b-summary.at(39), dec: 1, plus: true) pcm / #fnum(m7b-summary.at(40), dec: 2)% / #fnum(m7b-summary.at(41), dec: 2)%], [#fint(sec-tri1-cells) cells (#fnum(float(m7b-summary.at(42)) / 1000.0, dec: 2) s)],
        [`Tri(1)` `NEM` `AxialOnly` vs. `Tri(2)`], [#fnum(m7b-summary.at(54), dec: 1, plus: true) pcm / #fnum(m7b-summary.at(55), dec: 2)% / #fnum(m7b-summary.at(56), dec: 2)%], [#fint(sec-tri1-cells) cells (#fnum(float(m7b-summary.at(57)) / 1000.0, dec: 2) s)],
        [`Tri(1)` `NEM` `RadialOnly` vs. `Tri(2)`], [#fnum(m7b-summary.at(59), dec: 1, plus: true) pcm / #fnum(m7b-summary.at(60), dec: 2)% / #fnum(m7b-summary.at(61), dec: 2)%], [#fint(sec-tri1-cells) cells (#fnum(float(m7b-summary.at(62)) / 1000.0, dec: 2) s)],
        [#raw(str(cont-nz) + "L") `Tri(1)` `FVM` vs. #raw(str(sec-nz) + "L") `Tri(2)`], [#fnum(m7b-summary.at(64), dec: 6) (#fnum(m7b-summary.at(65), dec: 1, plus: true) pcm, #fnum(m7b-summary.at(67), dec: 2)% `RMS`)], [#fint(cont-cells) cells (#fnum(float(m7b-summary.at(68)) / 1000.0, dec: 2) s)],
        [#raw(str(cont-nz) + "L") `Tri(1)` check (`FVM` / `Axial` / `Full3d`, pcm)], [#fnum(m7b-summary.at(69), dec: 1, plus: true) / #fnum(m7b-summary.at(70), dec: 1, plus: true) / #fnum(m7b-summary.at(71), dec: 1, plus: true)], [Signed $Delta rho$ vs. #raw(str(cont-nz) + "L") `Tri(1)`],
        [101-pt `21-SCP` worth / max cusping artifact], [#fnum(m7b-cusp-rows.last().at(4), dec: 1) / #fnum(m7b-cusp-max-art, dec: 1) pcm], [`AxialRodWeights` (`1%` steps)],
        [18L solve time (`FVM` / `1G-CMFD` / `NEM`, ms)], [#fnum(m7b-summary.at(14), dec: 1) / #fnum(m7b-summary.at(15), dec: 1) / #fnum(m7b-summary.at(16), dec: 1)], [`Conf1` + `Conf2` + adjoint],
      )
    ],
    caption: [Full-core 919-SA built-in 2-group nodal #SP3 oracle comparison (`m7b_summary.csv` and `m7b_cusping_scurve.csv`) against #raw(str(sec-nz) + "L") `Tri(2)` `FVM` (#fint(m7b-summary.at(20)) cells) and #raw(str(cont-nz) + "L") `Tri(1)` `FVM` (#fint(cont-cells) cells).],
  ) <tab:spx-nodal>
]

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    align: horizon,
    image(rag-root + "m7b_bench/m7b_spx_nem_power_diff.svg", width: 100%),
    image(rag-root + "m7b_bench/m7b_cusping_scurve.svg", width: 100%),
  ),
  caption: [Relative assembly power difference $(P_"NEM" - P_"FVM") \/ P_"FVM"$ (`%`, left) and `101`-point `21-SCP` rod-cusping comparison between stair-stepped snapping and bilinear `AxialRodWeights` blending (right).],
) <fig:spx-nodal-cusp>

= Fuel-Cycle Depletion, Transmutation & Plutonium Breeding

== Coupled `120-EFPD` MOX Core and Blanket Depletion

#hw-strip-gpu("deplete_demo", sw-deplete.at(5), vram-mib: sw-deplete.at(6), bw-gbps: sw-deplete.at(7), note: [Extreme `200x200 RZ x 360`])

A compact `200` #sym.times `200` axisymmetric `RZ` fast-core verification fixture (`40,000` cells at `0.50 cm` #sym.times `0.50 cm`; intentional subcritical $k_"BOC" = 0.7769$ due to compact radius with depleted-$attach("U", tl: 238)$ radial/axial blankets) is depleted for `120 EFPD` across #(deplete-n-states - 1) fine steps ($Delta t = 1\/3 thin "EFPD"$) at $P_"th" = 1.0 thin "GW"_"th"$ using `BondarenkoXsProvider` @bondarenko1964 and substepped `CRAM-16` @isotalo2016 (`IPF` @pusa2011 @pusa2016, third-order `LE/QI` @isotalo2011). Positive external blanket gain ($#EBG > 0$) exceeds negative core internal gain ($#IBG < 0$), sustaining net breeding $#BR > 1.0$ throughout the cycle (@tab:deplete-cycle, @fig:deplete-curves, @fig:deplete-power-maps, @fig:deplete-delta-power).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 8.0pt)
    #set table(inset: (x: 4pt, y: 2.8pt))
    #table(
      columns: (0.76fr, 1.26fr, 1.06fr, 0.90fr, 0.88fr, 0.88fr, 1.02fr),
      align: (right, right, right, right, right, right, right),
      table.header(
        [*EFPD*], [*Burnup (GWd/tHM)*], [*#keff*], [*#IBG*], [*#EBG*], [*#BR*], [*HM Mass (kg)*],
      ),
      ..for i in deplete-indices {
        let br = breeding-rows.at(i)
        let tr = ts-rows.at(i)
        (
          fnum(br.at(0), dec: 1),
          fnum(br.at(1), dec: 3),
          fnum(tr.at(1), dec: 6),
          fnum(br.at(2), dec: 4),
          fnum(br.at(3), dec: 4),
          fnum(br.at(4), dec: 4),
          fnum(br.at(6), dec: 1),
        )
      },
    )
  ],
  caption: [Burnup, criticality, breeding decomposition ($BR = 1 + IBG + EBG$), and heavy-metal mass across `120 EFPD` (`deplete_demo/breeding.csv`, #deplete-indices.len() evenly spaced checkpoints from #deplete-n-states states).],
) <tab:deplete-cycle>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "deplete_demo/burnup_keff.svg", width: 100%),
    image(cra-root + "deplete_demo/burnup_breeding.svg", width: 100%),
  ),
  caption: [Multiplication factor #keff (left) and breeding metrics #BR, #EBG, #IBG (right) across `120 EFPD`. _(Visual SVGs from `CPU-STD` `100x100` run.)_],
) <fig:deplete-curves>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "deplete_demo/rz_boc_power_heatmap.svg", width: 100%),
    image(cra-root + "deplete_demo/rz_eoc_power_heatmap.svg", width: 100%),
  ),
  caption: [`RZ` volumetric power density (`W/cm^3`) at BOC (left) and EOC (right) showing blanket $attach("Pu", tl: 239)$ buildup. _(Visual SVGs from `CPU-STD` `100x100` run.)_],
) <fig:deplete-power-maps>

#figure(
  image(cra-root + "deplete_demo/rz_delta_power_heatmap.svg", width: 52%),
  caption: [Net power density shift $Delta P = P_"EOC" - P_"BOC"$ (`RdBu`, `W/cm^3`). _(Visual SVG from `CPU-STD` `100x100` run.)_],
) <fig:deplete-delta-power>

== Comparative `365-EFPD` Fast-Reactor Fuel Cycles (Oxide, Carbide & Metallic)

The `OECD/NEA` fast-reactor fuel-cycle benchmark @nea2016_sfr compares Oxide, Carbide, and Metallic driver/blanket verification cores over `365 EFPD` (`180` coupled `LE/QI` + `CRAM-16` steps on a commensurate `140` #sym.times `140` `RZ` mesh). Higher heavy-metal density and harder spectra progressively raise breeding ratio #BR and reduce annual reactivity swing from Oxide to Carbide and Metallic concepts (@tab:oecd-burnup, @fig:oecd-keff).

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (1.10fr, 0.90fr, 1.38fr, 1.00fr, 1.06fr),
      align: (left, left, right, right, right),
      table.header([*Fuel Concept*], [*Mesh / Cycle*], [*BOC / EOC #keff*], [*Swing $Delta rho$ (pcm)*], [*BOC / EOC #BR*]),
      ..for i in range(1, oecd-cores.len()) {
        let r = oecd-cores.at(i)
        (
          [#r.at(0)],
          [#r.at(1)],
          [#fnum(r.at(3), dec: 5) / #fnum(r.at(4), dec: 5)],
          fnum(r.at(5), dec: 1),
          [#fnum(r.at(6), dec: 4) / #fnum(r.at(7), dec: 4)],
        )
      },
      [`Oxide` Discharge], [`365 EFPD`, `180` steps], [#fnum(m7a-card.at(13), dec: 2) GWd/tHM], [Core discharge burnup], [`LE/QI` + `CRAM-16`],
    )
  ],
  caption: [`OECD/NEA` 3-core SFR fuel-cycle comparison (`140x140 RZ`, `180` `LE/QI` steps, `oecd_cores_summary.csv`).],
) <tab:oecd-burnup>

#figure(
  image(cra-root + "m7a_scorecard/oecd_burnup/oecd_keff_burnup.svg", width: 52%),
  caption: [`OECD/NEA` `365-EFPD` #keff curves for Oxide, Carbide, and Metallic cores. _(Visual SVG from `CPU-STD` `60x60` run.)_],
) <fig:oecd-keff>

== Full-Core 3D 33-Group `JEFF-3.3` Superphénix Depletion (`300 EFPD`)

#hw-strip-gpu("deplete_3d", dep3d-gpu.at(21), vram-mib: dep3d-gpu-meta.at(13), bw-gbps: dep3d-gpu-meta.at(14), note: [`919 SA x 18L x 33G`, `583` zones #sym.times `200` nuc.])

Moving beyond compact `RZ` fixtures, `deplete-3d-bench` couples the full `919`-assembly Superphénix `CMP` core (`16,542` `Hex1x18L` cells, `583` independently depleting zones #sym.times `200` nuclides per zone) on the live `v0.2.0` `JEFF-3.3` `33G` PCHIP library across `300.0 EFPD` (`20` depletion steps, `41` full 3D flux + TH solves, `CRAM-16 CE/LI`). Both GPU and CPU runs match to `7` significant digits on #keff ($1 times 10^(-8)$--$5 times 10^(-8)$), within `0.005 pcm` on cycle reactivity swing, and to all printed digits on burnup, breeding ratio, and fissile plutonium inventory, with `G4-CUDA` finishing in #fnum(dep3d-gpu.at(21), dec: 2) s (`PASS <= 120 s`, #fnum(float(dep3d-cpu.at(21)) / float(dep3d-gpu.at(21)), dec: 1)#sym.times faster than `CPU-STD`, @tab:deplete-3d). In addition, `ATG` trajectory compression reduces the `flux_trajectory.atgtt` archive `21.55`#sym.times (`1,596,672` #sym.arrow.r `74,080` bytes) at $8.54 times 10^(-7)$ relative flux error.

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.9pt)
    #table(
      columns: (1.55fr, 1.15fr, 1.15fr),
      align: (left, right, right),
      table.header([*3D `JEFF-3.3` Depletion Observable*], [*`G4-CUDA` (`Extreme`)*], [*`CPU-STD` (`Standard`)*]),
      [Library / mesh / zones #sym.times nuclides], [`33G`, `16,542` cells], [`583` #sym.times `200` nuc.],
      [Depletion horizon / flux+TH solves], [`300.0 EFPD` (`20` / `41`)], [`300.0 EFPD` (`20` / `41`)],
      [Criticality `BOC` #sym.arrow.r `EOC` #keff], [#fnum(dep3d-gpu.at(10), dec: 6) #sym.arrow.r #fnum(dep3d-gpu.at(11), dec: 6)], [#fnum(dep3d-cpu.at(10), dec: 6) #sym.arrow.r #fnum(dep3d-cpu.at(11), dec: 6)],
      [Cycle reactivity swing $Delta rho$ (pcm)], [#fnum(dep3d-gpu.at(12), dec: 2)], [#fnum(dep3d-cpu.at(12), dec: 2)],
      [`EOC` burnup (GWd/tHM) / `BR`], [#fnum(dep3d-gpu.at(13), dec: 2) / #fnum(dep3d-gpu.at(14), dec: 4)], [#fnum(dep3d-cpu.at(13), dec: 2) / #fnum(dep3d-cpu.at(14), dec: 4)],
      [Fissile `Pu` `BOC` #sym.arrow.r `EOC` (kg)], [#fnum(dep3d-gpu.at(15), dec: 1) #sym.arrow.r #fnum(dep3d-gpu.at(16), dec: 1)], [#fnum(dep3d-cpu.at(15), dec: 1) #sym.arrow.r #fnum(dep3d-cpu.at(16), dec: 1)],
      [`EOC` $T_"fuel"$ / $T_"clad"$ / $T_"Na,out"$ (K)], [#fnum(dep3d-gpu.at(17), dec: 1) / #fnum(dep3d-gpu.at(18), dec: 1) / #fnum(dep3d-gpu.at(19), dec: 1)], [#fnum(dep3d-cpu.at(17), dec: 1) / #fnum(dep3d-cpu.at(18), dec: 1) / #fnum(dep3d-cpu.at(19), dec: 1)],
      [Max atom-balance relative error], [#snum(dep3d-gpu.at(20), sig: 3)], [#snum(dep3d-cpu.at(20), sig: 3)],
      [Total wall time (s) / breakdown], [#fnum(dep3d-gpu.at(21), dec: 2) s (`XS` #fnum(dep3d-gpu.at(22), dec: 2), `N` #fnum(dep3d-gpu.at(23), dec: 2))], [#fnum(dep3d-cpu.at(21), dec: 1) s (`XS` #fnum(dep3d-cpu.at(22), dec: 1), `N` #fnum(dep3d-cpu.at(23), dec: 1))],
    )
  ],
  caption: [Full-core 3D 33-group `JEFF-3.3` Superphénix `300-EFPD` depletion benchmark (`results/v0.2.0/{gpu,cpu}/deplete_3d/deplete_3d_summary.csv`). Peak VRAM on `G4-CUDA`: #fnum(dep3d-gpu-meta.at(13), dec: 1) MiB; `CRAM` stage: #fnum(dep3d-gpu.at(25), dec: 2) s GPU vs. #fnum(dep3d-cpu.at(25), dec: 2) s CPU.],
) <tab:deplete-3d>

= Multi-Scale Liquid-Sodium Thermal-Hydraulics

== Core-Wide Multi-Channel Equilibrium & Radial Pin Conduction

#hw-strip-gpu("th_demo", sw-th.at(5), vram-mib: sw-th.at(6), note: [Extreme `(24+12+12)x1000 RZ`, `160+40` shells])

A `48` #sym.times `1,000` axisymmetric `RZ` verification fixture (`48,000` cells: `24` IC MOX, `12` OC MOX, `12` radial blanket rings, $Delta z = 0.10 thin "cm"$; $P_"th" = 1.0 thin "GW"_"th"$, $T_"in" = 668.15 thin "K"$, $mdot_"core" = 5,300 thin "kg/s"$) couples `TransportSP3`, resonant $attach("Fe", tl: 56)$ steel shielding, mass-conserving mesh dilation, Cheng--Todreas flow splitting @cheng1986 (`SchadModified` @kazimi1976 on MOX), conservative liquid-sodium enthalpy transport @fink1995, and `200`-shell (`160` MOX @carbajo2001 @lucuta1996 + `40` Type 316Ti @ponomarev2022_p1 / baseline 316 @kim1975) radial `TDMA` pins with Ross--Stoute gap conductance @ross1962. Anderson acceleration @walker2011 ($m_"AA" = 4$) converges in #th-summary.at(3) outer iterations vs. #th-summary.at(4) for Picard at #snum(th-summary.at(5), sig: 3) enthalpy balance error (@tab:th-summary, @tab:th-channels, @fig:th-rz-maps, @fig:th-pin-conv).

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (1.62fr, 1.24fr, 1.14fr),
      align: (left, right, left),
      table.header([*Observable*], [*Value*], [*Model / Gate*]),
      [Isothermal cold #keff / Hot #keff], [#fnum(th-summary.at(0), dec: 6) / #fnum(th-summary.at(1), dec: 6)], [Doppler + Na + $epsilon_z$ fixture],
      [Net power reactivity defect $Delta rho$ (pcm)], [#fnum(th-summary.at(2), dec: 2)], [Stabilizing negative feedback],
      [Doppler component $Delta rho_"Dopp"$ (pcm)], [#fnum(th-summary.at(17), dec: 2)], [Fuel + resonant $attach("Fe", tl: 56)$],
      [Sodium density: core / central IC (pcm)], [#fnum(th-summary.at(18), dec: 2, plus: true) / #fnum(th-summary.at(19), dec: 2, plus: true)], [Spectral hardening vs. leakage],
      [Fuel thermal expansion $Delta rho_"exp"$ (pcm)], [#fnum(th-summary.at(20), dec: 2)], [Mass-conserving dilation],
      [Anderson ($m_"AA" = 4$) vs. Picard iters], [#th-summary.at(3) vs. #th-summary.at(4)], [$Delta T < 10^(-5) thin "K"$],
      [Global steady energy balance rel. error], [#snum(th-summary.at(5), sig: 3)], [Gate $< 1.0 times 10^(-12)$],
      [Peak fuel / inner / outer clad temp. (K)], [#fnum(th-summary.at(6), dec: 1) / #fnum(th-summary.at(15), dec: 1) / #fnum(th-summary.at(7), dec: 1)], [316Ti solidus `1,683 K`],
      [Mean / peak sodium outlet temp. (K)], [#fnum(th-summary.at(8), dec: 1) / #fnum(th-summary.at(9), dec: 1)], [Liquid-Na EOS @fink1995],
      [Radial blanket flow share (%)], [#fnum(th-summary.at(16), dec: 2)%], [3-zone graded `RB UO2`],
      [Minimum boiling margin $Delta T_"sub"$ (K)], [#fnum(th-summary.at(10), dec: 1)], [$Tsat - Tcool > 10 thin "K"$],
      [Core pressure drop $Delta P_"core"$ (kPa)], [#fnum(th-summary.at(11), dec: 1)], [Cheng--Todreas bundle loss],
      [Axial / radial thermal strain ($epsilon_z, epsilon_r$, %)], [#fnum(th-summary.at(12), dec: 4) / #fnum(th-summary.at(13), dec: 4)], [Mass-conserving dilation],
      [Control-rod driveline shift $Delta z_"CR"$ (cm)], [#fnum(th-summary.at(14), dec: 3, plus: true)], [Diagnostic rods-out shift],
    )
  ],
  caption: [Coupled multiphysics steady-state equilibrium and reactivity components on the `48x1000 RZ` verification fixture (`th_demo/th_summary.csv`).],
) <tab:th-summary>

#[
  #figure(
    kind: table,
    block(breakable: false)[
      #set text(size: 7.7pt)
      #set table(inset: (x: 3.4pt, y: 2.3pt))
      #table(
        columns: (0.40fr, 0.78fr, 0.90fr, 0.90fr, 0.90fr, 0.96fr, 1.00fr, 0.96fr, 0.94fr),
        align: (center, left, right, right, right, right, right, right, right),
        table.header(
          [*Ch*], [*Zone*], [*$mdot_c$ (kg/s)*], [*Power (MW)*], [*$T_"out"$ (K)*], [*$T_"eff,max"$ (K)*], [*$T_"fuel,max"$ (K)*], [*$T_"clad,max"$ (K)*], [*$Delta T_"boil"$ (K)*],
        ),
        ..for i in range(1, calc.min(th-channels.len(), 21)) {
          let ch = th-channels.at(i)
          (
            [#ch.at(0)],
            [#ch.at(1)],
            fnum(ch.at(2), dec: 2),
            fnum(ch.at(3), dec: 2),
            fnum(ch.at(4), dec: 1),
            fnum(ch.at(5), dec: 1),
            fnum(ch.at(6), dec: 1),
            fnum(ch.at(7), dec: 1),
            fnum(ch.at(8), dec: 1),
          )
        },
      )
    ],
    caption: [Per-ring common-plenum mass flow, thermal power, outlet sodium temperature, peak pellet/clad temperatures, and subcooling margin (first `20` of #(th-channels.len() - 1) radial rings, `th_demo/channels.csv`).],
  ) <tab:th-channels>
]

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "th_demo/rz_t_fuel_heatmap.svg", width: 100%),
    image(cra-root + "th_demo/rz_t_na_heatmap.svg", width: 100%),
  ),
  caption: [2D `RZ` effective Doppler fuel temperature $Teff(r, z)$ (left, `Inferno`) and liquid-sodium temperature $Tcool(r, z)$ (right, `Viridis`). _(Visual SVGs from `CPU-STD` `20x400` run.)_],
) <fig:th-rz-maps>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "th_demo/pin_radial_temp.svg", width: 100%),
    image(cra-root + "th_demo/picard_convergence.svg", width: 100%),
  ),
  caption: [Peak-node radial pin profile $T(r)$ across pellet, gap, and cladding (left), and Anderson ($m_"AA" = 4$) vs. Picard convergence (right). _(Visual SVGs from `CPU-STD` `104`-shell run.)_],
) <fig:th-pin-conv>

== Wire-Wrapped `546`-Subchannel Mixing & Limiting-Assembly Zoom

#hw-strip-gpu("m8a_bench", sw-m8a.at(5), vram-mib: sw-m8a.at(6), bw-gbps: sw-m8a.at(7), note: [#m8a-summary.at(11) zoomed SAs, #fint(m8a-summary.at(13)) sc])

The flat-`SoA` signed-CSR subchannel solver resolves `546` subchannels (`486` interior + `54` edge + `6` corner) per `271`-pin MOX bundle and `186` subchannels per `91`-pin radial blanket bundle. On the standalone `20%`-tilted MOX bundle (`60` axial layers, `48+16` shells), Cheng--Todreas wire-wrap mixing @cheng1986 ($kappa_s$ denoted $kappa$ in @atz2021) attenuates intra-bundle outlet $Delta T_"out"$ from #fnum(m8a-summary.at(6), dec: 2) K (unmixed) to #fnum(m8a-summary.at(7), dec: 2) K (mix + conduction) and #fnum(m8a-summary.at(8), dec: 2) K (full mix + swirl), shifting peripheral sodium by #fnum(m8a-summary.at(9), dec: 2) K (@fig:subchannel-mixing). Zooming the top #m8a-summary.at(11) limiting MOX assemblies (#fint(m8a-summary.at(13)) subchannels, #fint(m8a-summary.at(12)) explicit pins) finishes in #fnum(m8a-summary.at(21), dec: 2) s solver time with maximum enthalpy balance error #snum(m8a-summary.at(14), sig: 3) (@tab:subchannel-zoom).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.7pt)
    #set table(inset: (x: 3.4pt, y: 2.7pt))
    #table(
      columns: (0.34fr, 0.40fr, 0.78fr, 0.72fr, 0.86fr, 0.86fr, 0.84fr, 0.84fr, 0.82fr, 0.78fr),
      align: (right, right, left, right, right, right, right, right, right, right),
      table.header(
        [*\#*], [*T1*], [*SA `(q,r)`*], [*P (MW)*], [*T1 $T_"f,max"$*], [*T2a $T_"f,max"$*], [*T1 $T_"ci,max"$*], [*T2a $T_"ci,max"$*], [*Max $T_"Na"$*], [*$Delta T_"out"$*],
      ),
      ..for i in range(1, calc.min(m8a-zoom-rows.len(), 16)) {
        let r = m8a-zoom-rows.at(i)
        (
          [#i],
          [#r.at(0)],
          [#r.at(1) (#r.at(2),#r.at(3))],
          fnum(r.at(5), dec: 2),
          fnum(r.at(8), dec: 1),
          fnum(r.at(9), dec: 1),
          fnum(r.at(10), dec: 1),
          fnum(r.at(11), dec: 1),
          fnum(r.at(13), dec: 1),
          fnum(r.at(14), dec: 1),
        )
      },
    )
  ],
  caption: [Top `15` of #(m8a-zoom-rows.len() - 1) limiting MOX assemblies zoomed to `546`-subchannel / `271`-pin Tier 2a resolution, sorted by Tier 2a peak fuel temperature (`#` = limiting rank; `T1` = original Tier 1 rank; temperatures in K; `m8a_zoom_assemblies.csv`).],
) <tab:subchannel-zoom>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(rag-root + "m8a_bench/m8a_hot_sa_subchannels.svg", width: 100%),
    image(rag-root + "m8a_bench/m8a_mixing_comparison.svg", width: 100%),
  ),
  caption: [Limiting MOX assembly (`SA #`#m8a-hot-row.at(1)) `546`-subchannel outlet sodium map (`p20`--`max` scale, left) and axial wire-wrap attenuation of $Delta T_"out"(z)$ (right).],
) <fig:subchannel-mixing>

== Whole-Core `117,493`-Pin / `237,318`-Subchannel GPU-Accelerated Coupling

#hw-strip-gpu("m8b_bench", sw-m8b.at(5), vram-mib: sw-m8b.at(6), bw-gbps: sw-m8b.at(7), note: [`220,560x33G` + `117,493` pins / `237,318` sc])

Whole-core GPU coupling eliminates selective zooming by solving all #fint(m8b-kv.at("tier2b_th_pins")) explicit radial `TDMA` pins and all #fint(m8b-kv.at("tier2b_th_subchannels")) wire-wrapped liquid-sodium subchannels (`60L`, `48+16` shells) simultaneously alongside live `v0.2.0` `JEFF-3.3` `33G` `1G-odCMFD` neutronics (#fint(m8b-kv.at("spx33g_cells")) #sym.times #m8b-kv.at("spx33g_groups")G = #fint(m8b-kv.at("spx33g_unknowns")) DoFs) and batched `CRAM-16` depletion (#fint(m8b-kv.at("cram_zones")) zones, `8` chunks). The entire stage completes inside #fnum(m8b-kv.at("peak_vram_mib"), dec: 1) MiB VRAM (`< 6,144 MiB` gate) with `33G` #keff `=` #fnum(m8b-kv.at("spx33g_keff"), dec: 6) matching Chapter 3.1 exactly (@tab:gpu-fullcore, @fig:gpu-tier2b).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 8.0pt)
    #set table(inset: (x: 4.5pt, y: 2.9pt))
    #table(
      columns: (1.58fr, 1.18fr, 1.24fr),
      align: (left, right, left),
      table.header([*Observable (`m8b_summary.csv`)*], [*Value (`G4-CUDA`)*], [*Notes / Scale*]),
      [GPU target / precision tier], [`RTX PRO 6000` (`sm_120`)], [Tier: #raw(m8b-kv.at("precision_tier"))],
      [`Conf1` mesh & library], [#raw(m8b-kv.at("mesh_subdivision") + "x" + m8b-kv.at("n_axial") + "L") (#fint(m8b-kv.at("n_cells_3d")) cells)], [`JEFF-3.3` `33G` PCHIP],
      [Forward #keff / Adjoint #keffAdj], [#fnum(m8b-kv.at("keff_fwd"), dec: 6) / #fnum(m8b-kv.at("keff_adj"), dec: 6)], [Mismatch: #snum(m8b-kv.at("adj_mismatch_pcm"), sig: 3) pcm],
      [Reconstructed core pins (`SP3`)], [#fint(m8b-kv.at("reconstructed_pins"))], [919-SA MOX + RB pins],
      [Tier 2b `33G` library ID], [Schema `2.0.0` `33G` PCHIP], [#raw(m8b-kv.at("spx33g_library_id"))],
      [Tier 2b `33G` `SP3` scale & #keff], [#fint(m8b-kv.at("spx33g_cells")) #sym.times `33G` (#fnum(m8b-kv.at("spx33g_keff"), dec: 6))], [#m8b-kv.at("fullcore33g_cmfd_cycles") CMFD / #m8b-kv.at("spx33g_fine_sweeps") sweeps],
      [Tier 2b `33G` wall / kernel BW], [#fnum(m8b-kv.at("spx33g_wall_s"), dec: 3) s / #fnum(m8b-kv.at("spx33g_kernel_bw_gbps"), dec: 1) GB/s], [CMFD #fnum(m8b-kv.at("spx33g_cmfd_wall_s"), dec: 3) s / Fine #fnum(m8b-kv.at("spx33g_fine_wall_s"), dec: 3) s],
      [Batched `CRAM-16` zones / atom err.], [#fint(m8b-kv.at("cram_zones")) (#m8b-kv.at("cram_chunks") chunks) / #snum(m8b-kv.at("cram_atom_err"), sig: 3)], [Wall: #fnum(m8b-kv.at("cram_wall_s"), dec: 3) s],
      [Tier 2b TH pins / subchannels], [#fint(m8b-kv.at("tier2b_th_pins")) / #fint(m8b-kv.at("tier2b_th_subchannels"))], [`60L`, `48+16` sh (#fnum(m8b-kv.at("tier2b_th_wall_s"), dec: 3) s)],
      [Peak fuel / inner clad / Na (K)], [#fnum(m8b-kv.at("tier2b_t_fuel_max_k"), dec: 1) / #fnum(m8b-kv.at("tier2b_t_clad_in_max_k"), dec: 1) / #fnum(m8b-kv.at("tier2b_t_na_out_max_k"), dec: 1)], [Bal. err.: #snum(m8b-kv.at("tier2b_energy_bal_err"), sig: 3)],
      [Peak VRAM / pure solver wall], [#fnum(m8b-kv.at("peak_vram_mib"), dec: 1) MiB / #fnum(m8b-kv.at("solver_wall_s"), dec: 2) s], [Kernel #fnum(m8b-kv.at("kernel_mem_bw_gbps"), dec: 1) GB/s; PCIe #fnum(m8b-kv.at("pcie_xfer_mib"), dec: 1) MiB],
    )
  ],
  caption: [Whole-core GPU neutronics, batched `CRAM-16`, and `117,493`-pin / `237,318`-subchannel Tier 2b TH observables from `report_assets_gpu/m8b_summary.csv`.],
) <tab:gpu-fullcore>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    align: horizon,
    image(rag-root + "m8b_gpu_subchannel_outlet.svg", width: 100%),
    image(rag-root + "m8b_gpu_hot_pin_axial.svg", width: 100%),
  ),
  caption: [Whole-core GPU Tier 2b clad-limiting `546`-subchannel outlet sodium map (`p20`--`max`, left) and hot MOX pin axial thermal profile from `subchannel_pin_tdma_f64` (right).],
) <fig:gpu-tier2b>

= Stationary Reactivity Feedbacks & Coupled Transient Dynamics

== Stationary `KGH` Reactivity Feedback Balance

#hw-strip-gpu("kgh_bench", sw-kgh.at(5), vram-mib: sw-kgh.at(6), note: [2G `48x1000 RZ` verification fixture])

Four coupled steady states on the synthetic 2-group ($E_"cut" = 500 thin "keV"$) `48` #sym.times `1,000` `RZ` verification fixture ($P_"nom" = 1.0 thin "GW"_"th"$, $mdot_"core" = "5,300 kg/s"$, $Delta T_c = #fnum(kgh-summary.at(7), dec: 1) thin "K"$, central $attach("B", tl: 10)$ curtain at $z_"CR" = 50 thin "cm"$, $w_"pad" = 0.0$) solve the stationary reactivity balance $Delta rho = k thin Delta T_"in" + g thin Delta(Delta T_c) + h thin (Delta P \/ P_0)$ (@tab:kgh).

*Model-Bias Assessment.* The large magnitude gaps relative to Superphénix start-up measurements @garcia_cervantes2019 are structural properties of the synthetic `RZ` fixture rather than solver error: (i) *power coefficient $h$ (`-9.45` vs. `-3.10 pcm/%`, `3.05`#sym.times):* the compact supercritical `1.0 GWth` fixture ($k_0 = #fnum(kgh-summary.at(6), dec: 4)$) exhibits higher reactivity worth per unit axial fuel expansion and steeper axial flux gradients across its central absorber curtain than the full `3.0 GWth` `919`-SA core; (ii) *inlet coefficient $k$ (`-2.39` vs. `-1.41 pcm/K`, `1.69`#sym.times):* the coarse 2-group energy split over-weights low-energy $attach("U", tl: 238)$ Doppler capture and radial leakage relative to a `33`-group fast slowing-down spectrum; and (iii) *core-rise coefficient $g$ (`-0.69` vs. `-1.20 pcm/K`, `0.58`#sym.times):* the 1D radial-ring `CRDL`/diagrid proxy omits wrapper bowing and upper-plenum thermal mixing. @tab:kgh therefore verifies the *sign consistency, numerical conditioning, and coupled `3x3` extraction workflow* of the stationary feedback solver, not physical validation of plant `KGH` constants.

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (1.62fr, 1.15fr, 1.23fr),
      align: (left, right, left),
      table.header([*Observable*], [*ATOME (2G RZ)*], [*Superphénix Ref. / Notes*]),
      [Inlet coefficient $k$ (pcm/K)], [#fnum(kgh-summary.at(0), dec: 3)], [#fnum(kgh-summary.at(3), dec: 2) (Table 9.7 @garcia_cervantes2019)],
      [Core temperature-rise coeff. $g$ (pcm/K)], [#fnum(kgh-summary.at(1), dec: 3)], [#fnum(kgh-summary.at(4), dec: 2) (Table 9.7 @garcia_cervantes2019)],
      [Power coefficient $h$ (pcm/%)], [#fnum(kgh-summary.at(2), dec: 3)], [#fnum(kgh-summary.at(5), dec: 2) (Table 9.7 @garcia_cervantes2019)],
      [Nominal $k_0$ / $Delta T_c$ (K)], [#fnum(kgh-summary.at(6), dec: 6) / #fnum(kgh-summary.at(7), dec: 1)], [$P_"nom" = #fnum(kgh-summary.at(8), dec: 1) thin "MW"_"th"$],
      [$Delta rho(+10 thin "K" thin T_"in")$ (pcm)], [#fnum(kgh-summary.at(9), dec: 2)], [Diagrid + `CRDL` + Doppler],
      [$Delta rho(-10% thin mdot_"core")$ (pcm)], [#fnum(kgh-summary.at(10), dec: 2)], [`CRDL` + core heating],
      [$Delta rho(+5% thin P, +5% thin mdot)$ (pcm)], [#fnum(kgh-summary.at(11), dec: 2)], [Doppler + $epsilon_z$ + `CRDL`],
    )
  ],
  caption: [Stationary `KGH` reactivity feedback coefficients on the synthetic 2-group `48x1000 RZ` verification fixture (`kgh_bench/kgh_summary.csv`).],
) <tab:kgh>

== Super-Prompt-Critical Rod-Ejection Excursion (`+1.15 $` `PCQM` vs. `Direct BDF-2`)

#hw-strip-gpu("transient_demo", sw-trans.at(5), vram-mib: sw-trans.at(6), note: [Extreme `16x40 RZ x 4,800 BDF-2`])

Time-domain multiphysics coupling is verified on (i) a 100-step null transient (`ANSI/ANS-5.1` decay heat @ans51_2014) and (ii) a calibrated `+1.15` #beff super-prompt-critical rod-ejection excursion (`1.0 ms` withdrawal over `12.0 ms`, `16` #sym.times `40 RZ`, `80`-shell pins). Adaptive `PCQM` @dulla2008 (`Radau IIA` @hairer1996) reproduces `4,800`-step `Direct BDF-2` peak burst power within #fnum(trans-summary.at(5), dec: 4)% and total integrated energy to #fnum(trans-summary.at(8), dec: 4)% (@tab:transient, @fig:transient-power, @fig:transient-rho-temp).

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (1.66fr, 1.24fr, 1.10fr),
      align: (left, right, left),
      table.header([*Observable*], [*Value*], [*Model / Gate*]),
      [Null-transient drift (`PCQM` / `BDF-2`)], [#snum(trans-summary.at(0), sig: 3) / #snum(trans-summary.at(1), sig: 3)], [Gate $< 1.0 times 10^(-10)$],
      [Calibrated static rod worth (\$)], [#fnum(trans-summary.at(2), dec: 3)], [Central $attach("B", tl: 10)$ curtain],
      [Peak power (`PCQM` / `BDF-2`, W)], [#snum(trans-summary.at(3), sig: 4) / #snum(trans-summary.at(4), sig: 4)], [Prompt excursion burst],
      [Peak power mismatch (%)], [#fnum(trans-summary.at(5), dec: 4)%], [Gate $< 0.50%$],
      [Integrated energy (`PCQM` / `BDF-2`, MJ)], [#fnum(trans-summary.at(6), dec: 3) / #fnum(trans-summary.at(7), dec: 3)], [Over `12.0 ms` excursion],
      [Total energy mismatch (%)], [#fnum(trans-summary.at(8), dec: 4)%], [Gate $< 0.20%$],
      [Steps (`PCQM` (rej.) vs. `BDF-2`)], [#fint(trans-summary.at(9)) (#trans-summary.at(10)) vs. #fint(trans-summary.at(11))], [Exact step counts],
      [Peak fuel / clad / Na temp. (K)], [#fnum(trans-summary.at(12), dec: 1) / #fnum(trans-summary.at(13), dec: 1) / #fnum(trans-summary.at(14), dec: 1)], [Within solidus limits],
      [Minimum boiling margin $Delta T_"sub"$ (K)], [#fnum(trans-summary.at(15), dec: 1)], [Above boiling alarm],
    )
  ],
  caption: [Null-transient conservation and `+1.15` #beff rod-ejection cross-check (`transient_demo/transient_summary.csv`).],
) <tab:transient>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "transient_demo/power_pcqm_vs_bdf2.svg", width: 100%),
    image(cra-root + "transient_demo/power_log_pcqm_vs_bdf2.svg", width: 100%),
  ),
  caption: [Prompt-burst power $P(t) \/ P_0$ comparing `PCQM` (solid) and `Direct BDF-2` (dashed) on linear (left) and `log10` (right) scales. _(Visual SVGs from `CPU-STD` `8x20` run.)_],
) <fig:transient-power>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(cra-root + "transient_demo/reactivity_pcm.svg", width: 100%),
    image(cra-root + "transient_demo/peak_temps_k.svg", width: 100%),
  ),
  caption: [Dynamic reactivity $rho(t)$ (`pcm`, left) and peak fuel/cladding/sodium temperatures (right) across the `12 ms` burst. _(Visual SVGs from `CPU-STD` `8x20` run.)_],
) <fig:transient-rho-temp>

== Multi-Second Adaptive `PCQM` Relaxation & Above-Core Load-Pad Flowering

Longer verification transients exercise adaptive macro-step relaxation and structural flowering @iaea2014_td1742. Following a stylized `-25 pcm` Superphénix-scale negative reactivity insertion (`NRI`, modeled on the negative-step transient class in @ponomarev2022_p2, which examines `-50 pcm` `MOFC1` and `-74 pcm` `RS` steps), `pcqm_ctrl` relaxes $Delta t_"shape"$ smoothly to #fnum(phenix-summary.at(0), dec: 1) ms. On the Phénix EOL `CRW` fixture (`160 MW` scaled `16` #sym.times `36 RZ`), enabling `ACLP` flowering ($w_"pad" = 0.5$) attenuates peak relative power and $Delta T_"out"$ relative to $w_"pad" = 0.0$ (@tab:nri-aclp, @fig:nri-aclp).

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (1.56fr, 1.14fr, 1.30fr),
      align: (left, right, left),
      table.header([*Transient Observable*], [*Value*], [*Model / Gate*]),
      [Stylized `-25 pcm` `NRI` max $Delta t_"shape"$ (ms)], [#fnum(phenix-summary.at(0), dec: 1)], [Gate $gt.eq 50.0 thin "ms"$ (`pcqm_ctrl`)],
      [Phénix `CRW` ($w_"pad" = 0.5$ `ACLP` on)], [#fnum(phenix-summary.at(2), dec: 4) $P\/P_0$], [$Delta T_"out" = #fnum(phenix-summary.at(4), dec: 2) thin "K"$, $T_"fuel" = #fnum(phenix-summary.at(6), dec: 1) thin "K"$],
      [Phénix `CRW` ($w_"pad" = 0.0$ `ACLP` off)], [#fnum(phenix-summary.at(3), dec: 4) $P\/P_0$], [$Delta T_"out" = #fnum(phenix-summary.at(5), dec: 2) thin "K"$ ($T_"fuel"$ unlogged)],
    )
  ],
  caption: [Stylized `-25 pcm` Superphénix-scale `NRI` relaxation and Phénix EOL `CRW` observables (`phenix_crw/phenix_crw_summary.csv`). Peak $T_"fuel"$ is recorded only for the `ACLP`-on reference leg in the CSV schema.],
) <tab:nri-aclp>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image("assets/spx_nri_step_relaxation_labeled.svg", width: 100%),
    image(cra-root + "m7a_scorecard/phenix_crw/phenix_crw_power_temp.svg", width: 100%),
  ),
  caption: [Adaptive `PCQM` macro-step relaxation after a stylized `-25 pcm` Superphénix-scale `NRI` (left; title-only display derivative `report/assets/spx_nri_step_relaxation_labeled.svg`, SHA-256 `cd8d0311`, derived from untouched raw Drive SVG `spx_nri_step_relaxation.svg`, SHA-256 `f0b2dcdf`) and Phénix EOL `CRW` power with vs. without `ACLP` flowering (right). _(Visual SVGs from `CPU-STD` run.)_],
) <fig:nri-aclp>

== Full-Core 3D 33-Group `JEFF-3.3` Superphénix `100 s` Transients

#hw-strip-gpu("transient_3d", str(float(tr3d-gpu-meta.at(8)) / 1000.0), vram-mib: tr3d-gpu-meta.at(13), bw-gbps: tr3d-gpu-meta.at(14), note: [`919 SA x 18L x 33G`, `CRW` + `ULOF`])

`transient-3d-bench` advances the full `919`-assembly Superphénix `CMP` core (`16,542` `Hex1x18L` cells, `33G` `JEFF-3.3` PCHIP, `k0 =` #fnum(tr3d-gpu-rows.at(1).at(5), dec: 6)) through coupled `100.0 s` `CRW` and `ULOF` transients using `PCQM` + `1G-CMFD` with `0` macro-step rejections. On `G4-CUDA`, both scenarios run *faster than real time* (`CRW`: #fnum(tr3d-gpu-rows.at(1).at(8), dec: 2) s = #fnum(tr3d-gpu-rows.at(1).at(9), dec: 2)#sym.times RT; `ULOF`: #fnum(tr3d-gpu-rows.at(2).at(8), dec: 2) s = #fnum(tr3d-gpu-rows.at(2).at(9), dec: 2)#sym.times RT; `PASS < RT`), matching the `CPU-STD` physics trajectory to all `6` printed decimal places at `6.6`--`6.9`#sym.times speedup (@tab:transient-3d).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.0pt)
    #set table(inset: (x: 2.5pt, y: 2.8pt))
    #table(
      columns: (0.64fr, 0.90fr, 0.90fr, 0.56fr, 0.80fr, 0.68fr, 0.68fr, 0.68fr, 0.64fr),
      align: (left, right, right, right, right, right, right, right, right),
      table.header([*Scenario*], [*GPU Wall (s)*], [*CPU Wall (s)*], [*Steps (rej.)*], [*$P_"peak"$ / $P_"end"$*], [*$T_"fuel,max"$ (K)*], [*$T_"clad,max"$ (K)*], [*$T_"Na,max"$ (K)*], [*$Delta T_"sub"$ (K)*]),
      ..for (idx, lbl) in ((1, "CRW 100 s"), (2, "ULOF 100 s")) {
        let rg = tr3d-gpu-rows.at(idx)
        let rc = tr3d-cpu-rows.at(idx)
        (
          [*#lbl*],
          [#fnum(rg.at(8), dec: 2) (#fnum(rg.at(9), dec: 2)#sym.times RT)],
          [#fnum(rc.at(8), dec: 2) (#fnum(rc.at(9), dec: 2)#sym.times RT)],
          [#rg.at(12) (#rg.at(13))],
          [#fnum(rg.at(16), dec: 3) / #fnum(rg.at(17), dec: 3)],
          fnum(rg.at(20), dec: 1),
          fnum(rg.at(21), dec: 1),
          fnum(rg.at(22), dec: 1),
          fnum(rg.at(23), dec: 1),
        )
      },
    )
  ],
  caption: [Full-core 3D `33G` `JEFF-3.3` Superphénix `100 s` `CRW` and `ULOF` transients (`results/v0.2.0/{gpu,cpu}/transient_3d/transient_3d_summary.csv`). Peak VRAM on `G4-CUDA`: #fnum(tr3d-gpu-meta.at(13), dec: 1) MiB; HFP initialization: `3.45 s` GPU vs. `61.09 s` CPU.],
) <tab:transient-3d>

= Uncertainty Quantification, Wilks Tolerance Bounds & `ATG` Acceleration

== Warp-Batched 33-Group Control-Rod Parametric Sweep

#hw-strip-gpu("m8c_scurve", sw-m8c-sc.at(5), vram-mib: sw-m8c-sc.at(6), bw-gbps: sw-m8c-sc.at(7), note: [`21` concurrent lanes, `22.64 GiB` total batch VRAM (`~1.08 GiB/lane`)])

Evaluating the `21`-point `21-SCP` control-rod worth S-curve on the full `919`-assembly `Tri(1)x40Lx33G` core (#fint(m8c-scurve-row.at(1)) cells, built-in 10-region `ECCO-33` tables for warp-batched solver scaling) runs all `21` insertion states simultaneously in a single GPU batch (`1` batch #sym.times `21` lanes, #fnum(m8c-scurve-row.at(12), dec: 2) GiB *total* aggregate VRAM across all `21` lanes, or `~1.08 GiB/lane`, matching `23,190.2 MiB` = `22.65 GiB` peak stage VRAM). Batched execution finishes in #fnum(m8c-scurve-row.at(7), dec: 2) s vs. #fnum(m8c-scurve-row.at(6), dec: 2) s independent (*#fnum(m8c-scurve-row.at(8), dec: 2)#sym.times genuine speedup*), matching independent eigenvalues to `max` $abs(Delta k) = #snum(m8c-scurve-row.at(9), sig: 3)$ with positive inserted worth #fnum(m8c-scurve-row.at(11), dec: 2) pcm (@tab:m8c-scurve, @fig:m8c-scurve).

*Reconciliation with @tab:spx-core and @tab:spx-presets (`-8,231.38 pcm`).* Two deliberate modeling differences explain why @tab:m8c-scurve reports +#fnum(m8c-scurve-row.at(11), dec: 2) pcm while @tab:spx-core (`spx_startup`) and @tab:spx-presets (`spx_ce`) report `-8,231.38 pcm`: (i) *cross-section library:* `m8c_scurve` uses the built-in 10-region `ECCO-33` table set (`SpxCoreProblem`), whereas @tab:spx-core and @tab:spx-presets evaluate the live 22-nuclide `JEFF-3.3` `33G` PCHIP library (`k_ARO = 1.028010`, `k_ARI = 0.947807`); and (ii) *sign convention:* `m8c_scurve` defines positive inserted worth $Delta rho_"ins" = rho_"ARO" - rho_"ARI" > 0$ (with $rho(k) = (1 - 1\/k) times 10^5$), whereas @tab:spx-core and @tab:spx-presets report signed reactivity change $Delta rho = rho_"ARI" - rho_"ARO" < 0$.

#figure(
  kind: table,
  block(breakable: false)[
    #table(
      columns: (1.50fr, 1.05fr, 1.45fr),
      align: (left, right, left),
      table.header([*Parametric Sweep Observable*], [*Value*], [*Configuration / Gate*]),
      [Full-core mesh / energy groups], [#raw(m8c-scurve-row.at(0)) (#fint(m8c-scurve-row.at(1)) cells)], [#m8c-scurve-row.at(2) groups (`919` SAs, built-in `ECCO-33`)],
      [Points / concurrent lanes / batches], [#m8c-scurve-row.at(3) / #m8c-scurve-row.at(4) / #m8c-scurve-row.at(5)], [Total batch VRAM: #fnum(m8c-scurve-row.at(12), dec: 2) GiB (`~1.08 GiB/lane`)],
      [Batched vs. independent wall (s)], [#fnum(m8c-scurve-row.at(7), dec: 2) / #fnum(m8c-scurve-row.at(6), dec: 2)], [Speedup: *#fnum(m8c-scurve-row.at(8), dec: 2)#sym.times*],
      [Eigenvalue / flux parity], [#snum(m8c-scurve-row.at(9), sig: 3) / #snum(m8c-scurve-row.at(10), sig: 3)], [Gate $abs(Delta k) lt.eq 1.0 times 10^(-10)$],
      [`21-SCP` inserted worth (pcm)], [+#fnum(m8c-scurve-row.at(11), dec: 2)], [$rho_"ARO" - rho_"ARI"$ (`ECCO-33`, `0%`--`100%`)],
    )
  ],
  caption: [Full-core `Tri(1)x40Lx33G` warp-batched `21-SCP` S-curve verification on built-in 10-region `ECCO-33` tables (`m8c_bench/scurve/scurve_summary.csv`). Total aggregate VRAM for all `21` concurrent lanes is `22.64 GiB` (`~1.08 GiB/lane`); sign convention is positive inserted worth $rho_"ARO" - rho_"ARI"$.],
) <tab:m8c-scurve>

#figure(
  image(rag-root + "m8c_bench/scurve/scurve.svg", width: 52%),
  caption: [Warp-batched `220,560x33G` `21-SCP` positive inserted reactivity worth curve (built-in 10-region `ECCO-33`, `max` $abs(Delta k) = #snum(m8c-scurve-row.at(9), sig: 3)$).],
) <fig:m8c-scurve>

== Live 22-Nuclide `JEFF-3.3` 33-Group Steady-State BEPU (Tier 1 Baseline)

#hw-strip-gpu("m8c_steady", sw-m8c-st.at(5), vram-mib: sw-m8c-st.at(6), bw-gbps: sw-m8c-st.at(7), note: [`93` i.i.d. SRS, `95` inputs, `0` failed])

@tab:uq-inputs documents every uncertain parameter sampled in Sections 7.2--7.4 so the nonparametric Wilks ensembles can be evaluated independently of companion specifications.

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.1pt)
    #set table(inset: (x: 3.0pt, y: 2.5pt))
    #table(
      columns: (1.00fr, 0.56fr, 1.56fr, 1.18fr),
      align: (left, center, left, left),
      table.header([*Ensemble / Group*], [*Count*], [*Parameters / Reactions / Nuclide Scope*], [*Law & $1 sigma$ Spread*]),
      [Steady ND (`Secs. 7.2--7.3`)], [`91`], [`20` covariance-bearing nuclides of the `22`-nuc. `JEFF-3.3` `MF=31/33/35` bundle (`B-10/11`, `C`, `O-16`, `Na-23`, `Cr-52/53`, `Mn-55`, `Fe-54/56/57`, `Ni-58/60`, `Mo-95`, `U-235/238`, `Pu-238/239/240/241`; `MT=2, 4, 16, 18, 102, 452/456, 1018`)], [MVN $1 + L z$ per nuclide (no cross-nuc. corr.); clamped `[0.5, 1.5]`],
      [Steady TH (`Secs. 7.2--7.3`)], [`4`], [`fuel_conductivity`, `gap_conductance`, `wall_heat_transfer`, `bundle_friction`], [Indep. $1 + sigma z$; `5%`, `15%`, `10%`, `10%`; `[0.5, 1.5]`],
      [Transient kinetics (`Sec. 7.4`)], [`4`], [`beta_eff`, `doppler`, `neutron_speed`, `fuel_expansion` (`8x18 RZ` Phénix 2G fixture)], [Indep. $1 + sigma z$; `3%`, `10%`, `5%`, `10%`; `[0.5, 1.5]`],
      [Transient TH + scen. (`Sec. 7.4`)], [`5`], [4 steady TH closures + `rod_worth` (`CRW`) or `flow_halving_time` (`ULOF`)], [Indep. $1 + sigma z$; TH above + `5%` (`CRW`) / `10%` (`ULOF`)],
    )
  ],
  caption: [Complete uncertain-input specification for the `N = 93` i.i.d. Simple Random Sampling ensembles (`SplitMix64` counter-based PRNG + Acklam $Phi^(-1)(u)$, seed `1592592402`). Multi-group ND perturbations are collapsed by fast-core reaction-rate weights for Spearman reporting. Two bundle nuclides carry no `ERRORR` covariance tape, yielding `91 + 4 = 95` steady inputs.],
) <tab:uq-inputs>

Applying i.i.d. Simple Random Sampling across `95` coupled inputs (`91` nuclide-reaction channels propagated through `/region_nuclides/` plus four thermal-hydraulic closure multipliers) over `93` full-core `Tri(1)x40Lx33G` replicas yields both second-order one-sided (`m = 2`) @wilks1941 and exact first-order simultaneous two-sided (`m = 1`) @wilks1941 @glaeser2008 Wilks `95/95` tolerance limits in #fnum(sw-m8c-st.at(5), dec: 1) s (`0/93` failures). Criticality dispersion is $sigma(k_"hot") = #fnum(m8c-steady-k-std-pcm, dec: 1) thin "pcm"$, corresponding to linearized reactivity uncertainty $sigma(rho_"hot") = #fnum(m8c-steady-rho-std-pcm, dec: 1) thin "pcm"$ (an order-of-magnitude numerical similarity to CEA `COMAC-V2` @archier2014 $plus.minus 756 thin "pcm"$ rather than validation, given block-diagonal per-nuclide sampling without cross-nuclide correlations, `[0.5, 1.5]` multiplier clamping, and differing covariance libraries), led by $""^238"U"(n,gamma)$ (`922380_mt102`, $r_s = #fnum(spearman-of(m8c-steady-rows, "k_hot", "922380_mt102"), dec: 2, plus: true)$), $""^239"Pu"(n,f)$ ($#fnum(spearman-of(m8c-steady-rows, "k_hot", "942390_mt18"), dec: 2, plus: true)$), and $""^239"Pu"$ $chi_p$ ($#fnum(spearman-of(m8c-steady-rows, "k_hot", "942390_mt1018"), dec: 2, plus: true)$). Peak MOX fuel centerline temperature is dominated by `fuel_conductivity` and `gap_conductance` (@tab:m8c-steady, @fig:m8c-steady-cdfs). Because `95` inputs are ranked across `N = 93` replicas, Spearman coefficients carry finite-sample variability (null SE $approx 1 \/ sqrt(N - 1) approx 0.10$, giving an approximate `95%` null reference half-width of $plus.minus 0.20$) and multiple-comparison risk; without formal multiplicity control or resampling intervals, we interpret only large magnitudes ($abs(r_s) gt.eq 0.4$) as dominant associations and treat minor secondary rankings as exploratory.

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.2pt)
    #set table(inset: (x: 2.8pt, y: 2.9pt))
    #table(
      columns: (1.16fr, 0.64fr, 0.90fr, 1.04fr, 1.04fr, 0.98fr),
      align: (left, right, right, right, right, left),
      table.header(
        [*`JEFF-3.3` Steady Output*], [*Nominal*], [*Mean $plus.minus$ Std*], [*1-Sided 95/95*], [*2-Sided 95/95*], [*Top Spearman*],
      ),
      ..for (key, lbl, nom-idx, dec-n) in (
        ("k_hot", [Hot criticality #keff], 0, 5),
        ("t_fuel_peak_k", [Peak fuel $T_"f,max"$ (K)], 1, 1),
        ("t_clad_inner_peak_k", [Inner clad $T_"ci,max"$ (K)], 2, 1),
        ("t_na_out_max_k", [Max Na outlet $T_"Na,out"$ (K)], 3, 1),
        ("min_boil_margin_k", [Min boil margin (K)], 4, 1),
        ("peak_pin_w", [Peak pin power (W)], 5, 0),
        ("melt_margin_k", [Solidus margin (K)], 6, 1),
      ) {
        let r = find-output-row(m8c-steady-rows, key)
        (
          lbl,
          fnum(m8c-steady-nom.at(nom-idx), dec: dec-n),
          [#fnum(r.at(3), dec: dec-n) $plus.minus$ #fnum(r.at(4), dec: if dec-n == 5 { 4 } else { dec-n })],
          [\[#fnum(r.at(6), dec: dec-n), #fnum(r.at(7), dec: dec-n)\]],
          [\[#fnum(r.at(9), dec: dec-n), #fnum(r.at(10), dec: dec-n)\]],
          top-spearman(m8c-steady-rows, r),
        )
      },
    )
  ],
  caption: [Tier 1 `93`-replica i.i.d. SRS `22`-nuclide `JEFF-3.3` `33G` steady-state BEPU bounds (`m8c_bench/steady/{summary,nominal}.csv`, #fnum(sw-m8c-st.at(5), dec: 1) s, `2,770.2 MiB` VRAM).],
) <tab:m8c-steady>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(rag-root + "m8c_bench/steady/cdf_k_hot.svg", width: 100%),
    image(rag-root + "m8c_bench/steady/cdf_t_fuel_peak_k.svg", width: 100%),
  ),
  caption: [Tier 1 `93`-replica `JEFF-3.3` empirical CDFs for #keff (left, $sigma(k) = #fnum(m8c-steady-k-std-pcm, dec: 1) thin "pcm"$) and peak MOX fuel centerline temperature $T_"f,max"$ (right).],
) <fig:m8c-steady-cdfs>

== High-Capacity Whole-Core Tier 2b & 59-Lane Concurrent `33G` BEPU

#hw-strip-gpu("bepu_regime_a / b", hero-a-tel.at(18), vram-mib: str(float(hero-a-tel.at(14)) * 1024.0), note: [`Regime A`: #fnum(hero-a-tel.at(14), dec: 2) GiB; `Regime B`: #fnum(hero-b-tel.at(14), dec: 2) GiB])

Two high-capacity `bepu-hero` regimes extend the live `22`-nuclide `JEFF-3.3` `93`-replica ensemble inside the `94.97 GiB` GDDR7 envelope (both compact below `80 GB`, `0/93` failures):
- *Regime A (#hero-a-tel.at(6) lanes #sym.times #hero-a-tel.at(7) batches, `Tri(1)x40Lx33G`, Tier 2b TH):* Pairs every replica directly with explicit `237,318`-subchannel / `117,493`-pin GPU TH in #fnum(hero-a-tel.at(18), dec: 1) s (#fnum(hero-a-tel.at(14), dec: 2) GiB, $abs(Delta k) = #snum(hero-a-par.at(4), sig: 3)$ vs. single-lane resident). Comparing directly against Section 7.2's Tier 1 baseline isolates the intra-assembly hot-spot penalty masked by homogenized assembly TH: #fnum(dt-na-t2b-vs-t1, dec: 1, plus: true) K on mean $T_"Na,out,max"$, #fnum(dt-clad-t2b-vs-t1, dec: 1, plus: true) K on mean $T_"clad,in,max"$ (#fnum(dt-clad-t2b-vs-b, dec: 1, plus: true) K vs. Regime B), #fnum(dt-fuel-mean-t2b-vs-t1, dec: 1, plus: true) K on mean $T_"f,max"$, #fnum(dt-fuel-1s-t2b-vs-t1, dec: 1, plus: true) K on one-sided (`m = 2`) and #fnum(dt-fuel-2s-t2b-vs-t1, dec: 1, plus: true) K on two-sided (`m = 1`) `95/95` upper fuel limits, and #fnum(dpin-pct-t2b-vs-t1, dec: 2, plus: true)% on mean peak pin power.
- *Regime B (#hero-b-tel.at(6) lanes #sym.times #hero-b-tel.at(7) batches, `Tri(1)x20Lx33G`, Tier 1 TH):* Launches `59` concurrent replicas (`429.4M` live #SP3 unknowns in batch 1) and completes all `93/93` replicas in #fnum(hero-b-tel.at(18), dec: 1) s (#fnum(hero-b-tel.at(14), dec: 2) GiB, $abs(Delta k) = #snum(hero-b-par.at(4), sig: 3)$; vs. the `40L` Tier 1 baseline in Section 7.2: $Delta k = #fnum(dk-20l-vs-40l-pcm, dec: 1, plus: true) thin "pcm"$, $Delta T_"f,max" = #fnum(dt-fuel-20l-vs-40l, dec: 1, plus: true) thin "K"$).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.0pt)
    #set table(inset: (x: 2.8pt, y: 2.8pt))
    #table(
      columns: (1.06fr, 0.96fr, 1.04fr, 0.96fr, 1.04fr),
      align: (left, right, right, right, right),
      table.header(
        [*Hero Observable (`N = 93`)*], [*Regime A (`32Lx3B`)*], [*Regime A 2-Sided*], [*Regime B (`59Lx2B`)*], [*Regime B 2-Sided*],
      ),
      [Mesh / TH tier], [`Tri(1)x40Lx33G`], [`237,318` sc / `117,493` pins], [`Tri(1)x20Lx33G`], [`429.4M` DOFs (59L)],
      [Peak VRAM / resident $abs(Delta k)$], [#fnum(hero-a-tel.at(14), dec: 2) GiB (#fnum(hero-a-tel.at(15), dec: 2) GB)], [#snum(hero-a-par.at(4), sig: 3) (#snum(hero-a-par.at(5), sig: 3) pcm)], [#fnum(hero-b-tel.at(14), dec: 2) GiB (#fnum(hero-b-tel.at(15), dec: 2) GB)], [#snum(hero-b-par.at(4), sig: 3) (#snum(hero-b-par.at(5), sig: 3) pcm)],
      [Wall (Neut. + TH + Ovh., s)], [#fnum(hero-a-tel.at(18), dec: 1) (#fnum(hero-a-tel.at(19), dec: 1) + #fnum(hero-a-tel.at(20), dec: 1) + #fnum(hero-a-ovh, dec: 1))], [0/93 fail (#fnum(float(hero-a-tel.at(18)) / 93.0, dec: 2) s/rep)], [#fnum(hero-b-tel.at(18), dec: 1) (#fnum(hero-b-tel.at(19), dec: 1) + #fnum(hero-b-tel.at(20), dec: 1) + #fnum(hero-b-ovh, dec: 1))], [0/93 fail (#fnum(float(hero-b-tel.at(18)) / 93.0, dec: 2) s/rep)],
      ..for (key, lbl, dec-n) in (
        ("k_hot", [Hot criticality #keff], 5),
        ("t_fuel_peak_k", [Peak fuel $T_"f,max"$ (K)], 1),
        ("t_clad_inner_peak_k", [Inner clad $T_"ci,max"$ (K)], 1),
        ("t_na_out_max_k", [Max Na outlet $T_"Na,out"$ (K)], 1),
        ("min_boil_margin_k", [Min boil margin (K)], 1),
        ("peak_pin_w", [Peak pin power (W)], 0),
        ("melt_margin_k", [Solidus margin (K)], 1),
      ) {
        let ra = find-output-row(hero-a-rows, key)
        let rb = find-output-row(hero-b-rows, key)
        (
          lbl,
          [#fnum(ra.at(3), dec: dec-n) $plus.minus$ #fnum(ra.at(4), dec: if dec-n == 5 { 4 } else { dec-n })],
          [\[#fnum(ra.at(9), dec: dec-n), #fnum(ra.at(10), dec: dec-n)\]],
          [#fnum(rb.at(3), dec: dec-n) $plus.minus$ #fnum(rb.at(4), dec: if dec-n == 5 { 4 } else { dec-n })],
          [\[#fnum(rb.at(9), dec: dec-n), #fnum(rb.at(10), dec: dec-n)\]],
        )
      },
    )
  ],
  caption: [High-capacity `v0.2.0` `JEFF-3.3` `93`-replica BEPU comparison (`bepu_regime_a/`, `bepu_regime_b/`): Regime A one-sided upper $T_"f,max" = #fnum(find-output-row(hero-a-rows, "t_fuel_peak_k").at(7), dec: 1) thin "K"$, $sigma(k) = #fnum(hero-a-sk-pcm, dec: 1) thin "pcm"$; Regime B $sigma(k) = #fnum(hero-b-sk-pcm, dec: 1) thin "pcm"$. Non-solver overhead (`Ovh.`: #fnum(hero-a-ovh, dec: 1) s Regime A, #fnum(hero-b-ovh, dec: 1) s Regime B) covers core setup, `JEFF-3.3` covariance sampling, per-batch bundle perturbation, TH instantiation, flux projection, replica-0 parity check, and I/O.],
) <tab:m8c-g4-hero>

*Interpretation of Negative Solidus Margins.* Both steady ensembles produce negative lower bounds for margin to the `3,023 K` MOX solidus: `-25.8 K` (two-sided, max $T_"f" = "3,049.2 K"$) in Tier 1, and `-51.9 K` (one-sided `m = 2`) / `-99.2 K` (two-sided, max $T_"f" = "3,122.5 K"$) in Tier 2b Regime A. These values do *not* claim regulatory melt compliance; rather, they demonstrate two modeling insights: (i) simultaneous low draws of independent `fuel_conductivity` ($plus.minus 10%$ at $2 sigma$) and `gap_conductance` ($plus.minus 30%$ at $2 sigma$) exceed incipient melting under the present un-restructured solid-pellet pin model, and (ii) homogenized Tier 1 TH under-predicts peak fuel temperature by `70.8`--`75.7 K` relative to explicit subchannel Tier 2b TH. Recovering realistic thermal margin requires both local pin-scale transport (Chapter 8, which recovers `-26.4` to `-44.7 K` near control rods) and burnup-dependent central-void restructuring and gap closure before licensing-grade claims.

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(gpu-root + "bepu_regime_a/cdf_k_hot.svg", width: 100%),
    image(gpu-root + "bepu_regime_a/cdf_t_fuel_peak_k.svg", width: 100%),
  ),
  caption: [Regime A (`Tri(1)x40Lx33G` + explicit `237,318`-subchannel Tier 2b TH) `93`-replica empirical CDFs for #keff (left) and peak MOX fuel temperature $T_"f,max"$ (right).],
) <fig:m8c-g4-hero-cdfs>

== Coupled Transient BEPU (`100 s` `CRW` & `ULOF` Verification Fixture)

#hw-strip-gpu("m8c_transient", sw-m8c-tr.at(5), vram-mib: sw-m8c-tr.at(6), note: [`93` `CRW` + `93` `ULOF` on `8x18 RZ` Phénix 2G fixture])

Dynamic UQ propagates `93` coupled realizations of the `9` synthetic parameters in @tab:uq-inputs through `100 s` `CRW` (`+0.50 $`, `2 s` ramp) and unprotected `ULOF` ($tau = 10 thin "s"$ pump coast-down to `6%` natural-circulation floor) on the *reduced 2-group `8` #sym.times `18` `RZ` Phénix EOL (`160 MW / 900 kg/s`) verification fixture* (`0/93` solver failures; distinct from the full-core `33G` `JEFF-3.3` Superphénix transient in #sym.section 6.4). Under `CRW`, zero replicas reach sodium boiling (`0/93`). Under `ULOF`, all `93/93` replicas boil starting at mean #fnum(find-output-row(m8c-ulof-rows, "t_boil_s").at(3), dec: 1) s (order-2 one-sided `95/95` bounds \[#fnum(find-output-row(m8c-ulof-rows, "t_boil_s").at(6), dec: 1), #fnum(find-output-row(m8c-ulof-rows, "t_boil_s").at(7), dec: 1)\] s; full sample \[#fnum(find-output-row(m8c-ulof-rows, "t_boil_s").at(9), dec: 1), #fnum(find-output-row(m8c-ulof-rows, "t_boil_s").at(10), dec: 1)\] s), governed primarily by `flow_halving_time` ($r_s = #fnum(spearman-of(m8c-ulof-rows, "t_boil_s", "flow_halving_time"), dec: 2, plus: true)$, @tab:m8c-transient, @fig:m8c-crw-fans, @fig:m8c-ulof-fans).

*Safety Interpretation of `93/93` `ULOF` Boiling.* Reaching sodium saturation in all `93` realizations reflects an *unprotected (zero-scram)* coast-down to `6%` flow on the reduced `RZ` fixture, where intrinsic reactivity feedbacks alone are insufficient to prevent boiling. Each replica halts at the `BoilingAlarm` single-phase boundary (two-phase sodium void reactivity and post-dryout progression are not modeled). By contrast, the full-core 3D `33G` `JEFF-3.3` Superphénix `ULOF` in #sym.section 6.4 (@tab:transient-3d, $tau = 8 thin "s"$, `8%` natural-circulation floor) remains single-phase subcooled ($Delta T_"sub"$ = #fnum(tr3d-gpu-rows.at(2).at(23), dec: 1) K, $T_"Na,max"$ = #fnum(tr3d-gpu-rows.at(2).at(22), dec: 1) K, power falling to #fnum(tr3d-gpu-rows.at(2).at(17), dec: 3) $P_0$). In a plant safety case, `93/93` unprotected boiling onset represents a severe core-damage precursor that must be precluded by reactor scram (`SCP`/`SAC`) or enhanced passive natural circulation.

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.4pt)
    #set table(inset: (x: 3.2pt, y: 2.8pt))
    #table(
      columns: (0.72fr, 1.22fr, 0.96fr, 1.08fr, 1.06fr),
      align: (left, left, right, right, left),
      table.header([*Scenario*], [*Transient Observable*], [*Mean $plus.minus$ Std*], [*1-Sided 95/95*], [*Top Spearman*]),
      ..for (scen, rows, key, lbl, dec-n) in (
        ([`CRW`], m8c-crw-rows, "peak_power_rel", [Peak power $P\/P_0$], 3),
        ([`CRW`], m8c-crw-rows, "peak_t_fuel_k", [Peak fuel $T_"f,max"$ (K)], 1),
        ([`CRW`], m8c-crw-rows, "peak_t_clad_inner_k", [Inner clad $T_"ci,max"$ (K)], 1),
        ([`CRW`], m8c-crw-rows, "min_boil_margin_k", [Min boil margin (K)], 1),
        ([`ULOF`], m8c-ulof-rows, "peak_t_fuel_k", [Peak fuel $T_"f,max"$ (K)], 1),
        ([`ULOF`], m8c-ulof-rows, "peak_t_clad_inner_k", [Inner clad $T_"ci,max"$ (K)], 1),
        ([`ULOF`], m8c-ulof-rows, "peak_t_na_out_k", [Mixed Na outlet (K)], 1),
        ([`ULOF`], m8c-ulof-rows, "peak_t_na_max_k", [Peak hot-ch. Na (K)], 1),
        ([`ULOF`], m8c-ulof-rows, "t_boil_s", [Boiling onset (s)], 1),
      ) {
        let r = find-output-row(rows, key)
        (
          scen,
          lbl,
          [#fnum(r.at(3), dec: dec-n) $plus.minus$ #fnum(r.at(4), dec: dec-n)],
          [\[#fnum(r.at(6), dec: dec-n), #fnum(r.at(7), dec: dec-n)\]],
          top-spearman(rows, r),
        )
      },
    )
  ],
  caption: [Transient BEPU one-sided `95/95` Wilks bounds across `93`-replica `100 s` `CRW` (`0/93` boiling) and `ULOF` (`93/93` boiling; `m8c_bench/transient_{crw,ulof}/summary.csv`).],
) <tab:m8c-transient>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(rag-root + "m8c_bench/transient_crw/fan_power_rel.svg", width: 100%),
    image(rag-root + "m8c_bench/transient_crw/fan_t_fuel_max_k.svg", width: 100%),
  ),
  caption: [`93`-replica `100 s` `CRW` Wilks `95/95` envelopes for $P(t) \/ P_0$ (left) and $T_"f,max"(t)$ (right, `0/93` boiling).],
) <fig:m8c-crw-fans>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(rag-root + "m8c_bench/transient_ulof/fan_t_clad_inner_max_k.svg", width: 100%),
    image(rag-root + "m8c_bench/transient_ulof/fan_min_boil_margin_k.svg", width: 100%),
  ),
  caption: [`93`-replica `100 s` `ULOF` Wilks `95/95` envelopes for $T_"ci,max"(t)$ (left) and minimum boiling margin $Delta T_"sub,min"(t)$ (right, common `0`--`16 s` pre-boiling window).],
) <fig:m8c-ulof-fans>

== Arithmetic Tensor Geometry (`ATG`) 5-Insight Verification & BEPU Screening

#hw-strip-gpu("atg_bench", "202.80", note: [5 verified `ATG` insights; `204 s` stage wall in `SUMMARY.txt`])

The `atg-bench` suite verifies five Arithmetic Tensor Geometry accelerations against dense `FP64` baselines on `G4-CUDA` (@tab:atg-insights). Most notably, *Insight 1* (`atg_s6_tc`, multi-slice INT8 Tensor Core #sym.arrow.r exact `i64` #sym.arrow.r `FP64`) reaches `2.56`#sym.times (`1,772.0 GFLOP/s`, $"err" = 1.30 times 10^(-13)$) on batched `64x64` `CRAM` matrices; *Insight 3* screens the live `59`-lane `regime_b` ensemble via a pilot exact batch followed by a leave-one-out ridge surrogate and exact tail verification (`64/93` exact solves, `117.08` #sym.arrow.r `80.85 s`, `1.45`#sym.times wall; `61.65` #sym.arrow.r `33.80 GiB`, `1.82`#sym.times VRAM, $abs(Delta T_"f95") = 0.00 thin "K"$; note that `atg-bench` times its own standalone unscreened `regime_b` baseline pass, excluding the replica-0 parity check and full ensemble CSV/SVG export included in @tab:m8c-g4-hero's `122.1 s`); and *Insight 4* achieves up to `61.19`#sym.times monotonic compression across 4D Bondarenko tables (`42` accepted, `0` monotonicity violations).

*Wilks Coverage Qualification for Screened BEPU (Insight 3).* Because Insight 3 selects its `64` exact solves through surrogate screening rather than independent sampling, the subset is non-i.i.d. and provides *no formal Wilks coverage* ($P_"1s" thin (64, 2, 0.95) = 83.61%$ in #sym.section 1.2 is strictly the i.i.d. reference value, not a valid confidence bound for screened solves). Observing $abs(Delta T_"f95") = 0.00 thin "K"$ on a single `93`-replica ensemble is an *empirical prototype screening result*, not a coverage proof. Formal nonparametric `95/95` tolerance coverage holds strictly for the unscreened `N = 93` ensembles (#sym.section 7.2--#sym.section 7.4); deploying `ATG` screening for formal tolerance limits requires a certified surrogate error bound proving discarded interior replicas cannot enter the extreme order statistics.

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.3pt)
    #set table(inset: (x: 3.4pt, y: 2.9pt))
    #table(
      columns: (1.30fr, 1.08fr, 0.86fr, 1.38fr, 0.78fr),
      align: (left, left, left, left, center),
      table.header([*`ATG` Insight*], [*Target Metric*], [*Dense Baseline*], [*`ATG` Result*], [*Verdict*]),
      [Insight 1 (`INT8` TC #sym.arrow.r `i64` #sym.arrow.r `FP64`)], [`cram_64x64` `atg_s6_tc` vs. `FP64`], [`1.00`#sym.times (native `FP64`)], [`2.56`#sym.times, `1,772.0` GFLOP/s, $"err" = 1.30 times 10^(-13)$], [*Production win*],
      [Insight 2 ($S_N$ $P_3$ `ATG-TT`)], [Weighted $epsilon = 10^(-5)$ angular flux], [`5.21 GiB` dense], [`1.24`#sym.times (`4.20 GiB`), $Delta k = 0.000 thin "pcm"$], [Keep candidate],
      [Insight 3 (`ATG`-Screened BEPU)], [`regime_b`, `N = 93` (`64/93` exact)], [`117.1 s`, `61.65 GiB`], [`80.9 s` (`1.45`#sym.times), `33.80 GiB`, $abs(Delta T_"f95") = 0.00 thin "K"$], [Prototype (no formal Wilks)],
      [Insight 4 (Bondarenko 4D `PAV-TT`)], [`22` nuc., `33G` (CSR scatter kept)], [`1.00`#sym.times dense `f_factors`], [`61.19`#sym.times best, `42` accepted, `0` mono. viol.], [*Production win*],
      [Insight 5 (Trajectory `ATG-TT`)], [$epsilon = 10^(-6)$, `b = 23` burnup flux], [`1.00`#sym.times dense `FP64`], [`24.86`#sym.times compressed], [Keep candidate],
    )
  ],
  caption: [`ATG` 5-insight benchmark summary vs. dense `FP64` / full-ensemble baselines on `G4-CUDA` (`atg_bench/atg_vs_wave4_summary.csv`; raw per-insight CSVs archived in the public Drive bundle `results/gpu/atg_bench/`). Insight 3 is an empirical screening prototype with no formal Wilks coverage because its `64` screened solves are non-i.i.d. (`83.61%` is only the i.i.d. `N = 64, m = 2` reference value); formal `95/95` coverage requires all `93` solves or a certified surrogate error bound.],
) <tab:atg-insights>

= Local Explicit Pin-Mesh Neutronics Cutout (Tier 3)

#hw-strip-gpu("pin_cutouts", str(float(m9-meta.at(8)) / 1000.0), vram-mib: m9-meta.at(13), bw-gbps: m9-meta.at(14), note: [`JEFF-3.3` `33G` PCHIP + `A0`--`A4` ablation])

== Embedded Conformal Pin-Cell Discretization & 6-Point Decoupled Ablation

To resolve steep intra-assembly flux depressions around partially inserted $"B"_4"C"$ control rods (`SCP`) and steel start-up diluents (`DIMEP`) without meshing all `919` assemblies at pin scale, *Atome* embeds conformal Voronoi pin-cell and pin-matched hexcan-rim cutouts (`PinCutoutHexZMesh`, `nz = 40`) inside target 7-assembly clusters surrounded by `912` `Tri(1)` background assemblies (variable-partition CSR, atom/nuclide conservation, zero hanging nodes). Both canonical CMP clusters are evaluated strictly on the live `v0.2.0` `22`-nuclide `JEFF-3.3` `1968G` #sym.arrow.r `33G` PCHIP library with `SPH` equivalence (@tab:m9-summary):
- *Cluster A (`ring4_scp_7sa`):* Ring-4 `SCP` `(2, 2)` + six `IC_MOX` assemblies (`300,520` 3D cells, `1,657` explicit pins).
- *Cluster B (`outer_scp_dimep_7sa`):* Outer `SCP` `(-9, 4)` + steel `DIMEP` `(-8, 3)` + five `IC_MOX`/`OC_MOX` neighbors (`292,120` 3D cells, `1,471` explicit pins/rods).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.5pt)
    #set table(inset: (x: 3.5pt, y: 2.8pt))
    #table(
      columns: (1.46fr, 1.02fr, 1.02fr),
      align: (left, right, right),
      table.header(
        [*Tier 3 Metric / Gate (`JEFF-3.3` `33G` PCHIP)*], [*Cluster A (`ring4_scp_7sa`)*], [*Cluster B (`outer_scp_dimep_7sa`)*],
      ),
      [2D / 3D hybrid cells (`nz =` #m9-a.at(5), `33G`)], [#fint(m9-a.at(2)) / #fint(m9-a.at(3))], [#fint(m9-b.at(2)) / #fint(m9-b.at(3))],
      [Explicit pin / rod cells], [#fint(m9-a.at(4))], [#fint(m9-b.at(4))],
      [Isothermal Tier 1 homogenized #keff], [#fnum(m9-a.at(7), dec: 6)], [#fnum(m9-b.at(7), dec: 6)],
      [Explicit geometry shift $Delta k_"spatial"$ (pcm)], [#fnum(m9-a.at(9), dec: 2, plus: true)], [#fnum(m9-b.at(9), dec: 2, plus: true)],
      [Pin-local escape XS shift $Delta k_"het"$ (pcm)], [#fnum(m9-a.at(11), dec: 2, plus: true)], [#fnum(m9-b.at(11), dec: 2, plus: true)],
      [Coupled HFP Tier 3 #keff (#m9-a.at(14) Picard)], [#fnum(m9-a.at(12), dec: 6)], [#fnum(m9-b.at(12), dec: 6)],
      [Discrete adjoint parity $abs(k^dagger - k)$ (pcm)], [#snum(m9-a.at(13), sig: 3)], [#snum(m9-b.at(13), sig: 3)],
      [Pin power diff vs. Tier 1 (`RMS` / Max)], [#fnum(m9-a.at(15), dec: 2)% / #fnum(m9-a.at(16), dec: 2)%], [#fnum(m9-b.at(15), dec: 2)% / #fnum(m9-b.at(16), dec: 2)%],
      [Peak fuel $T_"f,max"$ (T2a #sym.arrow.r T3, K)], [#fnum(m9-a.at(17), dec: 1) #sym.arrow.r #fnum(m9-a.at(18), dec: 1)], [#fnum(m9-b.at(17), dec: 1) #sym.arrow.r #fnum(m9-b.at(18), dec: 1)],
      [Peak inner clad $T_"ci,max"$ (T2a #sym.arrow.r T3, K)], [#fnum(m9-a.at(19), dec: 1) #sym.arrow.r #fnum(m9-a.at(20), dec: 1)], [#fnum(m9-b.at(19), dec: 1) #sym.arrow.r #fnum(m9-b.at(20), dec: 1)],
      [Peak Na outlet $T_"Na,out"$ (T2a #sym.arrow.r T3, K)], [#fnum(m9-a.at(21), dec: 1) #sym.arrow.r #fnum(m9-a.at(22), dec: 1)], [#fnum(m9-b.at(21), dec: 1) #sym.arrow.r #fnum(m9-b.at(22), dec: 1)],
      [Atom cons. / Pin power parity], [#snum(m9-a.at(23), sig: 3) / #snum(m9-a.at(24), sig: 3)], [#snum(m9-b.at(23), sig: 3) / #snum(m9-b.at(24), sig: 3)],
      [TH energy balance rel. error], [#snum(m9-a.at(25), sig: 3)], [#snum(m9-b.at(25), sig: 3)],
      [Wall-clock time (s)], [#fnum(m9-a.at(26), dec: 2)], [#fnum(m9-b.at(26), dec: 2)],
    )
  ],
  caption: [Tier 3 explicit pin-mesh cutout summary on the live `v0.2.0` `JEFF-3.3` `33G` PCHIP library (`pin_cutouts/m9_summary.csv`; peak VRAM #fnum(m9-meta.at(13), dec: 1) MiB, sustained kernel BW #fnum(m9-meta.at(14), dec: 1) GB/s).],
) <tab:m9-summary>

The 6-stage decoupled ablation (`A0` #sym.arrow.r `A4`, @tab:m9-ablation) separates two competing physical mechanisms cleanly: explicit Voronoi geometry relief (`A0` #sym.arrow.r `A2`) lowers limiting peak fuel temperature by `78.9 K` (Cluster A) and `165.6 K` (Cluster B), while atom-conserving Bell--Wigner--Dancoff @bell1970 @hebert2020 heterogeneous escape cross sections (`A2` #sym.arrow.r `A3`) restore `+72.0 K` and `+125.0 K` of rim peaking. Direct neutronics--`SubchannelThModel` Picard coupling (`A3` #sym.arrow.r `A4`, `6` iterations) then yields net fuel-temperature reductions of `-26.4 K` (Cluster A) and `-44.7 K` (Cluster B).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.2pt)
    #set table(inset: (x: 3.0pt, y: 2.6pt))
    #table(
      columns: (0.76fr, 0.42fr, 1.56fr, 0.86fr, 0.84fr, 0.78fr, 0.80fr, 0.74fr, 0.74fr),
      align: (left, center, left, right, right, right, right, right, right),
      table.header(
        [*Cluster*], [*Stage*], [*Ablation Configuration*], [*#keff*], [*$Delta k_"vs. A0"$*], [*$T_"f,max"$*], [*$Delta T_"f"$*], [*$T_"ci,max"$*], [*$T_"Na,out"$*],
      ),
      ..for i in range(1, m9-ab-rows.len()) {
        let r = m9-ab-rows.at(i)
        let cid = if r.at(0) == "ring4_scp_7sa" { [A (`Ring4`)] } else { [B (`DIMEP`)] }
        (
          cid,
          [#raw(r.at(1))],
          [#r.at(2)],
          fnum(r.at(3), dec: 6),
          fnum(r.at(4), dec: 2, plus: true),
          fnum(r.at(5), dec: 1),
          fnum(r.at(6), dec: 1, plus: true),
          fnum(r.at(7), dec: 1),
          fnum(r.at(8), dec: 1),
        )
      },
    )
  ],
  caption: [Full 6-point decoupled ablation (`A0`--`A4`) separating hot TH, explicit Voronoi geometry, Bell--Wigner--Dancoff Het-XS, and direct Picard TH coupling (`pin_cutouts/m9_ablation_summary.csv`; $Delta k$ in pcm, temperatures in K).],
) <tab:m9-ablation>

== Pin-Scale Flux Depressions & Direct TH Coupling

Across the coupled `v0.2.0` `JEFF-3.3` `33G` PCHIP run (@fig:m9-cluster-a, @fig:m9-cluster-b), pin-by-pin linear power differs from single-assembly form-factor reconstruction by #fnum(m9-a.at(15), dec: 2)% `RMS` (#fnum(m9-a.at(16), dec: 2)% max) on Cluster A and #fnum(m9-b.at(15), dec: 2)% `RMS` (#fnum(m9-b.at(16), dec: 2)% max) on Cluster B. In Cluster A, core-facing `SA #496 (1,2)` rises by #fnum(m9-a-496-dt, dec: 1, plus: true) K (#fnum(m9-sa-a-rows.at(1).at(6), dec: 1) #sym.arrow.r #fnum(m9-sa-a-rows.at(1).at(7), dec: 1) K), while in Cluster B (@tab:m9-sa-comp) total MOX cluster power shifts #fnum(m9-b-dpwr-pct, dec: 2, plus: true)% (#fnum(m9-b-t1-mw, dec: 2) #sym.arrow.r #fnum(m9-b-t3-mw, dec: 2) MW) and limiting `OC_MOX (-9,3)` cools by #fnum(calc.abs(m9-b-183-dt), dec: 1) K (#fnum(m9-sa-b-rows.at(3).at(6), dec: 1) #sym.arrow.r #fnum(m9-sa-b-rows.at(3).at(7), dec: 1) K, `197 K` below the `3,023 K` solidus).

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(m9-dir + "m9_ring4_scp_7sa_flux_map.svg", width: 100%),
    image(m9-dir + "m9_ring4_scp_7sa_pin_power_map.svg", width: 100%),
    image(m9-dir + "m9_ring4_scp_7sa_pin_residual_map.svg", width: 100%),
    image(m9-dir + "m9_ring4_scp_7sa_radial_transect.svg", width: 100%),
  ),
  caption: [Cluster A (`ring4_scp_7sa`, `1,657` pins, `JEFF-3.3` `33G` PCHIP): flux (top-left), pin linear power $q'$ (top-right), Tier 3 minus Tier 1 residual (bottom-left), and radial transect from the `SCP` axis (bottom-right).],
) <fig:m9-cluster-a>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    image(m9-dir + "m9_outer_scp_dimep_7sa_flux_map.svg", width: 100%),
    image(m9-dir + "m9_outer_scp_dimep_7sa_pin_power_map.svg", width: 100%),
    image(m9-dir + "m9_outer_scp_dimep_7sa_pin_residual_map.svg", width: 100%),
    image(m9-dir + "m9_outer_scp_dimep_7sa_radial_transect.svg", width: 100%),
  ),
  caption: [Cluster B (`outer_scp_dimep_7sa`, `1,471` pins/rods, `JEFF-3.3` `33G` PCHIP): flux (top-left), pin linear power $q'$ (top-right), residual (bottom-left), and radial transect from the `SCP`/`DIMEP` interface (bottom-right).],
) <fig:m9-cluster-b>

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.5pt)
    #set table(inset: (x: 3.6pt, y: 2.7pt))
    #table(
      columns: (0.36fr, 0.50fr, 1.04fr, 0.56fr, 0.56fr, 1.12fr, 1.04fr, 0.64fr),
      align: (right, right, left, right, right, right, right, right),
      table.header(
        [*SA*], [*(q, r)*], [*Zone*], [*T1 (MW)*], [*T3 (MW)*], [*T2a #sym.arrow.r T3 $T_"f,max"$ (K)*], [*T2a #sym.arrow.r T3 $T_"ci,max"$ (K)*], [*TH Bal.*],
      ),
      ..for i in range(1, m9-sa-b-rows.len()) {
        let r = m9-sa-b-rows.at(i)
        let is-nonfuel = r.at(6) == "N/A"
        (
          [#r.at(0)],
          [#raw("(" + r.at(1) + "," + r.at(2) + ")")],
          [#raw(r.at(3))],
          if is-nonfuel { [---] } else { fnum(r.at(4), dec: 2) },
          if is-nonfuel { [---] } else { fnum(r.at(5), dec: 2) },
          if is-nonfuel { [---] } else { [#fnum(r.at(6), dec: 1) #sym.arrow.r #fnum(r.at(7), dec: 1)] },
          if is-nonfuel { [---] } else { [#fnum(r.at(8), dec: 1) #sym.arrow.r #fnum(r.at(9), dec: 1)] },
          if is-nonfuel { [---] } else { snum(r.at(12), sig: 2) },
        )
      },
    )
  ],
  caption: [Assembly-by-assembly Tier 1/2a vs. coupled Tier 3 response across Cluster B (`m9_outer_scp_dimep_7sa_sa_comparison.csv`). Non-fueled absorber/diluent assemblies are marked `---`.],
) <tab:m9-sa-comp>

= Cross-Architecture Verification, Commissioning & Synthesis

== GPU vs. FP64 CPU-Oracle Numerical Equivalence

#hw-strip-gpu("oracle_parity", str(float(oracle-meta.at(8)) / 1000.0), vram-mib: oracle-meta.at(13), note: [`10/10 PASS`, `--fmad=false` deterministic reductions])

Hand-written deterministic two-pass GPU reductions (zero external `cuSPARSE`/`cuBLAS` calls) are continuously verified against SHA-256-locked FP64 CPU-oracle fixtures across four suites: #SP3 `SpMV` + `f32` preconditioning, full `919`-SA `Conf1` + discrete adjoint + `117,493`-pin reconstruction, batched `CRAM-16`, and whole-core wire-wrapped subchannel TH. All `10/10` equivalence gates pass comfortably on `G4-CUDA` (@tab:gpu-oracle).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 8.0pt)
    #set table(inset: (x: 4.5pt, y: 2.9pt))
    #table(
      columns: (0.95fr, 1.45fr, 1.05fr, 0.90fr),
      align: (left, left, right, left),
      table.header([*Suite*], [*Observable*], [*Measured Value*], [*Acceptance Gate*]),
      ..for i in range(1, oracle-rows.len()) {
        let r = oracle-rows.at(i)
        (
          [#raw(r.at(0))],
          [#raw(r.at(1))],
          [#snum(r.at(2), sig: 3) (#r.at(4))],
          [#raw(r.at(3))],
        )
      },
    )
  ],
  caption: [Four-suite SHA-256 FP64 CPU-oracle equivalence gates on `G4-CUDA` (`oracle_parity/m8b_oracle_parity.csv`).],
) <tab:gpu-oracle>

== Multi-Preset Superphénix Commissioning (`C1D`, `CMP`, `Nominal`) & `B4C` `SPH`

#hw-strip-gpu("spx_ce_bench", str(spx-ce-gpu-wall), note: [#fnum(spx-ce-cpu-wall / spx-ce-gpu-wall, dec: 1)#sym.times faster than `CPU-STD` (#fnum(spx-ce-cpu-wall, dec: 1) s)])

The multi-preset commissioning suite evaluates all three canonical Superphénix loading configurations (`C1D`, `CMP`, `Nominal`) on the live `v0.2.0` `JEFF-3.3` `33G` PCHIP library on both `G4-CUDA` and `CPU-STD`, confirming exact 8-digit parity between GPU and CPU on every eigenvalue, rod worth, and critical height (@tab:spx-presets). Cross-preset replacement reactivity swings match `C1D` #sym.arrow.r `CMP` (`33` dummies): +#fnum(spx-ce-cross.at(1).at(1), dec: 2) pcm and `CMP` #sym.arrow.r `Nominal` (`18` `DIMEP`): +#fnum(spx-ce-cross.at(2).at(1), dec: 2) pcm. Because external continuous-energy Monte Carlo execution (`OpenMC`) is outside the standalone frozen `v0.2.0` reproduction bundle, the `OpenMC` columns in `spx_ce_summary.csv` intentionally report `N/A`. As a standalone self-shielding closure check, `spx-het-sph` (`results/v0.2.0/cpu/spx_het_sph/`) closes the reference heterogeneous `B4C` control-rod bank worth (#fnum(het-sph.at(2), dec: 3) pcm, `k_ARO =` #fnum(het-sph.at(0), dec: 6), `k_ARI =` #fnum(het-sph.at(1), dec: 6)) to #fnum(het-sph.at(4), dec: 4) pcm residual error in #het-sph.at(6) iterations (`< 1 ms`).

#figure(
  kind: table,
  block(breakable: false)[
    #set text(size: 7.4pt)
    #set table(inset: (x: 3.1pt, y: 2.8pt))
    #table(
      columns: (0.72fr, 0.72fr, 0.80fr, 0.80fr, 0.82fr, 0.80fr, 0.78fr, 0.84fr, 0.76fr),
      align: (left, right, right, right, right, right, right, right, right),
      table.header(
        [*Preset*], [*MOX/DIM*], [*$k_"ARO"$*], [*$k_"ARI"$*], [*`21-SCP` (pcm)*], [*`SAC3` (pcm)*], [*Shadow (pcm)*], [*$H_"crit"$ (cm)*], [*GPU (s)*],
      ),
      ..for (idx, lbl) in ((2, "C1D"), (1, "CMP"), (3, "Nominal")) {
        let r = spx-ce-gpu.at(idx)
        (
          [*#lbl*],
          [#r.at(1)/#r.at(2)],
          fnum(r.at(5), dec: 6),
          fnum(r.at(6), dec: 6),
          fnum(r.at(7), dec: 1),
          fnum(r.at(10), dec: 1),
          fnum(r.at(11), dec: 1),
          [#if r.at(12) == "CRITICAL" { fnum(r.at(14), dec: 2) } else { [Subcrit.] }],
          fnum(r.at(25), dec: 2),
        )
      },
    )
  ],
  caption: [Multi-preset `919`-SA Superphénix commissioning benchmark on `JEFF-3.3` `33G` PCHIP (`spx_ce_bench/spx_ce_summary.csv`). `G4-CUDA` matches `CPU-STD` to all printed digits across #fnum(spx-ce-gpu-wall, dec: 2) s vs. #fnum(spx-ce-cpu-wall, dec: 1) s (#fnum(spx-ce-cpu-wall / spx-ce-gpu-wall, dec: 1)#sym.times speedup).],
) <tab:spx-presets>

== Quantitative Monograph Synthesis

#block[
  #set text(size: 8.9pt)
  #set par(leading: 0.56em, spacing: 0.52em)
  Every result below is verified directly against the SHA-256-indexed public `v0.2.0` Drive bundle (`results/v0.2.0/{gpu,cpu}/`):
  - *Transport, Adjoint & Acceleration (Chapter 2):* 3D Hex-Z adjoint duality holds to #snum(kr.at(2), sig: 3) pcm on `1,646,400` cells; `1G-CMFD` cuts `SPX-919-33G` fine sweeps #fnum(m7b-cmfd-rows.at(8).at(9), dec: 2)#sym.times (#fnum(m7b-cmfd-rows.at(8).at(11), dec: 2)#sym.times wall speedup) to #snum(m7b-cmfd-rows.at(8).at(5), sig: 3) eigenvalue parity.
  - *Superphénix Start-Up & Nodal Physics (Chapter 3):* On `Tri(1)x40Lx33G` `JEFF-3.3` PCHIP, `C3` parity holds to #snum(spx-summary.at(22), sig: 3) pcm, `117,493`-pin reconstruction conserves energy to #snum(spx-summary.at(20), sig: 3), `Tri(1)` `NEM` lowers 2G assembly power `RMS` to #fnum(m7b-summary.at(41), dec: 2)%, and `AxialRodWeights` removes up to #fnum(m7b-cusp-max-art, dec: 1) pcm of rod-cusping bias.
  - *Depletion & Breeding (Chapter 4):* Full-core 3D `300-EFPD` `JEFF-3.3` depletion (`583` zones #sym.times `200` nuclides) finishes in #fnum(dep3d-gpu.at(21), dec: 2) s on `G4-CUDA` (`9.6`#sym.times vs. CPU, `BR =` #fnum(dep3d-gpu.at(14), dec: 4), atom balance #snum(dep3d-gpu.at(20), sig: 3), `21.55`#sym.times `ATG` trajectory compression).
  - *Multi-Scale Liquid-Sodium TH (Chapter 5):* `48x1000 RZ` conserves energy to #snum(th-summary.at(5), sig: 3)\; `37`-SA `546`-subchannel zoom (`20,202` sc) finishes in #fnum(m8a-summary.at(21), dec: 2) s; whole-core GPU Tier 2b resolves `117,493` pins / `237,318` subchannels alongside `220,560x33G` `1G-odCMFD` (#fnum(m8b-kv.at("spx33g_wall_s"), dec: 3) s, #fnum(m8b-kv.at("spx33g_kernel_bw_gbps"), dec: 1) GB/s) inside #fnum(m8b-kv.at("peak_vram_mib"), dec: 1) MiB VRAM.
  - *Feedbacks & Transients (Chapter 6):* `+1.15` #beff `PCQM` matches `4,800`-step `BDF-2` within #fnum(trans-summary.at(5), dec: 4)% peak power; full-core 3D `33G` `100 s` transients run *faster than real time* on `G4-CUDA` (`CRW` `2.71`#sym.times RT, `ULOF` `3.08`#sym.times RT, `0` rejections).
  - *UQ Ensembles & `ATG` (Chapter 7):* Warp-batched `21-SCP` S-curve on built-in `ECCO-33` achieves `1.53`#sym.times speedup (`10.60 s`, +#fnum(m8c-scurve-row.at(11), dec: 2) pcm positive inserted worth, `22.64 GiB` total 21-lane batch VRAM / `~1.08 GiB/lane`); full `93`-replica `JEFF-3.3` ensembles yield $sigma(k) = #fnum(m8c-steady-k-std-pcm, dec: 1) thin "pcm"$ ($sigma(rho) = #fnum(m8c-steady-rho-std-pcm, dec: 1) thin "pcm"$) across Tier 1 (`440.1 s`, 2-sided solidus margin `-25.8 K`), Tier 2b Regime A (`309.6 s` = `219.7 + 62.2 + 27.7 s`, `73.48 GiB`, #fnum(dt-fuel-mean-t2b-vs-t1, dec: 1, plus: true) K mean fuel shift, `-51.9 K` / `-99.2 K` margins), and 59-lane Regime B (`122.1 s` = `106.6 + 1.2 + 14.3 s`, `61.65 GiB`). Transient UQ on the reduced `8x18 RZ` Phénix fixture shows `0/93` `CRW` boiling and `93/93` unprotected `ULOF` boiling onset (`21.9` $plus.minus$ `2.2 s`). `ATG` Insight 3 is an empirical screening prototype (`64/93` screened solves, no formal Wilks coverage; `83.61%` is only the i.i.d. `N = 64` reference value; `1.45`#sym.times wall, `1.82`#sym.times VRAM); formal `95/95` coverage requires all `93` solves or a certified surrogate error bound.
  - *Tier 3 Pin Cutouts (Chapter 8):* `JEFF-3.3` `33G` PCHIP 7-SA cutouts (`364.7 s`, `12.96 GiB`, `1,690.5 GB/s`) quantify Voronoi relief (`-78.9 / -165.6 K`) vs. Bell--Wigner--Dancoff Het-XS peaking (`+72.0 / +125.0 K`) and net coupled cooling (`-26.4 / -44.7 K`) at $lt.eq 5.87 times 10^(-15)$ TH balance.
  - *Parity & Commissioning (Chapter 9):* `10/10` FP64 CPU-oracle gates clear cleanly ($Delta k_"eff" = 4.22 times 10^(-15)$), `C1D`/`CMP`/`Nominal` match GPU-to-CPU to all printed digits in #fnum(spx-ce-gpu-wall, dec: 2) s (#fnum(spx-ce-cpu-wall / spx-ce-gpu-wall, dec: 1)#sym.times speedup), and `spx-het-sph` closes `B4C` bank worth to `0.0000 pcm`.

  *Limitations & Path to Independent Validation.* Remaining work outside this standalone `v0.2.0` verification monograph comprises: (i) independent `OpenMC` CE and experimental `C - E` plant validation packaged in a self-contained bundle; (ii) `1968G` #sym.arrow.r `33G` energy-group collapse and `deplete_3d` step-size convergence studies; (iii) fuel central-void restructuring, burnup-dependent gap closure, and two-phase sodium boiling models for licensing-grade safety assessment; and (iv) certified surrogate error bounds before deploying `ATG` screening for formal `95/95` tolerance limits.
]

#pagebreak(weak: true)
#heading(level: 1, numbering: none, outlined: true)[References]
#block[
  #set text(size: 9pt)
  #set par(justify: false)
  #bibliography("../../../../../templates/references.yml", title: none, style: "plos")
]
