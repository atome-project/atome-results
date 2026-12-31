#import "../templates/common/template.typ": *
#import "../templates/common/notation.typ": *

#show: spec-doc.with(
  title: [Cross-Hardware Benchmark & #linebreak() Performance Report],
  subtitle: [Apple M2 CPU Pass 3 PMU · NVIDIA L4 (`sm_89`) Pass 2 · A100 (`sm_80`) · G4 Blackwell (`sm_120`) · Cosmology/Astro & Continuous-Energy MC],
  doc-id: "ATOME-BENCH-01",
  short-title: "Cross-Hardware Benchmark Report",
  version: "v2.0",
  metadata-line: [ATOME-BENCH-01 (v2.0) · Atome v0.2.0 · 5-Layer CPU/GPU Performance, Oracle Parity & 5-Tier Pareto (`make docs-bench`)],
  authors: ("Ugo Gosso",),
  abstract: [
    This benchmark report compiles hardware efficiency, memory throughput, CPU-oracle parity, hardware PMU/NCU counters, and 5-tier precision scaling across the `v0.2.0` *Atome* six-repository ecosystem on Apple M2 CPU and Google Colab NVIDIA CUDA slots (*L4 Ada* `sm_89`, *A100 Ampere* `sm_80`, *G4 Blackwell* `sm_120`, and *H100 Hopper* `sm_90` _Pending_). Sections 1--6 present the cross-GPU nuclear provenance, 4-suite CPU-oracle parity, `M8b` scorecard, `M0`--`M8c` suite timings, 5-tier G4 Blackwell Pareto curve, high-capacity `93`-replica `JEFF-3.3` BEPU scaling (`72.96 GiB` / `299.8 s` Regime A, `61.96 GiB` / `117.2 s` Regime B), NVRTC `--fmad=false` deltas, and the updated `v0.2.0` Cross-Architecture Qualification Table (@tab:v020-cross-gpu) now populated with live *L4 Ada (`sm_89`)* Pass 2 data. New in `v2.0`: *Section 7* archives the locked Apple M2 *CPU Pass 3 PMU baseline* (`15/15` thresholds PASS, `benchmarks/results_cpu/apple_m2/`); *Section 8* archives the *NVIDIA L4 (`sm_89`) Pass 2 GPU microbenchmark* (`234/234` `0/0 B`-spill cubins, `48/48` NCU kernels with `0` live spills, `ATG` `6.22x` `dense_128x128`, `tde_stream` `45.73x`, and M2-vs-L4 roofline analysis); and *Section 9* summarizes *Cosmology, Astrophysics & Continuous-Energy MC* verification across L4 silicon certs, A100 True IMAX 18K (`58B` rays), and the completed `3.02B`-history VPS `OpenMC 0.15.3` campaign.
  ],
  nomenclature: none,
  compact-layout: true,
  list-of-figures: true,
)

#let m7a-spx-meta = csv("../studies/nuclear/sfr/superphenix/results/core_scorecard/spx_startup/run_meta.csv").at(1)
#let m7b-meta = csv("../studies/nuclear/sfr/superphenix/results/nodal_cmfd/run_meta.csv").at(1)
#let m8a-meta = csv("results_gpu/subchannel_zoom/run_meta.csv").at(1)
#let l4-meta-rows = csv("results_gpu/l4/run_meta.csv")
#let a100-meta-rows = csv("results_gpu/a100/run_meta.csv")
#let g4-meta-rows = csv("results_gpu/g4/run_meta.csv")
#let h100-meta-rows = csv("results_gpu/h100/run_meta.csv")
#let l4-meta = l4-meta-rows.at(1)
#let a100-meta = a100-meta-rows.at(1)
#let g4-meta = g4-meta-rows.at(1)
#let h100-meta = h100-meta-rows.at(1)

#let l4-parity-rows = csv("results_gpu/l4/gpu_oracle_parity.csv")
#let a100-parity-rows = csv("results_gpu/a100/gpu_oracle_parity.csv")
#let g4-parity-rows = csv("results_gpu/g4/gpu_oracle_parity.csv")
#let h100-parity-rows = csv("results_gpu/h100/gpu_oracle_parity.csv")

#let kv-map(rows) = {
  let d = (:)
  for i in range(1, rows.len()) {
    let r = rows.at(i)
    d.insert(r.at(0), r.at(1))
  }
  d
}

#let l4-kv = kv-map(csv("results_gpu/l4/gpu_core_summary.csv"))
#let a100-kv = kv-map(csv("results_gpu/a100/gpu_core_summary.csv"))
#let g4-kv = kv-map(csv("results_gpu/g4/gpu_core_summary.csv"))
#let h100-kv = kv-map(csv("results_gpu/h100/gpu_core_summary.csv"))

#let l4-prec = kv-map(csv("results_gpu/l4/precision_config.csv"))
#let a100-prec = kv-map(csv("results_gpu/a100/precision_config.csv"))
#let g4-prec = kv-map(csv("results_gpu/g4/precision_config.csv"))
#let h100-prec = kv-map(csv("results_gpu/h100/precision_config.csv"))

#let l4-suite = csv("results_gpu/l4/gpu_suite_timings.csv")
#let a100-suite = csv("results_gpu/a100/gpu_suite_timings.csv")
#let g4-suite = csv("results_gpu/g4/gpu_suite_timings.csv")
#let h100-suite = csv("results_gpu/h100/gpu_suite_timings.csv")
#let hero-a-tel = csv("results_gpu/g4/g4_hero/regime_a/g4_hero_telemetry.csv").at(1)
#let hero-b-tel = csv("results_gpu/g4/g4_hero/regime_b/g4_hero_telemetry.csv").at(1)
#let hero-a-par = csv("results_gpu/g4/g4_hero/regime_a/parity_check.csv").at(1)
#let hero-b-par = csv("results_gpu/g4/g4_hero/regime_b/parity_check.csv").at(1)
#let a100-hero-a-tel = csv("results_gpu/a100/a100_hero/regime_a/g4_hero_telemetry.csv").at(1)
#let a100-hero-b-tel = csv("results_gpu/a100/a100_hero/regime_b/g4_hero_telemetry.csv").at(1)
#let a100-hero-a-par = csv("results_gpu/a100/a100_hero/regime_a/parity_check.csv").at(1)
#let a100-hero-b-par = csv("results_gpu/a100/a100_hero/regime_b/parity_check.csv").at(1)
#let jeff33-summary = csv("results_gpu/g4/bepu_jeff33/bepu_summary.csv").at(1)
#let precond-rows = csv("results_gpu/g4/precond_ablation/precond_ablation.csv")
#let v020-g4-fmad-true = csv("results_gpu/g4/v020_fmad_delta/fmad_true_micro.csv")
#let v020-g4-fmad-false = csv("results_gpu/g4/v020_fmad_delta/fmad_false_micro.csv")
#let v020-a100-fmad-true = csv("results_gpu/a100/v020_fmad_delta/fmad_true_micro.csv")
#let v020-a100-fmad-false = csv("results_gpu/a100/v020_fmad_delta/fmad_false_micro.csv")
#let v020-g4-hero-tel = csv("results_gpu/g4/v020_native_bepu/bepu_hero_telemetry.csv").at(1)
#let v020-g4-hero-par = csv("results_gpu/g4/v020_native_bepu/bepu_hero_parity.csv").at(1)
#let v020-g4-bepu-steady = csv("results_gpu/g4/v020_native_bepu/bepu_steady_m8c_summary.csv").at(1)

#let has-full-suite(suite-rows) = {
  let ok = false
  for i in range(1, suite-rows.len()) {
    if suite-rows.at(i).at(2) == "OK" {
      ok = true
    }
  }
  ok
}

#let find-suite-row(suite-rows, stage-name) = {
  let found = none
  for i in range(1, suite-rows.len()) {
    let r = suite-rows.at(i)
    if r.at(0) == stage-name and r.at(2) == "OK" {
      found = r
    }
  }
  found
}

#let is-meta-pending(m) = m.at(0).starts-with("PENDING_")
#let is-kv-pending(kv) = kv.at("gpu_name", default: "PENDING_").starts-with("PENDING_")

#let sci-or-pending(val, pending, sig: 4) = {
  if pending or val == "N/A" or val == "PENDING" {
    [_Pending_]
  } else {
    sci(val, sig: sig)
  }
}

#let num-or-pending(val, pending) = {
  if pending or val == "N/A" or val == "PENDING" {
    [_Pending_]
  } else {
    [#val]
  }
}

#let hw-strip(rows) = {
  let hdr = rows.at(0)
  let m = rows.at(1)
  let has-split = hdr.len() >= 15 and hdr.at(14) == "kernel_mem_bw_gbps"
  block(
    width: 100%,
    inset: (x: 9pt, y: 6pt),
    radius: 3pt,
    fill: luma(248),
    stroke: (left: 2.5pt + luma(90), rest: 0.5pt + luma(210)),
    text(size: 8.4pt)[
      #if is-meta-pending(m) [
        *Execution Hardware (`run_meta.csv`):* #raw(m.at(0)) — #m.at(1) · *Target GPU:* #m.at(5) (#m.at(9)) · *Status:* _Awaiting Colab execution (`./scripts/colab.sh`)_
      ] else [
        *Execution Hardware (`run_meta.csv`):* #m.at(1) · *CPU:* #m.at(2) (#m.at(3) threads, #sci(m.at(4), sig: 3) GiB) · *GPU:* #m.at(5) · *Backend:* #m.at(6) (#m.at(7)) · *Solver Wall Time:* #sci(m.at(8), sig: 3) ms
        #if m.len() >= 18 and m.at(9) != "N/A" [
          #linebreak()
          *GPU Telemetry (`M8b`):* Arch #m.at(9) · Driver #m.at(10) / CUDA #m.at(11) · ECC #m.at(12) · Peak VRAM #if m.at(13) == "N/A" [N/A] else [#sci(m.at(13), sig: 3) MiB] · #if has-split [Kernel BW #if m.at(14) == "N/A" [N/A] else [#sci(m.at(14), sig: 3) GB/s]#if m.len() >= 20 and m.at(19) != "N/A" [ · PCIe #sci(m.at(18), sig: 3) MiB (#sci(m.at(19), sig: 3) GB/s)]] else [PCIe BW #if m.at(14) == "N/A" [N/A] else [#sci(m.at(14), sig: 3) GB/s] (pre-split)] · Energy #if m.at(15) == "N/A" [N/A] else [#sci(m.at(15), sig: 3) J] · Oracle $Delta k$ #if m.at(16) == "N/A" [N/A] else [#sci(m.at(16), sig: 3) pcm]
        ]
      ]
    ],
  )
}

= Hardware Provenance & Architecture Matrix

The CUDA backend compiles five self-contained CUDA C++20 kernel sources (`sp3_bsr_kernels.cu`, `cmfd_resident.cu`, `cram16_batched.cu`, `subchannel_th.cu`, `atg_int8_kernels.cu`) at run time with NVRTC for `compute_{major}{minor}` (`sm_89` on Colab L4 Ada, `sm_80` on Colab A100 Ampere, `sm_120` on Colab G4 Blackwell, `sm_90` on Colab H100 Hopper) behind `--no-default-features --features cuda`, isolated from the pure-Rust CPU build. The slots are not one code version: the A100 slot (`benchmarks/results_gpu/a100/`) reflects the `2026-12-22` `extreme`-tier Waves 2--4 + Production ATG + Option A-v2 run (`commit cf5bb95` on `NVIDIA A100-SXM4-80GB`, `48/48` GPU unit + `19/19` emulation tests passing, all `14` `M0`--`M8c` stages `OK`, plus refreshed `93`-replica `m8c_jeff33` and `80 GB` `a100_hero` Regimes A & B; `m9_bench` remains from the earlier A100 session), the L4 slot (`benchmarks/results_gpu/l4/`) reflects the `2026-12-22` `extreme`-tier Waves 2--4 + Production ATG + Option A-v2 run (`commit d12a3e8`, `48/48` GPU unit + `19/19` emulation tests passing, `failed_steps: none`), and the G4 slot (`benchmarks/results_gpu/g4/`) reflects the `2026-12-22` Waves 2--4 + Production ATG run (`commit f73ae60`, `60/60` GPU tests passing; `benchmarks/results_gpu/g4_tiers/` from `2026-12-13`, `M9` Tier 3 updated `2026-12-17` on the coupled 10-region `1968G -> 33G` library). The `h100` slot holds placeholders until its first run, and the `t4` validation slot (`sm_75`, 16 GB; REVIEW §19.8, §21.9) is not tabulated. Separate `v0.2.0` live campaigns (`2026-12-27`, `campaign_g4_20261227_0042` & `campaign_a100_20261226_2348`) are archived without overwriting baseline CSVs under `benchmarks/results_gpu/{g4,a100}/v020_fmad_delta/` and `benchmarks/results_gpu/g4/v020_native_bepu/`, covering `70/70` GPU tests, `16/16` Gate 3 `compute-sanitizer`, NVRTC `--fmad=false` timing deltas, native OxCaml `JEFF-3.3 v8b` `93`-replica BEPU, and `atome-mc` `sm_120` cubin verification. Continuous observables are formatted in normalized scientific notation with coherent significant figures while discrete counts and pass/fail flags remain exact integers or text.

#figure(
  block[
    #set text(size: 7.9pt)
    #set table(inset: (x: 4.0pt, y: 4.0pt))
    #table(
      columns: (0.95fr, 0.98fr, 0.95fr, 0.70fr, 1.05fr, 1.12fr, 0.78fr),
      align: (left, left, left, right, left, left, right),
      table.header(
        [*Run Slot*], [*Platform*], [*CPU (Threads)*], [*RAM (GiB)*], [*GPU (Arch)*], [*Backend*], [*Wall (ms)*],
      ),
      ..for (label, m) in (
        ("M7a CPU SPX", m7a-spx-meta),
        ("M7b CPU NEM", m7b-meta),
        ("M8a CPU Tier 2a", m8a-meta),
        ("M8b Colab L4", l4-meta),
        ("M8b Colab A100", a100-meta),
        ("M8b Colab G4", g4-meta),
        ("M8b Colab H100", h100-meta),
      ) {
        let pend = is-meta-pending(m)
        let arch-txt = if m.len() > 9 and m.at(9) != "N/A" { " (" + m.at(9) + ")" } else { "" }
        (
          [#label],
          [#m.at(1)],
          if pend { [_Pending_] } else { [#m.at(2) (#m.at(3))] },
          sci-or-pending(m.at(4), pend, sig: 3),
          [#m.at(5)#arch-txt],
          [#m.at(6) (#m.at(7))],
          sci-or-pending(m.at(8), pend, sig: 3),
        )
      },
    )
  ],
  caption: [Cross-architecture hardware provenance comparing M2 CPU baselines (`studies/nuclear/sfr/superphenix/results/` and `benchmarks/results_gpu/subchannel_zoom/run_meta.csv`) against Colab L4 (`sm_89`), A100 (`sm_80`), G4 Blackwell (`sm_120`), and H100 Hopper (`sm_90`) `M8b` runs.],
) <tab:bench-hw-provenance>

#v(4pt)
#hw-strip(l4-meta-rows)
#v(4pt)
#hw-strip(a100-meta-rows)
#v(4pt)
#hw-strip(g4-meta-rows)
#v(4pt)
#hw-strip(h100-meta-rows)

= 4-Suite CPU-Oracle Parity Matrix Across GPUs

Before any benchmark or `JEFF-3.3` @plompen2020 claim is accepted on GPU, `make cuda-verify-oracle` and `make report-assets-gpu` verify all four mathematical parity suites against SHA-256-sealed FP64 CPU fixtures (`$(ORACLE_DIR)`, `export/cpu_oracle/` by default; `scripts/colab.sh` keeps them in its build cache): Suite 1 (`1G`/`33G` `Tri(1)` `2x2` BSR `SpMV` + narrowed `f32` diagonal preconditioner), Suite 2 (`919`-SA Superphénix `Conf1` @ponomarev2022_p1 forward #keff & discrete adjoint #keffAdj plus `117,493`-pin reconstruction), Suite 3 (`64`-zone `CRAM-16` `IPF` depletion @pusa2011 @isotalo2016), and Suite 4 (`M8a` `546`-subchannel / `271`-pin MOX bundle @cheng1986).

#figure(
  block[
    #set text(size: 7.3pt)
    #set table(inset: (x: 3.2pt, y: 3.4pt))
    #table(
      columns: (0.78fr, 1.15fr, 0.78fr, 0.78fr, 0.78fr, 0.78fr, 0.75fr),
      align: (left, left, right, right, right, right, left),
      table.header(
        [*Suite*], [*Observable*], [*L4 (`sm_89`)*], [*A100 (`sm_80`)*], [*G4 (`sm_120`)*], [*H100 (`sm_90`)*], [*Gate*],
      ),
      ..for i in range(1, l4-parity-rows.len()) {
        let l = l4-parity-rows.at(i)
        let a = a100-parity-rows.at(i)
        let g = g4-parity-rows.at(i)
        let h = h100-parity-rows.at(i)
        let l-pend = l.at(4) == "PENDING" or l.at(2) == "N/A"
        let a-pend = a.at(4) == "PENDING" or a.at(2) == "N/A"
        let g-pend = g.at(4) == "PENDING" or g.at(2) == "N/A"
        let h-pend = h.at(4) == "PENDING" or h.at(2) == "N/A"
        (
          [#raw(l.at(0))],
          [#raw(l.at(1))],
          if l-pend { [_Pending_] } else { [#sci(l.at(2), sig: 3) (#l.at(4))] },
          if a-pend { [_Pending_] } else { [#sci(a.at(2), sig: 3) (#a.at(4))] },
          if g-pend { [_Pending_] } else { [#sci(g.at(2), sig: 3) (#g.at(4))] },
          if h-pend { [_Pending_] } else { [#sci(h.at(2), sig: 3) (#h.at(4))] },
          [#raw(l.at(3))],
        )
      },
    )
  ],
  caption: [Side-by-side 4-suite CPU-oracle parity gates across Colab L4 (`sm_89`), A100 (`sm_80`), G4 Blackwell (`sm_120`), and H100 Hopper (`sm_90`) read from `benchmarks/results_gpu/{l4,a100,g4,h100}/gpu_oracle_parity.csv`.],
) <tab:bench-oracle-parity>

= M8b Multi-GPU Performance, Memory & Throughput Scorecard

#guide-box([Benchmark Scope, Device-Resident `odCMFD` & Bandwidth Separation], [
  Always compare timings alongside `Precision tier` and mesh size (@tab:bench-precision-config): `standard` runs `M8b` `Conf1` at `Hex1 × 18L` (`16,542` cells) and `2,048` CRAM zones; `ultra` runs `Tri(2) × 40L` (`882,240` cells) and `8,192` CRAM zones; and `extreme` runs `Tri(2) × 60L` (`1,323,360` cells, $80.0 times$ `standard`), `16,384` CRAM zones, and `60L` (`48+16` shells) Tier 2b TH. On the fixed-grid *`220,560 × 33G` (`14.56M` DoF)* benchmark, the updated *A100 Ampere (`sm_80`)* slot solves it in #sci(a100-kv.at("spx33g_wall_s"), sig: 3) s (#sci(a100-kv.at("spx33g_kernel_bw_gbps"), sig: 4) GB/s 33G kernel BW, #sci(a100-kv.at("kernel_mem_bw_gbps"), sig: 4) GB/s M8b BW --- `33.1×` faster than its `2026-12-12` `58.4 s` baseline; standalone microbenchmark `1.73 s` `f32` vs. `1.70 s` `f64`, with `f64` preconditioning `13.3%` faster on 1G PCG on `1:2`-FP64 Ampere while `f32` saves `96 MiB` VRAM, and Tier 2b TH / CRAM-16 `1.5`--`3.9×` faster than G4 despite Colab A100's `4.4 GB/s` PCIe Gen3 / `2.20 GHz` Xeon host), whereas the updated *L4 Ada (`sm_89`)* slot solves it in #sci(l4-kv.at("spx33g_wall_s"), sig: 3) s (#sci(l4-kv.at("spx33g_kernel_bw_gbps"), sig: 4) GB/s, `97.6%` of its `300 GB/s` GDDR6 peak --- `39.8×` faster than its `2026-12-11` `105.5 s` baseline). The *G4 Blackwell (`sm_120`)* slot, run with it, solves it in #sci(g4-kv.at("spx33g_wall_s"), sig: 3) s (`M10` target $<= 1.00 thin "s"$; #sci(g4-kv.at("spx33g_kernel_bw_gbps"), sig: 4) GB/s 33G kernel BW, #sci(g4-kv.at("kernel_mem_bw_gbps"), sig: 4) GB/s over the whole M8b stage, and #sci(find-suite-row(g4-suite, "m8c_steady").at(7), sig: 4) GB/s in the 93-replica steady BEPU @wilks1941 @glaeser2008). Separating host--device PCIe traffic (`pcie_xfer_mib` / `pcie_bw_gbps`, #sci(g4-kv.at("pcie_bw_gbps"), sig: 2) GB/s on G4 over the `3.93 s` solver-only window, or `0.530 GB/s` over the `5.74 s` end-to-end stage wall time, once per-sweep `111 MiB` copies are eliminated) from on-device fine-sweep throughput (`kernel_mem_bw_gbps` / `spx33g_kernel_bw_gbps`) prevents host-sync metrics from masquerading as GDDR/HBM bandwidth. Use `./scripts/bench_multi_gpu <slot>` (`make bench-multi-gpu`) for apples-to-apples multi-GPU updates across the identical device-resident binary.
])

#figure(
  block[
    #set text(size: 7.3pt)
    #set table(inset: (x: 3.3pt, y: 3.3pt))
    #table(
      columns: (1.42fr, 0.78fr, 0.78fr, 0.78fr, 0.78fr),
      align: (left, right, right, right, right),
      table.header(
        [*Observable (`gpu_core_summary.csv`)*], [*L4 (`sm_89`)*], [*A100 (`sm_80`)*], [*G4 (`sm_120`)*], [*H100 (`sm_90`)*],
      ),
      ..{
        let lp = is-kv-pending(l4-kv)
        let ap = is-kv-pending(a100-kv)
        let gp = is-kv-pending(g4-kv)
        let hp = is-kv-pending(h100-kv)
        let spx33g-bw-cell(kv, pend) = {
          let w = kv.at("spx33g_wall_s", default: "N/A")
          if pend or w == "N/A" {
            [_Pending_]
          } else {
            let kbw = kv.at("spx33g_kernel_bw_gbps", default: "N/A")
            let pbw = kv.at("spx33g_pcie_gbps", default: kv.at("spx33g_bw_gbps", default: "N/A"))
            if kbw != "N/A" {
              [#sci(w, sig: 3) / #sci(kbw, sig: 3)]
            } else if pbw != "N/A" {
              [#sci(w, sig: 3) / #sci(pbw, sig: 2) (PCIe)]
            } else {
              [#sci(w, sig: 3) / N/A]
            }
          }
        }
        let kernel-bw-cell(kv, pend) = {
          if pend {
            [_Pending_]
          } else {
            let kbw = kv.at("kernel_mem_bw_gbps", default: kv.at("spx33g_kernel_bw_gbps", default: "N/A"))
            if kbw == "N/A" { [_Re-run_] } else { [#sci(kbw, sig: 4)] }
          }
        }
        let pcie-cell(kv, pend) = {
          if pend {
            [_Pending_]
          } else {
            let pmib = kv.at("pcie_xfer_mib", default: "N/A")
            let pbw = kv.at("pcie_bw_gbps", default: kv.at("gddr_bw_gbps", default: "N/A"))
            if pmib != "N/A" and pbw != "N/A" {
              [#sci(pmib, sig: 3) / #sci(pbw, sig: 3)]
            } else if pbw != "N/A" {
              [#sci(pbw, sig: 3) GB/s]
            } else {
              [N/A]
            }
          }
        }
        let split-cell(kv, pend) = {
          let c = kv.at("spx33g_cmfd_wall_s", default: "N/A")
          let f = kv.at("spx33g_fine_wall_s", default: "N/A")
          if pend or c == "N/A" or f == "N/A" { [_N/A_] } else { [#sci(c, sig: 3) / #sci(f, sig: 3)] }
        }
        (
          [Precision tier],
          num-or-pending(l4-kv.at("precision_tier", default: "N/A"), lp),
          num-or-pending(a100-kv.at("precision_tier", default: "N/A"), ap),
          num-or-pending(g4-kv.at("precision_tier", default: "N/A"), gp),
          num-or-pending(h100-kv.at("precision_tier", default: "N/A"), hp),
          [`Conf1` mesh / 3D cells],
          if lp { [_Pending_] } else { [#l4-kv.at("mesh_subdivision", default: "N/A")×#l4-kv.at("n_axial", default: "0") (#l4-kv.at("n_cells_3d"))] },
          if ap { [_Pending_] } else { [#a100-kv.at("mesh_subdivision", default: "N/A")×#a100-kv.at("n_axial", default: "0") (#a100-kv.at("n_cells_3d"))] },
          if gp { [_Pending_] } else { [#g4-kv.at("mesh_subdivision", default: "N/A")×#g4-kv.at("n_axial", default: "0") (#g4-kv.at("n_cells_3d"))] },
          if hp { [_Pending_] } else { [#h100-kv.at("mesh_subdivision", default: "N/A")×#h100-kv.at("n_axial", default: "0") (#h100-kv.at("n_cells_3d"))] },
          [Forward #keff / Adjoint #keffAdj mismatch (pcm)],
          if lp { [_Pending_] } else { [#sci(l4-kv.at("keff_fwd"), sig: 7) (#sci(l4-kv.at("adj_mismatch_pcm"), sig: 2))] },
          if ap { [_Pending_] } else { [#sci(a100-kv.at("keff_fwd"), sig: 7) (#sci(a100-kv.at("adj_mismatch_pcm"), sig: 2))] },
          if gp { [_Pending_] } else { [#sci(g4-kv.at("keff_fwd"), sig: 7) (#sci(g4-kv.at("adj_mismatch_pcm"), sig: 2))] },
          if hp { [_Pending_] } else { [#sci(h100-kv.at("keff_fwd"), sig: 7) (#sci(h100-kv.at("adj_mismatch_pcm"), sig: 2))] },
          [Tier 2b 33G scale (cells / unknowns)],
          if lp or l4-kv.at("spx33g_cells", default: "N/A") == "N/A" { [_Pending_] } else { [#l4-kv.at("spx33g_cells") / #l4-kv.at("spx33g_unknowns")] },
          if ap or a100-kv.at("spx33g_cells", default: "N/A") == "N/A" { [_Pending_] } else { [#a100-kv.at("spx33g_cells") / #a100-kv.at("spx33g_unknowns")] },
          if gp or g4-kv.at("spx33g_cells", default: "N/A") == "N/A" { [_Pending_] } else { [#g4-kv.at("spx33g_cells") / #g4-kv.at("spx33g_unknowns")] },
          if hp or h100-kv.at("spx33g_cells", default: "N/A") == "N/A" { [_Pending_] } else { [#h100-kv.at("spx33g_cells") / #h100-kv.at("spx33g_unknowns")] },
          [Tier 2b 33G `SP3` `CMFD` time / kern. BW (s / GB/s)],
          spx33g-bw-cell(l4-kv, lp),
          spx33g-bw-cell(a100-kv, ap),
          spx33g-bw-cell(g4-kv, gp),
          spx33g-bw-cell(h100-kv, hp),
          [Tier 2b 33G coarse CMFD / GPU fine split (s)],
          split-cell(l4-kv, lp),
          split-cell(a100-kv, ap),
          split-cell(g4-kv, gp),
          split-cell(h100-kv, hp),
          [Batched `CRAM-16` zones / time (s)],
          if lp { [_Pending_] } else { [#l4-kv.at("cram_zones") (#sci(l4-kv.at("cram_wall_s"), sig: 3) s)] },
          if ap { [_Pending_] } else { [#a100-kv.at("cram_zones") (#sci(a100-kv.at("cram_wall_s"), sig: 3) s)] },
          if gp { [_Pending_] } else { [#g4-kv.at("cram_zones") (#sci(g4-kv.at("cram_wall_s"), sig: 3) s)] },
          if hp { [_Pending_] } else { [#h100-kv.at("cram_zones") (#sci(h100-kv.at("cram_wall_s"), sig: 3) s)] },
          [Tier 2b TH pins / subchannels solved],
          if lp { [_Pending_] } else { [#l4-kv.at("tier2b_th_pins") / #l4-kv.at("tier2b_th_subchannels")] },
          if ap { [_Pending_] } else { [#a100-kv.at("tier2b_th_pins") / #a100-kv.at("tier2b_th_subchannels")] },
          if gp { [_Pending_] } else { [#g4-kv.at("tier2b_th_pins") / #g4-kv.at("tier2b_th_subchannels")] },
          if hp { [_Pending_] } else { [#h100-kv.at("tier2b_th_pins") / #h100-kv.at("tier2b_th_subchannels")] },
          [`SP3` + pin-recon stage time (s)],
          sci-or-pending(l4-kv.at("sp3_wall_s", default: "N/A"), lp, sig: 3),
          sci-or-pending(a100-kv.at("sp3_wall_s", default: "N/A"), ap, sig: 3),
          sci-or-pending(g4-kv.at("sp3_wall_s", default: "N/A"), gp, sig: 3),
          sci-or-pending(h100-kv.at("sp3_wall_s", default: "N/A"), hp, sig: 3),
          [Tier 2b subchannel + pin `TDMA` time (s)],
          sci-or-pending(l4-kv.at("tier2b_th_wall_s", default: "N/A"), lp, sig: 3),
          sci-or-pending(a100-kv.at("tier2b_th_wall_s", default: "N/A"), ap, sig: 3),
          sci-or-pending(g4-kv.at("tier2b_th_wall_s", default: "N/A"), gp, sig: 3),
          sci-or-pending(h100-kv.at("tier2b_th_wall_s", default: "N/A"), hp, sig: 3),
          [Pure GPU solver wall time (s)],
          sci-or-pending(l4-kv.at("solver_wall_s", default: "N/A"), lp, sig: 3),
          sci-or-pending(a100-kv.at("solver_wall_s", default: "N/A"), ap, sig: 3),
          sci-or-pending(g4-kv.at("solver_wall_s", default: "N/A"), gp, sig: 3),
          sci-or-pending(h100-kv.at("solver_wall_s", default: "N/A"), hp, sig: 3),
          [Oracle / CPU setup / NVRTC init (s)],
          if lp or l4-kv.at("oracle_wall_s", default: "N/A") == "N/A" { [_Pending_] } else { [#sci(l4-kv.at("oracle_wall_s"), sig: 2) / #sci(l4-kv.at("host_setup_s"), sig: 2) / #sci(l4-kv.at("nvrtc_init_s"), sig: 2)] },
          if ap or a100-kv.at("oracle_wall_s", default: "N/A") == "N/A" { [_Pending_] } else { [#sci(a100-kv.at("oracle_wall_s"), sig: 2) / #sci(a100-kv.at("host_setup_s"), sig: 2) / #sci(a100-kv.at("nvrtc_init_s"), sig: 2)] },
          if gp or g4-kv.at("oracle_wall_s", default: "N/A") == "N/A" { [_Pending_] } else { [#sci(g4-kv.at("oracle_wall_s"), sig: 2) / #sci(g4-kv.at("host_setup_s"), sig: 2) / #sci(g4-kv.at("nvrtc_init_s"), sig: 2)] },
          if hp or h100-kv.at("oracle_wall_s", default: "N/A") == "N/A" { [_Pending_] } else { [#sci(h100-kv.at("oracle_wall_s"), sig: 2) / #sci(h100-kv.at("host_setup_s"), sig: 2) / #sci(h100-kv.at("nvrtc_init_s"), sig: 2)] },
          [Total end-to-end GPU suite wall time (s)],
          sci-or-pending(l4-kv.at("wall_time_s", default: "N/A"), lp, sig: 3),
          sci-or-pending(a100-kv.at("wall_time_s", default: "N/A"), ap, sig: 3),
          sci-or-pending(g4-kv.at("wall_time_s", default: "N/A"), gp, sig: 3),
          sci-or-pending(h100-kv.at("wall_time_s", default: "N/A"), hp, sig: 3),
          [Peak resident VRAM (MiB, gate $< 6144$)],
          sci-or-pending(l4-kv.at("peak_vram_mib", default: "N/A"), lp, sig: 4),
          sci-or-pending(a100-kv.at("peak_vram_mib", default: "N/A"), ap, sig: 4),
          sci-or-pending(g4-kv.at("peak_vram_mib", default: "N/A"), gp, sig: 4),
          sci-or-pending(h100-kv.at("peak_vram_mib", default: "N/A"), hp, sig: 4),
          [On-device kernel throughput (GB/s)],
          kernel-bw-cell(l4-kv, lp),
          kernel-bw-cell(a100-kv, ap),
          kernel-bw-cell(g4-kv, gp),
          kernel-bw-cell(h100-kv, hp),
          [Host--device PCIe transfer (MiB / GB/s)],
          pcie-cell(l4-kv, lp),
          pcie-cell(a100-kv, ap),
          pcie-cell(g4-kv, gp),
          pcie-cell(h100-kv, hp),
        )
      },
    )
  ],
  caption: [Full-core `M8b` GPU benchmark comparison across Google Colab L4 (`sm_89`), A100 (`sm_80`), G4 Blackwell (`sm_120`), and H100 Hopper (`sm_90`) populated from `benchmarks/results_gpu/{l4,a100,g4,h100}/gpu_core_summary.csv`.],
) <tab:bench-m8b-compare>

= Precision Scaling & Full M0--M8c Suite Wall Times

`make report-assets-gpu GPU_SLOT=<slot> GPU_PRECISION=<tier>` runs the full `M0`--`M8c` suite in one process on one CUDA context, recording the precision preset (`precision_config.csv`) and one row per stage (`gpu_suite_timings.csv`). `./scripts/colab.sh <t4|l4|a100|g4|h100|auto> --precision <tier>` (modes `full` and `gpu`, default tier `ultra`) runs the same suite as six `report-assets-gpu` phases (`GPU_PHASE=m0-m6`, `m7-m8a`, `m8b`, then `m8c` once per stage through `M8C_REPORT_STAGES`), each merging its rows into the slot's `gpu_suite_timings.csv`. Two `M8c` rows are not plain stage times: `m8c_scurve` records only the batched pass (the stage also solves every point independently for the parity check, and its energy is prorated to the batched share), and `m8c_transient` runs its 59 CRW and 59 ULOF replicas on the host CPU, where the transient time loop runs (REVIEW §22.4).

#let cpu-prec = kv-map(csv("../studies/nuclear/sfr/superphenix/results/precision_config.csv"))
#let cpu-tier = cpu-prec.at("tier", default: "standard")

#let prec-val(pkv, key) = {
  let v = pkv.at(key, default: "PENDING")
  if v == "PENDING" or v == "N/A" {
    [_Pending_]
  } else if key == "k_tol" or key == "flux_tol" {
    sci(v, sig: 2)
  } else {
    text(
      font: "DejaVu Sans Mono",
      size: 5.5pt,
      v.replace("_", "_\u{200b}").replace("/", "/\u{200b}").replace(",", ",\u{200b}"),
    )
  }
}

#figure(
  block[
    #set text(size: 6.3pt)
    #set table(inset: (x: 2.5pt, y: 2.8pt))
    #table(
      columns: (0.82fr, 0.96fr, 0.90fr, 0.96fr, 0.96fr, 0.58fr),
      align: (left, left, left, left, left, left),
      table.header(
        [*Precision Parameter*], [*CPU (#raw(cpu-tier))*], [*L4 (`sm_89`)*], [*A100 (`sm_80`)*], [*G4 (`sm_120`)*], [*H100 (`sm_90`)*],
      ),
      ..for (label, key) in (
        ([Preset tier], "tier"),
        ([Criticality tol. $k_"tol"$], "k_tol"),
        ([Flux tol. $phi_"tol"$], "flux_tol"),
        ([M2 Hex-Z mesh], "m2_viz_hexz"),
        ([M2 RZ grid], "m2_viz_rz"),
        ([M3 Eigen 7-hex mesh], "m3_eigen_hexz"),
        ([M4 Burnup RZ x steps], "m4_deplete"),
        ([M5 TH channels x shells], "m5_th_rz"),
        ([M6 Transient mesh x BDF-2], "m6_transient"),
        ([M7a SPX grid & S-curve], "m7a_spx"),
        ([M7a OECD RZ x steps], "m7a_oecd"),
        ([M7b NEM / CMFD oracle], "m7b_nem"),
        ([M8a Subchannel zoom], "m8a_subchannel"),
        ([M8b GPU mesh / CRAM / TH], "m8b_gpu"),
      ) {
        (
          label,
          prec-val(cpu-prec, key),
          prec-val(l4-prec, key),
          prec-val(a100-prec, key),
          prec-val(g4-prec, key),
          prec-val(h100-prec, key),
        )
      },
    )
  ],
  caption: [CPU (#raw(cpu-tier)) preset (`studies/nuclear/sfr/superphenix/results/precision_config.csv`) vs. GPU parameterized precision configurations read from `benchmarks/results_gpu/{l4,a100,g4,h100}/precision_config.csv`.],
) <tab:bench-precision-config>

#let cpu-viz-meta = csv("../studies/nuclear/sfr/superphenix/results/viz_demo/run_meta.csv").at(1)
#let cpu-eig-meta = csv("../studies/nuclear/sfr/superphenix/results/eigen_demo/run_meta.csv").at(1)
#let cpu-dep-meta = csv("../studies/nuclear/sfr/superphenix/results/deplete_demo/run_meta.csv").at(1)
#let cpu-th-meta = csv("../studies/nuclear/sfr/superphenix/results/th_demo/run_meta.csv").at(1)
#let cpu-tr-meta = csv("../studies/nuclear/sfr/superphenix/results/transient_demo/run_meta.csv").at(1)
#let cpu-kgh-meta = csv("../studies/nuclear/sfr/superphenix/results/kgh_bench/run_meta.csv").at(1)
#let cpu-m7a-meta = csv("../studies/nuclear/sfr/superphenix/results/core_scorecard/run_meta.csv").at(1)

#let cpu-stage-s(meta) = str(float(meta.at(8)) / 1000.0)

#let suite-wall-cell(suite-rows, stage-name) = {
  let r = find-suite-row(suite-rows, stage-name)
  if r == none {
    [_Pending_]
  } else {
    [#sci(r.at(5), sig: 3) (#r.at(3))]
  }
}

#figure(
  block[
    #set text(size: 6.7pt)
    #set table(inset: (x: 2.8pt, y: 3.0pt))
    #table(
      columns: (0.72fr, 0.42fr, 0.68fr, 0.98fr, 0.98fr, 0.98fr, 0.56fr),
      align: (left, center, right, left, left, left, left),
      table.header(
        [*Stage*], [*Mile.*], [*CPU (#raw(cpu-tier), s)*], [*L4 (`sm_89`) Wall & Scale*], [*A100 (`sm_80`)*], [*G4 (`sm_120`)*], [*H100 (`sm_90`)*],
      ),
      ..for (stage, mile, cpu-cell) in (
        ("m0_m1", "M0-M1", [Contract + XS]),
        ("viz_demo", "M2", sci(cpu-stage-s(cpu-viz-meta), sig: 3)),
        ("eigen_demo", "M3", sci(cpu-stage-s(cpu-eig-meta), sig: 3)),
        ("deplete_demo", "M4", sci(cpu-stage-s(cpu-dep-meta), sig: 3)),
        ("th_demo", "M5", sci(cpu-stage-s(cpu-th-meta), sig: 3)),
        ("transient_demo", "M6", sci(cpu-stage-s(cpu-tr-meta), sig: 3)),
        ("kgh_bench", "M6", sci(cpu-stage-s(cpu-kgh-meta), sig: 3)),
        ("m7a_scorecard", "M7a", sci(cpu-stage-s(cpu-m7a-meta), sig: 3)),
        ("m7b_bench", "M7b", sci(cpu-stage-s(m7b-meta), sig: 3)),
        ("m8a_bench", "M8a", sci(cpu-stage-s(m8a-meta), sig: 3)),
        ("m8b_bench", "M8b", [CPU Oracle]),
        ("m8c_scurve", "M8c", [GPU Batched]),
        ("m8c_steady", "M8c", [GPU BEPU]),
        ("m8c_transient", "M8c", [Host-CPU BEPU]),
      ) {
        (
          [#raw(stage)],
          [#mile],
          cpu-cell,
          suite-wall-cell(l4-suite, stage),
          suite-wall-cell(a100-suite, stage),
          suite-wall-cell(g4-suite, stage),
          suite-wall-cell(h100-suite, stage),
        )
      },
    )
  ],
  caption: [Full `M0`--`M8c` pipeline timing comparison between M2 CPU baselines (`studies/nuclear/sfr/superphenix/results/*/run_meta.csv` & `benchmarks/results_gpu/subchannel_zoom/run_meta.csv`) and complete CUDA suite runs (`benchmarks/results_gpu/{l4,a100,g4,h100}/gpu_suite_timings.csv`). `m8c_scurve` is the batched pass only; `m8c_transient` runs on the host CPU.],
) <tab:bench-m0-m8-suite>

#let g4-m8c-cell(stage, target-s, target-label) = {
  let r = find-suite-row(g4-suite, stage)
  if r == none {
    [_Pending_]
  } else {
    let verdict = if float(r.at(5)) <= target-s [within] else [above]
    [#sci(r.at(5), sig: 3) s, #verdict the #target-label target (#raw(r.at(3)); #raw(r.at(4)))]
  }
}

#guide-box([`M8c` on the G4 Against Its Time Targets], [
  The `M8c` time targets on the 96 GB RTX PRO 6000 are `5 s` for the S-curve, `60 s` for the 59-run steady BEPU and `5 min` for the 59-run `100 s` transient BEPU (REVIEW §22.7, ROADMAP `M10`). The G4 suite rows:
  - *S-curve as one batch* (lanes of the batched engine): #g4-m8c-cell("m8c_scurve", 5.0, [`5 s`])#if find-suite-row(g4-suite, "m8c_scurve") != none [, with #sci(find-suite-row(g4-suite, "m8c_scurve").at(6), sig: 3) MiB of device memory in use with the lanes allocated].
  - *Steady BEPU* (59 coupled replicas, which keep the `standard` mesh above `standard`): #g4-m8c-cell("m8c_steady", 60.0, [`60 s`]).
  - *Transient BEPU* (59 CRW and 59 ULOF replicas on the host CPU; a replica stops when its sodium reaches the boiling margin): #g4-m8c-cell("m8c_transient", 300.0, [`5 min`]).
  All three run on synthetic data: the ECCO-33 tables @rimpault2002 for the S-curve and the builtin two-group bundles, with the synthetic uncertainties of REVIEW §22.3--§22.4, for the BEPU stages. `scripts/colab.sh --mode gpu` runs the steady BEPU on the `JEFF-3.3` covariance bundle separately, into `export/colab_<slot>/bepu_jeff33/` (`docs/G4_RUN_PLAN.md`).
])

= Precision-Tier Pareto Study: Speed vs. Accuracy (`fast` $arrow.r$ `extreme` on G4 Blackwell)

To quantify what each precision tier buys in physical accuracy and what it costs in runtime and energy on the Superphénix `CMP` core layout (`data/core_maps/superphenix_919.json` @garcia2019), all five preset tiers (`fast`, `standard`, `fine`, `ultra`, `extreme`) were executed end-to-end across all `14` stages (`M0`--`M8c`: `11` deterministic `M0`--`M8b` stages plus the `3` `M8c` stages, the batched S-curve and the steady and transient BEPU) on the same *NVIDIA RTX PRO 6000 Blackwell (`sm_120`, `96 GB GDDR7`)* runtime (`benchmarks/results_gpu/g4_tiers/`). Below we measure discretization convergence relative to the `extreme` reference across criticality, Doppler feedback, fuel/cladding peak temperatures, depletion, kinetics, and transient time-integration error.

#let g4t-list = (
  ("fast", "Fast"),
  ("standard", "Standard"),
  ("fine", "Fine"),
  ("ultra", "Ultra"),
  ("extreme", "Extreme"),
)

#let g4t-m8b = (:)
#let g4t-prec = (:)
#let g4t-suite = (:)
#let g4t-eig = (:)
#let g4t-dep-br = (:)
#let g4t-dep-ts = (:)
#let g4t-th = (:)
#let g4t-tr = (:)
#let g4t-spx = (:)
#let g4t-m8a = (:)

#for (t, _) in g4t-list {
  let p = "results_gpu/g4_tiers/" + t + "/"
  g4t-m8b.insert(t, kv-map(csv(p + "gpu_core_summary.csv")))
  g4t-prec.insert(t, kv-map(csv(p + "precision_config.csv")))
  g4t-suite.insert(t, csv(p + "gpu_suite_timings.csv"))
  g4t-eig.insert(t, csv(p + "eigen_demo/kinetics.csv").at(1))
  g4t-dep-br.insert(t, csv(p + "deplete_demo/breeding.csv").at(1))
  g4t-dep-ts.insert(t, csv(p + "deplete_demo/timeseries.csv").at(1))
  g4t-th.insert(t, csv(p + "th_demo/th_summary.csv").at(1))
  g4t-tr.insert(t, csv(p + "transient_demo/transient_summary.csv").at(1))
  g4t-spx.insert(t, csv(p + "core_scorecard/spx_startup/spx_startup_summary.csv").at(1))
  g4t-m8a.insert(t, csv(p + "subchannel_zoom/subchannel_zoom_summary.csv").at(1))
}

#let suite-m0-m8b-s(rows) = {
  let s = 0.0
  for i in range(1, rows.len()) {
    let r = rows.at(i)
    if r.at(2) == "OK" and r.at(1) != "M8c" { s += float(r.at(5)) }
  }
  s
}

#let suite-total-s(rows) = {
  let s = 0.0
  for i in range(1, rows.len()) {
    let r = rows.at(i)
    if r.at(2) == "OK" { s += float(r.at(5)) }
  }
  s
}

#let suite-total-j(rows) = {
  let s = 0.0
  for i in range(1, rows.len()) {
    let r = rows.at(i)
    if r.at(2) == "OK" { s += float(r.at(8)) }
  }
  s
}

#let drho-pcm(k-val, k-ref) = {
  (1.0 / float(k-ref) - 1.0 / float(k-val)) * 1.0e5
}

#let ref-kv = g4t-m8b.at("extreme")
#let ref-spx = g4t-spx.at("extreme")
#let ref-eig = g4t-eig.at("extreme")
#let ref-th = g4t-th.at("extreme")
#let ref-dep-k = g4t-dep-ts.at("extreme").at(1)
#let fast-m08b-s = suite-m0-m8b-s(g4t-suite.at("fast"))
#let ext-m08b-s = suite-m0-m8b-s(g4t-suite.at("extreme"))
#let fast-suite-s = suite-total-s(g4t-suite.at("fast"))
#let ext-suite-s = suite-total-s(g4t-suite.at("extreme"))

The `M8c` stages are not part of that convergence study. From `standard` up they run the S-curve on the same `Tri(1) × 40L` `33G` core, and the BEPU replicas keep the `standard` mesh (`Tri(1) × 40L` steady, `8 × 18` `RZ` transients; REVIEW §22.3, §22.9), so `standard` to `extreme` report the same envelopes (`extreme`: #raw(find-suite-row(g4t-suite.at("extreme"), "m8c_steady").at(4)); #raw(find-suite-row(g4t-suite.at("extreme"), "m8c_transient").at(4))). Only `fast` differs (`Hex1 × 8L`, `4 × 6` `RZ`, `20 s` transients). The S-curve has 3 points at `fast`, 11 at `standard` and 21 from `fine` up: its wall time follows the point count from `standard` to `fine` and stays flat from `fine` to `extreme`.

#figure(
  block[
    #set text(size: 7.0pt)
    #set table(inset: (x: 2.8pt, y: 3.1pt))
    #table(
      columns: (0.72fr, 0.64fr, 1.08fr, 0.78fr, 0.60fr, 1.18fr, 0.90fr, 0.68fr, 0.70fr),
      align: (left, right, left, left, right, left, right, right, right),
      table.header(
        [*Tier*], [*$k_"tol"$*], [*`Conf1` Mesh (Cells)*], [*TH (`nz` / Sh)*], [*`CRAM`*], [*`M8b` `SP3`/`33G`/`TH` (s)*], [*14-Stg Wall / vs Fast*], [*Energy (kJ)*], [*`M8b` VRAM*],
      ),
      ..for (t, label) in g4t-list {
        let kv = g4t-m8b.at(t)
        let pr = g4t-prec.at(t)
        let st = g4t-suite.at(t)
        let tot-s = suite-total-s(st)
        let tot-kj = suite-total-j(st) / 1000.0
        let mult = tot-s / fast-suite-s
        (
          [*#label*],
          sci(pr.at("k_tol"), sig: 1),
          [#kv.at("mesh_subdivision")×#kv.at("n_axial") (#kv.at("n_cells_3d"))],
          [#raw(kv.at("th_nz") + "L") / #raw(kv.at("th_pin_shells"))],
          [#kv.at("cram_zones")],
          [#sci(kv.at("sp3_wall_s"), sig: 3) / #sci(kv.at("spx33g_wall_s"), sig: 3) / #sci(kv.at("tier2b_th_wall_s"), sig: 3)],
          [#sci(tot-s, sig: 3) s (#sci(mult, sig: 3)×)],
          [#sci(tot-kj, sig: 3)],
          [#sci(kv.at("peak_vram_mib"), sig: 4)],
        )
      },
    )
  ],
  caption: [Five-tier `G4 Blackwell` (`sm_120`) mesh/tolerance scaling, `M8b` sub-stage breakdown (`SP3 Conf1+Adj+Pins` / `33G 1G-odCMFD` / `117,493`-pin Tier 2b TH; `fast` runs `33G` on `Hex1 × 8L` whereas `standard`--`extreme` all evaluate the fixed `Tri(1) × 40L` `220,560 × 33G` full core), full `14`-stage (`M0`--`M8c`) suite wall time, total GPU energy, and `M8b` peak VRAM in MiB (`benchmarks/results_gpu/g4_tiers/`).],
) <tab:bench-pareto-scale>

#figure(
  block[
    #set text(size: 6.5pt)
    #set table(inset: (x: 2.3pt, y: 2.8pt))
    #table(
      columns: (0.64fr, 1.06fr, 0.88fr, 1.14fr, 0.88fr, 0.86fr, 0.78fr, 0.80fr, 0.74fr),
      align: (left, right, right, right, right, right, right, right, right),
      table.header(
        [*Tier*], [*`Conf1` #keff ($Delta rho$)*], [*`SPX` $K_D$ / `SCP` (pcm)*], [*Tier 2b $T_"f,max"$ ($Delta T$ K)*], [*Tier 2b $T_"ci"$ / $T_"Na"$ (K)*], [*`M3` #keff ($Delta rho$)*], [*`M4` $k_"BOC"$ / `BR0`*], [*`M5` `TH` #keff ($Delta rho$)*], [*`M6` PkErr / `M8a` $T_"f"$*],
      ),
      ..for (t, label) in g4t-list {
        let kv = g4t-m8b.at(t)
        let spx = g4t-spx.at(t)
        let eig = g4t-eig.at(t)
        let depk = g4t-dep-ts.at(t).at(1)
        let depbr = g4t-dep-br.at(t).at(4)
        let th = g4t-th.at(t)
        let tr = g4t-tr.at(t)
        let m8a = g4t-m8a.at(t)
        let dr-spx = drho-pcm(kv.at("keff_fwd"), ref-kv.at("keff_fwd"))
        let dt-tf = float(kv.at("tier2b_t_fuel_max_k")) - float(ref-kv.at("tier2b_t_fuel_max_k"))
        let dr-eig = drho-pcm(eig.at(0), ref-eig.at(0))
        let dr-th = drho-pcm(th.at(1), ref-th.at(1))
        (
          [*#label*],
          if t == "extreme" [#sci(kv.at("keff_fwd"), sig: 7) (ref)] else [#sci(kv.at("keff_fwd"), sig: 7) (#sci(dr-spx, sig: 3, plus: true))],
          [#sci(spx.at(10), sig: 4) / #sci(spx.at(13), sig: 4)],
          if t == "extreme" [#sci(kv.at("tier2b_t_fuel_max_k"), sig: 5) (ref)] else [#sci(kv.at("tier2b_t_fuel_max_k"), sig: 5) (#sci(dt-tf, sig: 3, plus: true))],
          [#sci(kv.at("tier2b_t_clad_in_max_k"), sig: 4) / #sci(kv.at("tier2b_t_na_out_max_k"), sig: 4)],
          if t == "extreme" [#sci(eig.at(0), sig: 6) (ref)] else [#sci(eig.at(0), sig: 6) (#sci(dr-eig, sig: 3, plus: true))],
          [#sci(depk, sig: 5) / #sci(depbr, sig: 5)],
          if t == "extreme" [#sci(th.at(1), sig: 6) (ref)] else [#sci(th.at(1), sig: 6) (#sci(dr-th, sig: 3, plus: true))],
          [#sci(tr.at(5), sig: 2)% / #sci(m8a.at(16), sig: 4) K],
        )
      },
    )
  ],
  caption: [Discretization convergence of key multiphysics observables across all five tiers on `G4 Blackwell` (`sm_120`), reporting signed reactivity shifts $Delta rho = (1\/k_"extreme" - 1\/k) times 10^5 thin "pcm"$ and temperature deltas $Delta T = T - T_"extreme" thin "K"$ against the archival `extreme` solution.],
) <tab:bench-pareto-accuracy>

#figure(
  block[
    #set text(size: 6.7pt)
    #set table(inset: (x: 2.7pt, y: 2.7pt))
    #table(
      columns: (0.86fr, 0.48fr, 0.72fr, 0.72fr, 0.72fr, 0.72fr, 0.72fr, 0.72fr, 0.78fr),
      align: (left, center, right, right, right, right, right, right, right),
      table.header(
        [*Stage*], [*Mile.*], [*`fast` (s)*], [*`standard` (s)*], [*`fine` (s)*], [*`ultra` (s)*], [*`extreme` (s)*], [*`ext/fast`*], [*`M2/G4 ext`*],
      ),
      ..for (stage, mile, cpu-s) in (
        ("m0_m1", "M0-M1", none),
        ("viz_demo", "M2", cpu-stage-s(cpu-viz-meta)),
        ("eigen_demo", "M3", cpu-stage-s(cpu-eig-meta)),
        ("deplete_demo", "M4", cpu-stage-s(cpu-dep-meta)),
        ("th_demo", "M5", cpu-stage-s(cpu-th-meta)),
        ("transient_demo", "M6", cpu-stage-s(cpu-tr-meta)),
        ("kgh_bench", "M6", cpu-stage-s(cpu-kgh-meta)),
        ("m7a_scorecard", "M7a", cpu-stage-s(cpu-m7a-meta)),
        ("m7b_bench", "M7b", cpu-stage-s(m7b-meta)),
        ("m8a_bench", "M8a", cpu-stage-s(m8a-meta)),
        ("m8b_bench", "M8b", none),
      ) {
        let tf = float(find-suite-row(g4t-suite.at("fast"), stage).at(5))
        let ts = float(find-suite-row(g4t-suite.at("standard"), stage).at(5))
        let ti = float(find-suite-row(g4t-suite.at("fine"), stage).at(5))
        let tu = float(find-suite-row(g4t-suite.at("ultra"), stage).at(5))
        let te = float(find-suite-row(g4t-suite.at("extreme"), stage).at(5))
        (
          [#raw(stage)],
          [#mile],
          sci(tf, sig: 3),
          sci(ts, sig: 3),
          sci(ti, sig: 3),
          sci(tu, sig: 3),
          sci(te, sig: 3),
          [#sci(te / tf, sig: 3)×],
          if cpu-s == none [---] else [#sci(float(cpu-s) / te, sig: 3)×],
        )
      },
      [*Subtotal `M0`--`M8b`*], [*11 stg*],
      [*#sci(suite-m0-m8b-s(g4t-suite.at("fast")), sig: 3) s*],
      [*#sci(suite-m0-m8b-s(g4t-suite.at("standard")), sig: 3) s*],
      [*#sci(suite-m0-m8b-s(g4t-suite.at("fine")), sig: 3) s*],
      [*#sci(suite-m0-m8b-s(g4t-suite.at("ultra")), sig: 3) s*],
      [*#sci(suite-m0-m8b-s(g4t-suite.at("extreme")), sig: 3) s*],
      [*#sci(ext-m08b-s / fast-m08b-s, sig: 3)×*],
      [*---*],
      ..for (stage, mile, cpu-s) in (
        ("m8c_scurve", "M8c", none),
        ("m8c_steady", "M8c", none),
        ("m8c_transient", "M8c", none),
      ) {
        let tf = float(find-suite-row(g4t-suite.at("fast"), stage).at(5))
        let ts = float(find-suite-row(g4t-suite.at("standard"), stage).at(5))
        let ti = float(find-suite-row(g4t-suite.at("fine"), stage).at(5))
        let tu = float(find-suite-row(g4t-suite.at("ultra"), stage).at(5))
        let te = float(find-suite-row(g4t-suite.at("extreme"), stage).at(5))
        (
          [#raw(stage)],
          [#mile],
          sci(tf, sig: 3),
          sci(ts, sig: 3),
          sci(ti, sig: 3),
          sci(tu, sig: 3),
          sci(te, sig: 3),
          [#sci(te / tf, sig: 3)×],
          if cpu-s == none [---] else [#sci(float(cpu-s) / te, sig: 3)×],
        )
      },
      [*Total Suite*], [*`M0`--`M8c`*],
      [*#sci(suite-total-s(g4t-suite.at("fast")), sig: 3) s*],
      [*#sci(suite-total-s(g4t-suite.at("standard")), sig: 3) s*],
      [*#sci(suite-total-s(g4t-suite.at("fine")), sig: 3) s*],
      [*#sci(suite-total-s(g4t-suite.at("ultra")), sig: 3) s*],
      [*#sci(suite-total-s(g4t-suite.at("extreme")), sig: 3) s*],
      [*#sci(ext-suite-s / fast-suite-s, sig: 3)×*],
      [*---*],
    )
  ],
  caption: [Full `14`-stage `M0`--`M8c` wall-clock scaling matrix (in seconds) across all five precision tiers on `G4 Blackwell`, including the `11`-stage deterministic subtotal (`M0`--`M8b`), the `M8c` batched S-curve and BEPU stages, `extreme / fast` growth ratios, and `M2 CPU (extreme) / G4 (extreme)` speedup factors on shared stages (`M2`--`M8a`).],
) <tab:bench-pareto-stages>

#figure(
  kind: image,
  grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    box(width: 100%, height: 158pt, stroke: 0.6pt + luma(185), radius: 3pt, fill: rgb("#fcfcfd"))[
      #let px0 = 36pt
      #let px1 = 222pt
      #let py0 = 26pt
      #let py1 = 128pt
      #let xmin = -0.45
      #let xmax = 0.72
      #let ymin = -1.4
      #let ymax = 3.6
      #let mx(v) = px0 + (px1 - px0) * ((calc.log(v, base: 10) - xmin) / (xmax - xmin))
      #let my(v) = py1 - (py1 - py0) * ((calc.log(calc.max(calc.abs(v), 0.04), base: 10) - ymin) / (ymax - ymin))

      #place(top + left, dx: 8pt, dy: 6pt)[
        #text(size: 7.4pt, weight: "bold", fill: rgb("#0f172a"))[Pareto Frontier: Error vs. M8b Time]
      ]
      #for (yv, lbl) in ((-1.0, [10⁻¹]), (0.0, [1]), (1.0, [10]), (2.0, [10²]), (3.0, [10³])) {
        let yy = py1 - (py1 - py0) * ((yv - ymin) / (ymax - ymin))
        place(top + left, line(start: (px0, yy), end: (px1, yy), stroke: (paint: luma(230), thickness: 0.5pt)))
        place(top + left, dx: 6pt, dy: yy - 4pt)[#text(size: 6.2pt, fill: luma(95))[#lbl]]
      }
      #for (xv, lbl) in ((0.5, [0.5s]), (1.0, [1s]), (2.0, [2s]), (4.0, [4s])) {
        let xx = mx(xv)
        place(top + left, line(start: (xx, py0), end: (xx, py1), stroke: (paint: luma(232), thickness: 0.5pt)))
        place(top + left, dx: xx - 7pt, dy: py1 + 3pt)[#text(size: 6.2pt, fill: luma(95))[#lbl]]
      }
      #place(top + left, line(start: (px0, py0), end: (px0, py1), stroke: 0.8pt + luma(90)))
      #place(top + left, line(start: (px0, py1), end: (px1, py1), stroke: 0.8pt + luma(90)))
      #let ext-x = mx(float(ref-kv.at("solver_wall_s")))
      #place(top + left, line(start: (ext-x, py0), end: (ext-x, py1), stroke: (paint: rgb("#0f766e"), thickness: 0.8pt, dash: "dashed")))
      #place(top + left, dx: ext-x - 36pt, dy: py0 + 2pt)[#text(size: 5.8pt, fill: rgb("#0f766e"), weight: "bold")[extreme ref]]

      #let non-ext = ("fast", "standard", "fine", "ultra")
      #for i in range(0, non-ext.len()) {
        let t = non-ext.at(i)
        let kv = g4t-m8b.at(t)
        let xx = mx(float(kv.at("solver_wall_s")))
        let y-rho = my(drho-pcm(kv.at("keff_fwd"), ref-kv.at("keff_fwd")))
        let y-tf = my(float(kv.at("tier2b_t_fuel_max_k")) - float(ref-kv.at("tier2b_t_fuel_max_k")))
        if i + 1 < non-ext.len() {
          let tn = non-ext.at(i + 1)
          let kvn = g4t-m8b.at(tn)
          let xxn = mx(float(kvn.at("solver_wall_s")))
          let yn-rho = my(drho-pcm(kvn.at("keff_fwd"), ref-kv.at("keff_fwd")))
          let yn-tf = my(float(kvn.at("tier2b_t_fuel_max_k")) - float(ref-kv.at("tier2b_t_fuel_max_k")))
          place(top + left, line(start: (xx, y-rho), end: (xxn, yn-rho), stroke: 1.3pt + rgb("#2563eb")))
          place(top + left, line(start: (xx, y-tf), end: (xxn, yn-tf), stroke: 1.3pt + rgb("#dc2626")))
        }
        // Points are marked with × crosses, as in every report chart.
        let cross(cx, cy, col) = {
          let h = 2.6pt
          place(top + left, line(start: (cx - h, cy - h), end: (cx + h, cy + h), stroke: 1.2pt + col))
          place(top + left, line(start: (cx - h, cy + h), end: (cx + h, cy - h), stroke: 1.2pt + col))
        }
        cross(xx, y-rho, rgb("#2563eb"))
        cross(xx, y-tf, rgb("#dc2626"))
        let lx = if t == "fine" { xx + 2pt } else { xx - 9pt }
        let ly = if t == "fine" { y-rho - 11pt } else { y-rho - 10pt }
        place(top + left, dx: lx, dy: ly)[#text(size: 5.8pt, fill: rgb("#1e3a8a"))[#t]]
      }
      #place(top + left, dx: 64pt, dy: 141pt)[#text(size: 6.3pt, fill: luma(70))[Pure M8b GPU Solver Time (s, log10)]]
      #place(top + left, dx: 42pt, dy: 112pt)[
        #text(size: 6.0pt, fill: rgb("#2563eb"))[× |$Delta rho$| (pcm)] #h(6pt)
        #text(size: 6.0pt, fill: rgb("#dc2626"))[× |$Delta T_"f,max"$| (K)]
      ]
    ],
    box(width: 100%, height: 158pt, stroke: 0.6pt + luma(185), radius: 3pt, fill: rgb("#fcfcfd"))[
      #place(top + left, dx: 8pt, dy: 6pt)[
        #text(size: 7.4pt, weight: "bold", fill: rgb("#0f172a"))[Full 14-Stage Wall Time Scaling (G4)]
      ]
      #let max-tot = suite-total-s(g4t-suite.at("extreme"))
      #let ycur = 25pt
      #for (t, label) in g4t-list {
        let tot = suite-total-s(g4t-suite.at(t))
        let w = 120pt * (tot / max-tot)
        let col = if t == "fast" { rgb("#64748b") } else if t == "standard" { rgb("#0284c7") } else if t == "fine" { rgb("#2563eb") } else if t == "ultra" { rgb("#7c3aed") } else { rgb("#0f766e") }
        place(top + left, dx: 8pt, dy: ycur + 2pt)[#text(size: 6.6pt, weight: "bold")[#label]]
        place(top + left, dx: 50pt, dy: ycur + 2pt)[#rect(width: calc.max(w, 2pt), height: 10pt, fill: col, radius: 1.5pt)]
        place(top + left, dx: 54pt + calc.max(w, 2pt), dy: ycur + 2pt)[#text(size: 6.3pt)[#sci(tot, sig: 3) s]]
        ycur += 16pt
      }
      #place(top + left, dx: 8pt, dy: 111pt)[
        #text(size: 6.6pt, weight: "bold", fill: rgb("#0f172a"))[33G 1G-odCMFD stays sub-second:]
        #linebreak()
        #text(size: 6.2pt, fill: luma(70))[
          `standard`: #sci(g4t-m8b.at("standard").at("spx33g_wall_s"), sig: 3) s · `fine`: #sci(g4t-m8b.at("fine").at("spx33g_wall_s"), sig: 3) s#linebreak()`ultra`: #sci(g4t-m8b.at("ultra").at("spx33g_wall_s"), sig: 3) s · `extreme`: #sci(g4t-m8b.at("extreme").at("spx33g_wall_s"), sig: 3) s ($< 1.00$ s M10 target).
        ]
      ]
    ],
  ),
  caption: [Five-tier Pareto frontier on `G4 Blackwell` (`sm_120`): discretization error vs. `M8b` pure GPU solver time (left) and total `14`-stage (`M0`--`M8c`) suite scaling vs. constant sub-second `220,560 × 33G` `1G-odCMFD` runtime (right).],
) <fig:bench-pareto-charts>

#let dr-fast = drho-pcm(g4t-m8b.at("fast").at("keff_fwd"), ref-kv.at("keff_fwd"))
#let dt-fast = float(g4t-m8b.at("fast").at("tier2b_t_fuel_max_k")) - float(ref-kv.at("tier2b_t_fuel_max_k"))
#let dr-std = drho-pcm(g4t-m8b.at("standard").at("keff_fwd"), ref-kv.at("keff_fwd"))
#let dt-std = float(g4t-m8b.at("standard").at("tier2b_t_fuel_max_k")) - float(ref-kv.at("tier2b_t_fuel_max_k"))
#let dr-fine = drho-pcm(g4t-m8b.at("fine").at("keff_fwd"), ref-kv.at("keff_fwd"))
#let dt-fine = float(g4t-m8b.at("fine").at("tier2b_t_fuel_max_k")) - float(ref-kv.at("tier2b_t_fuel_max_k"))
#let dt-m8b-std-fine = float(g4t-m8b.at("fine").at("solver_wall_s")) - float(g4t-m8b.at("standard").at("solver_wall_s"))
#let dr-ultra = drho-pcm(g4t-m8b.at("ultra").at("keff_fwd"), ref-kv.at("keff_fwd"))
#let dt-ultra-f = float(g4t-m8b.at("ultra").at("tier2b_t_fuel_max_k")) - float(ref-kv.at("tier2b_t_fuel_max_k"))
#let dt-ultra-ci = float(g4t-m8b.at("ultra").at("tier2b_t_clad_in_max_k")) - float(ref-kv.at("tier2b_t_clad_in_max_k"))
#let dt-ultra-na = float(g4t-m8b.at("ultra").at("tier2b_t_na_out_max_k")) - float(ref-kv.at("tier2b_t_na_out_max_k"))
#let max-cpu-g4-ratio = {
  let r = 0.0
  for (st, cs) in (
    ("viz_demo", cpu-stage-s(cpu-viz-meta)),
    ("eigen_demo", cpu-stage-s(cpu-eig-meta)),
    ("deplete_demo", cpu-stage-s(cpu-dep-meta)),
    ("th_demo", cpu-stage-s(cpu-th-meta)),
    ("transient_demo", cpu-stage-s(cpu-tr-meta)),
    ("kgh_bench", cpu-stage-s(cpu-kgh-meta)),
    ("m7a_scorecard", cpu-stage-s(cpu-m7a-meta)),
    ("m7b_bench", cpu-stage-s(m7b-meta)),
    ("m8a_bench", cpu-stage-s(m8a-meta)),
  ) {
    let g = float(find-suite-row(g4t-suite.at("extreme"), st).at(5))
    let q = float(cs) / g
    if q > r { r = q }
  }
  r
}

#guide-box([Tier-Selection Guidance From the G4 Pareto Curve], [
  - *`fast` (#sci(suite-total-s(g4t-suite.at("fast")), sig: 3) s 14-stage suite / #sci(g4t-m8b.at("fast").at("solver_wall_s"), sig: 3) s `M8b`):* CI regression and wiring check (`Hex1 × 8L`, $#sci(dr-fast, sig: 4, plus: true) thin "pcm"$ / $#sci(dt-fast, sig: 3, plus: true) thin "K"$ coarse bias; `M8c` runs a 3-point S-curve and `20 s` transients).
  - *`standard` (#sci(suite-total-s(g4t-suite.at("standard")), sig: 3) s 14-stage suite / #sci(g4t-m8b.at("standard").at("solver_wall_s"), sig: 3) s `M8b`):* Quick baseline check (`Hex1 × 18L`, $#sci(dr-std, sig: 4, plus: true) thin "pcm"$ / $#sci(dt-std, sig: 3, plus: true) thin "K"$ bias). It already runs the full `220,560 × 33G` core in #sci(g4t-m8b.at("standard").at("spx33g_wall_s"), sig: 3) s, an 11-point `M8c` S-curve and the full `100 s` CRW and ULOF BEPU (#raw(find-suite-row(g4t-suite.at("standard"), "m8c_transient").at(4))).
  - *`fine` (#sci(suite-total-s(g4t-suite.at("fine")), sig: 3) s 14-stage suite / #sci(g4t-m8b.at("fine").at("solver_wall_s"), sig: 3) s `M8b`) --- Design-Sweep Knee:* Upgrading `Hex1 -> Tri(1)` and `18L` $arrow.r$ `40L` slashes `Conf1` error $#sci(calc.abs(dr-std / dr-fine), sig: 2) times$ ($#sci(dr-fine, sig: 4, plus: true) thin "pcm"$) and $T_"f,max"$ error $#sci(calc.abs(dt-std / dt-fine), sig: 2) times$ ($#sci(dt-fine, sig: 3, plus: true) thin "K"$) for only $#sci(dt-m8b-std-fine, sig: 2, plus: true) thin "s"$ in `M8b`. It is also the first tier with the 21-point `M8c` S-curve, on the same `Tri(1) × 40L` `33G` core as `standard`.
  - *`ultra` (#sci(suite-total-s(g4t-suite.at("ultra")), sig: 3) s 14-stage suite / #sci(g4t-m8b.at("ultra").at("solver_wall_s"), sig: 3) s `M8b`) --- Production V&V Sweet Spot:* `Tri(2) × 40L` + `48+16` pin shells reaches $#sci(dr-ultra, sig: 3, plus: true) thin "pcm"$ on `Conf1`, $#sci(dt-ultra-f, sig: 2, plus: true) thin "K"$ on Tier 2b fuel peak ($#sci(dt-ultra-ci, sig: 2, plus: true) thin "K"$ on inner clad, $#sci(dt-ultra-na, sig: 2, plus: true) thin "K"$ on Na outlet), `<=` #sci(g4t-tr.at("ultra").at(5), sig: 1)% `PCQM` transient error, and an `M4` beginning-of-cycle breeding ratio within $#sci(calc.abs(float(g4t-dep-br.at("ultra").at(4)) - float(g4t-dep-br.at("extreme").at(4))), sig: 2)$ of `extreme`, at $#sci(ext-m08b-s / suite-m0-m8b-s(g4t-suite.at("ultra")), sig: 2) times$ lower deterministic `M0`--`M8b` wall time ($#sci(ext-suite-s / suite-total-s(g4t-suite.at("ultra")), sig: 2) times$ lower `14`-stage time) than `extreme`.
  - *`extreme` (#sci(suite-total-s(g4t-suite.at("extreme")), sig: 3) s 14-stage suite / #sci(g4t-m8b.at("extreme").at("solver_wall_s"), sig: 3) s `M8b`):* Reference tier of every $Delta$ above (`Tri(2) × 60L` `1,323,360` cells, `200 × 200 × 360` depletion, `4,800`-step BDF-2), still achieving up to $#sci(max-cpu-g4-ratio, sig: 3) times$ speedup over `M2 CPU (extreme)` across shared stages.
])

= High-Capacity Multi-Lane BEPU Scaling (Blackwell G4 & 80 GB A100)

With `94.97 GiB` (`101.97 GB`) GDDR7 VRAM, Colab G4 (`NVIDIA RTX PRO 6000 Blackwell`, `sm_120`) clears two `93`-replica simultaneous two-sided `95/95` Wilks i.i.d. SRS `22`-nuclide `JEFF-3.3` `33G` coupled BEPU workloads at #sci(hero-a-tel.at(14), sig: 4) and #sci(hero-b-tel.at(14), sig: 4) GiB (#sci(hero-a-tel.at(15), sig: 4) and #sci(hero-b-tel.at(15), sig: 4) GB; #sci(str(100.0 * float(hero-a-tel.at(14)) / float(hero-a-tel.at(10))), sig: 3)% and #sci(str(100.0 * float(hero-b-tel.at(14)) / float(hero-b-tel.at(10))), sig: 3)% utilization). Wave 3 compact BSR packing and `odCMFD` work-buffer aliasing compressed peak VRAM from `80.37`--`87.56 GiB` down into an `80 GB` H100-compatible envelope without host swapping, while Wave 4 (direct `CompactSp3` assembly on precomputed `C18` slots, `O(n_states)` `StateScatter` deduplication, `SharedResidentGeom`, double-buffered streaming, and active-lane Picard filtering) accelerated Regime A by `1.95x` (`622.1 -> 319.7 s`, Tier 2b TH `90.5 -> 75.5 s`; refreshed to `299.8 s`, TH `61.3 s` in `v0.2.0` `nuclear_g4_blackwell_v020` `extreme`) and Regime B by `2.12x` (`244.8 -> 115.6 s`; `117.2 s` in `v0.2.0` `extreme`), cutting single-core real `JEFF-3.3` `spx33g_sp3` setup to `60.9 ms` and total solve time to `748.5 ms` (`benchmarks/results_gpu/g4/atg_prod_micro/`, `758.7 ms` in `gpu_core_summary.csv`, @tab:g4-hero-scaling):

- *Concurrent 59-Lane Launch (Regime B):* Packing `59` coupled `Tri(1) × 20L × 33G` replicas (`110,280 × 33G × 2` moments = `429.4M` live SP3 unknowns) into batch 1 and the remaining `34` into batch 2 completes all #hero-b-tel.at(4) replicas in #sci(hero-b-tel.at(18), sig: 4) s (#sci(str(float(hero-b-tel.at(18)) / float(hero-b-tel.at(4))), sig: 3) s/replica; #sci(hero-b-tel.at(19), sig: 4) s neutronics, #sci(hero-b-tel.at(20), sig: 3) s Tier 1 TH, $|Delta k| = #sci(hero-b-par.at(4), sig: 3)$).
- *Full `237,318`-Subchannel Tier 2b BEPU (Regime A):* Scaling up to `Tri(1) × 40L × 33G` (`220,560` SP3 cells/replica across #hero-a-tel.at(6) concurrent lanes $times$ #hero-a-tel.at(7) batches) paired with #hero-a-tel.at(16)-core/chunk GPU Tier 2b wire-wrapped subchannel TH (`237,318` subchannels & `117,493` pins per replica) finishes in #sci(hero-a-tel.at(18), sig: 4) s (#sci(str(float(hero-a-tel.at(18)) / float(hero-a-tel.at(4))), sig: 3) s/replica; #sci(str(float(hero-a-tel.at(18)) / float(jeff33-summary.at(3))), sig: 3)$times$ the Tier 1 `JEFF-3.3` baseline wall time of #sci(jeff33-summary.at(3), sig: 4) s despite resolving every subchannel across all #hero-a-tel.at(4) replicas, with $|Delta k| = #sci(hero-a-par.at(4), sig: 3)$).
- *Live `80 GB` HBM2e Envelope Proof (`NVIDIA A100-SXM4-80GB`, `79.25 GiB` usable):* Running both `93`-replica regimes directly on an `80 GB` A100 (`benchmarks/results_gpu/a100/a100_hero/`) validates the `< 80 GB` envelope live on silicon without host swapping: Regime A peaks at #sci(a100-hero-a-tel.at(14), sig: 4) GiB (#sci(a100-hero-a-tel.at(15), sig: 4) GB, `th_chunk_cores = `#a100-hero-a-tel.at(16)) and Regime B peaks at #sci(a100-hero-b-tel.at(14), sig: 4) GiB (#sci(a100-hero-b-tel.at(15), sig: 4) GB), both with `0/93` failures and Wilks bounds identical to G4 to `0.1 K` (`T_f95 = 3,075.2 K` / `2,994.4 K`). On `1:2`-FP64 Ampere, Regime A's Tier 2b GPU TH runs *`2.29×` faster than G4* (#sci(a100-hero-a-tel.at(20), sig: 4) s vs. #sci(hero-a-tel.at(20), sig: 4) s) despite Colab A100's slower `2.20 GHz` Xeon / `4.4 GB/s` PCIe Gen3 host dominating neutronics wall time.

#figure(
  block[
    #set text(size: 7.3pt)
    #set table(inset: (x: 3.1pt, y: 3.3pt))
    #table(
      columns: (1.35fr, 0.90fr, 0.62fr, 0.92fr, 0.92fr, 0.58fr, 0.72fr),
      align: (left, left, right, right, right, right, right),
      table.header(
        [*Configuration (`93` Replicas, `JEFF-3.3`)*], [*Mesh*], [*Lanes $times$ B*], [*Peak VRAM*], [*Neut. / TH / Total (s)*], [*s/rep*], [*$|Delta k|$ (pcm)*],
      ),
      [`M8c JEFF-3.3` (Tier 1 baseline)],
      [`Tri(1) × 40L × 33G`],
      [`Tier 1`],
      [—],
      [— / — / #sci(jeff33-summary.at(3), sig: 4)],
      [#sci(str(float(jeff33-summary.at(3)) / float(jeff33-summary.at(2))), sig: 3)],
      [—],
      [`G4 Hero Regime A` (`Tier 2b` GPU TH)],
      [`Tri(1) × 40L × 33G`],
      [#hero-a-tel.at(6) $times$ #hero-a-tel.at(7)],
      [#sci(hero-a-tel.at(14), sig: 4) GiB (#sci(hero-a-tel.at(15), sig: 4) GB)],
      [#sci(hero-a-tel.at(19), sig: 4) / #sci(hero-a-tel.at(20), sig: 4) / #sci(hero-a-tel.at(18), sig: 4)],
      [#sci(str(float(hero-a-tel.at(18)) / float(hero-a-tel.at(4))), sig: 3)],
      [#sci(hero-a-par.at(5), sig: 3)],
      [`G4 Hero Regime B` (`59`-Lane Concurrent)],
      [`Tri(1) × 20L × 33G`],
      [#hero-b-tel.at(6) $times$ #hero-b-tel.at(7)],
      [#sci(hero-b-tel.at(14), sig: 4) GiB (#sci(hero-b-tel.at(15), sig: 4) GB)],
      [#sci(hero-b-tel.at(19), sig: 4) / #sci(hero-b-tel.at(20), sig: 3) / #sci(hero-b-tel.at(18), sig: 4)],
      [#sci(str(float(hero-b-tel.at(18)) / float(hero-b-tel.at(4))), sig: 3)],
      [#sci(hero-b-par.at(5), sig: 3)],
      [`A100 Hero Regime A` (`Tier 2b` GPU TH)],
      [`Tri(1) × 40L × 33G`],
      [#a100-hero-a-tel.at(6) $times$ #a100-hero-a-tel.at(7)],
      [#sci(a100-hero-a-tel.at(14), sig: 4) GiB (#sci(a100-hero-a-tel.at(15), sig: 4) GB)],
      [#sci(a100-hero-a-tel.at(19), sig: 4) / #sci(a100-hero-a-tel.at(20), sig: 4) / #sci(a100-hero-a-tel.at(18), sig: 4)],
      [#sci(str(float(a100-hero-a-tel.at(18)) / float(a100-hero-a-tel.at(4))), sig: 3)],
      [#sci(a100-hero-a-par.at(5), sig: 3)],
      [`A100 Hero Regime B` (`59`-Lane Concurrent)],
      [`Tri(1) × 20L × 33G`],
      [#a100-hero-b-tel.at(6) $times$ #a100-hero-b-tel.at(7)],
      [#sci(a100-hero-b-tel.at(14), sig: 4) GiB (#sci(a100-hero-b-tel.at(15), sig: 4) GB)],
      [#sci(a100-hero-b-tel.at(19), sig: 4) / #sci(a100-hero-b-tel.at(20), sig: 3) / #sci(a100-hero-b-tel.at(18), sig: 4)],
      [#sci(str(float(a100-hero-b-tel.at(18)) / float(a100-hero-b-tel.at(4))), sig: 3)],
      [#sci(a100-hero-b-par.at(5), sig: 3)],
    )
  ],
  caption: [High-capacity multi-lane BEPU scaling across `NVIDIA RTX PRO 6000 Blackwell` (`94.97 GiB` GDDR7, `benchmarks/results_gpu/g4/g4_hero/`) and `NVIDIA A100-SXM4-80GB` (`79.25 GiB` HBM2e, `benchmarks/results_gpu/a100/a100_hero/`) vs. the standard-lane G4 `M8c JEFF-3.3` Tier 1 baseline (`N = 93` i.i.d. SRS, `0/93` failed).],
) <tab:g4-hero-scaling>

== Preconditioner Ablation and Nsight Compute (`ncu`) Hardware Counters

Two targeted Blackwell `sm_120` micro-benchmarks (`benchmarks/results_gpu/g4/{precond_ablation,ncu_spmv}/`, `CUDA 13.0`, driver `580.82.07`) validate our mixed-precision preconditioner and bandwidth-bound roofline claims directly on hardware:

#figure(
  block[
    #set text(size: 7.3pt)
    #set table(inset: (x: 3.1pt, y: 3.2pt))
    #table(
      columns: (0.72fr, 0.68fr, 0.80fr, 0.78fr, 0.66fr, 0.76fr, 0.82fr, 0.78fr, 0.72fr),
      align: (left, right, right, right, right, right, right, right, right),
      table.header(
        [*Precond*], [*1G Iters*], [*1G Med (ms)*], [*1G BW (GB/s)*], [*33G Cyc / It*], [*33G Total (s)*], [*33G Fine PCG (s)*], [*VRAM (MiB)*], [*$Delta k$ (pcm)*],
      ),
      ..for i in range(1, precond-rows.len()) {
        let r = precond-rows.at(i)
        (
          raw(r.at(0)),
          sci(r.at(1), sig: 4),
          sci(r.at(2), sig: 4),
          sci(r.at(3), sig: 5),
          [#r.at(4) / #r.at(5)],
          sci(r.at(6), sig: 4),
          sci(r.at(7), sig: 4),
          sci(r.at(9), sig: 5),
          sci(r.at(11), sig: 3),
        )
      },
    )
  ],
  caption: [Block-Jacobi preconditioner ablation (`f32` vs. `f64`, `benchmarks/results_gpu/g4/precond_ablation/precond_ablation.csv`) on `NVIDIA RTX PRO 6000 Blackwell` (`220,560` cells, $k_"eff" = 1.0280096888$ for both): `diag_inv_f32` saves `128.0 MiB` (`-3.8%`) VRAM, `-4.2%` 1G PCG time, and `-2.7%` 33G fine-PCG time with `0.0000 pcm` eigenvalue difference.],
) <tab:g4-precond-ablation>

- *Standalone `33G` BSR `SpMV` (`sp3_bsr2x2_spmv_f64`, `ncu_spmv.csv`):* `1.29 TB/s` hardware DRAM throughput (`81.03%` of `1,597 GB/s` GDDR7 pin peak at `12.46 GHz` DRAM clock) in `39.74 µs`/launch (`ID=1`: `1.26 TB/s` / `78.77%` in `40.93 µs`), vs. only `30.0%` SM compute throughput (`40` regs/thread, `65.3%` achieved occupancy, `70.0%` L1/TEX and `28.7%` L2 hit rates).
- *Fused `SpMV + dot` (`sp3_bsr2x2_spmv_and_dot_f64`, `ncu_spmv.csv`):* `1.21 TB/s` hardware DRAM throughput (`76.04%` of peak) in `42.37 µs` (`ID=3`: `1.20 TB/s` / `75.21%` in `42.85 µs`), `33.3%` SM throughput, `52.7%` L2 hit rate (`61.8%` L2 throughput), `67.8%`--`68.6%` occupancy.
- *Tier 3 Cutout `SpMV` (`sp3_bsr2x2_spmv_dot_alpha_f64`, `ncu_cutout.csv`, median `ID=0..7`):* `dram__bytes.sum = 51.38 MB` vs. `lts__t_bytes.sum = 121.50 MB` (*`2.36×` L2 cache amplification*) per `48.08 µs` launch --- `1,069 GB/s` (`66.9%`) actual GDDR7 pin bandwidth alongside `2,527 GB/s` L2 cache bandwidth, reconciling the sweep-level effective algorithmic bandwidth of `1,591.6 GB/s` (`device_bytes / sweep_ns`, `1.49×` the measured GDDR7 DRAM rate) via Blackwell's `128 MiB` L2 cache reuse rather than raw DRAM pin saturation.

== Release `v0.2.0` Live NVRTC `--fmad=false` Delta, Gate 3 `compute-sanitizer` & Native OxCaml BEPU

To close Gate 3 NVRTC precision hygiene and evaluate the native OxCaml (`--no-njoy`) `JEFF-3.3 v8b` bundle directly on hardware, the reproducible Colab notebook (`Atome_Reproducible_GPU_Campaign.ipynb`) ran the full `v0.2.0` suite on G4 Blackwell (`sm_120`, `campaign_g4_20261227_0042`) and A100 Ampere (`sm_80`, `campaign_a100_20261226_2348`). @tab:v020-fmad-delta reports the measured median kernel times when toggling `DEFAULT_NVRTC_FMAD` from `--fmad=true` to strict non-contracted `--fmad=false` across all six embedded kernel modules (with isolated PTX caches, `220,560 × 33G`).

#let find-micro-med(rows, kname) = {
  let out = "N/A"
  for i in range(1, rows.len()) {
    let r = rows.at(i)
    if r.at(0) == kname {
      out = r.at(5)
    }
  }
  out
}

#figure(
  block[
    #set text(size: 7.4pt)
    #set table(inset: (x: 3.1pt, y: 3.1pt))
    #table(
      columns: (1.05fr, 0.85fr, 0.85fr, 0.68fr, 0.85fr, 0.85fr, 0.68fr),
      align: (left, right, right, right, right, right, right),
      table.header(
        [*Kernel (`220,560 × 33G`)*], [*G4 FMA on (ms)*], [*G4 FMA off (ms)*], [*G4 Δ*], [*A100 FMA on (ms)*], [*A100 FMA off (ms)*], [*A100 Δ*],
      ),
      ..for k in ("spmv_bsr", "spmv_dot", "pcg_1g", "scatter_33g", "spx33g_sp3", "cram16", "th_mox_fluid", "th_mox_tdma", "th_rb_fluid", "th_rb_tdma") {
        let g1 = float(find-micro-med(v020-g4-fmad-true, k))
        let g2 = float(find-micro-med(v020-g4-fmad-false, k))
        let a1 = float(find-micro-med(v020-a100-fmad-true, k))
        let a2 = float(find-micro-med(v020-a100-fmad-false, k))
        let gd = 100.0 * (g2 - g1) / g1
        let ad = 100.0 * (a2 - a1) / a1
        (
          raw(k),
          sci(str(g1), sig: 4),
          sci(str(g2), sig: 4),
          [#if gd >= 0 [+]#calc.round(gd, digits: 1)%],
          sci(str(a1), sig: 4),
          sci(str(a2), sig: 4),
          [#if ad >= 0 [+]#calc.round(ad, digits: 1)%],
        )
      },
    )
  ],
  caption: [Live NVRTC `--fmad=true` vs. strict `--fmad=false` median kernel times on `JEFF-3.3-ECCO33-NATIVE-OXCAML v8b` (`benchmarks/results_gpu/{g4,a100}/v020_fmad_delta/`). On Blackwell `sm_120` (1:64 FP64), disabling FMA contraction adds `+4.1%` to full-core `spx33g_sp3` (`764.48 -> 795.50 ms`, still `<= 1.00 s` PASS at `2,610.2 MiB` VRAM); on Ampere `sm_80` (1:2 FP64), full-core `spx33g_sp3` is invariant (`1,634.94 -> 1,633.73 ms`, `-0.1%`, `2,477.9 MiB`).],
) <tab:v020-fmad-delta>

- *Live GPU Tests & Gate 3 `compute-sanitizer`:* `ATOME_REQUIRE_GPU=1` passes `79/79` live-GPU tests (`73/73` `atome-cuda` incl. `20` emulation + `2` doc, `2/2` `atome-mc-cuda`, `4/4` `atome-continuous-mc` at `0--2 ULP`, `0` skipped) on both G4 (`nuclear_g4_blackwell_v020`) and A100 (`nuclear_g4_v020`). NVIDIA `compute-sanitizer` (`memcheck`, `synccheck`, `initcheck`, `racecheck`) reports `16/16` CLEAN (`0` errors, `0` hazards) on G4 (`sm_120`) and `16/16` CLEAN on A100 (`sm_80`), complementing `12/12` CLEAN on L4 (`sm_89`).
- *`v0.2.0` Oracle Parity & `gpu-kernels-bench` (G4 `sm_120`, `standard` tier):* `cuda-verify-oracle` reports `passed=true` (`spmv = 5.17e-16`, `prec_f32 = 3.41e-8`, `dk_eff = 2.40e-14`, `adj_pcm = 9.79e-9`, `pin_rel = 2.20e-16`, `cram_rel = 4.18e-15`, `cram_atom = 5.21e-15`, `m8a_na_k = 2.09e-11`, `m8a_pin_k = 5.41e-11`, `m8a_bal = 1.75e-15`, `10.58 J`). `gpu-kernels-bench` on the native `v8b` bundle finishes in `5.35 s` (`33G = 0.763 s` at `1,122.6 GB/s`, `CRAM-16 2048z = 0.004 s` at `1.64e-15`, `TH 97,018 pins / 195,468 sc = 0.192 s` at `3.77e-15`, `NVRTC hits = 6/6`).
- *Native OxCaml `v8b` `93`-Replica `220,560 × 33G` BEPU (G4 `standard`, `0/93` failed):* `bepu-bench` (`18` lanes) finishes in #sci(v020-g4-bepu-steady.at(3), sig: 4) s (`~3.7 s/rep` vs. `~14.0 s/rep` on A100, `3.8×`, `k_std = `#sci(v020-g4-bepu-steady.at(5), sig: 4)` pcm`, `T_f,95 = `#sci(v020-g4-bepu-steady.at(7), sig: 4)` K`). `bepu-hero` (`regime_a`, #v020-g4-hero-tel.at(6) lanes × #v020-g4-hero-tel.at(7) batches, Tier 2b GPU TH) completes in #sci(v020-g4-hero-tel.at(18), sig: 4) s (`2.64 s/rep`; neut #sci(v020-g4-hero-tel.at(19), sig: 4) s, TH #sci(v020-g4-hero-tel.at(20), sig: 4) s), peaking at #sci(v020-g4-hero-tel.at(14), sig: 4) GiB (`78.22 GB`) with $|Delta k| = #sci(v020-g4-hero-par.at(4), sig: 3)$ (`0.0036 pcm`), `k_std = 945.2 pcm`, and `T_f,peak` 1-sided `95/95 = 3,069.1 K` (2-sided `[2,688.3, 3,108.9] K`).
- *`atome-mc` Blackwell `sm_120` Kernel & Substrate Verification:* All `6/6` `.cu` kernels (`advance_track`, `collision`, `compact_queue`, `reduce_tallies`, `surface_cross`, `xs_lookup`) compile to `sm_120` and `sm_80` cubins under `--fmad=false --ftz=false --prec-div=true --prec-sqrt=true` with `18`--`50` registers and `0 B` spill stores / `0 B` spill loads. `opgraph` clears `407/407` checks (`40+40` CTA schedules, `100%` mutation kill); `ParticleBank` uses `96 B/neutron`; `push` reaches `87.67 M/s` (`64k`); `compact_into` reaches `414.50 M/s` (`64k`, `0.158 ms`) / `237.72 M/s` (`256k`, `1.103 ms`); `canonical_reduce_f64` reaches `2.64 G/s` (`0.099 ms`, `21.15 GB/s`); and `reduce_tallies (262144x8)` reaches `2.63 G/s` (`0.799 ms`, `21.00 GB/s`).

#figure(
  block[
    #set text(size: 7.1pt)
    #set table(inset: (x: 2.9pt, y: 3.0pt))
    #table(
      columns: (1.35fr, 1.05fr, 1.00fr, 0.72fr, 0.72fr),
      align: (left, left, left, center, center),
      table.header(
        [*Metric / Gate (`v0.2.0`)*], [*G4 Blackwell (`sm_120`)*], [*A100-40GB (`sm_80`)*], [*L4 (`sm_89`)*], [*T4 (`sm_75`)*],
      ),
      [Campaign tag / tier], [`nuclear_g4_blackwell_v020` (`extreme`)], [`nuclear_g4_v020` (`standard`)], [`microbench_v020` (Pass 2)], [_Pending_],
      [`atome-cuda` + MC live tests], [`73/73` + `2/2` + `4/4` PASS], [`73/73` + `2/2` + `4/4` PASS], [`51/51` + MC + Astro PASS], [_Pending_],
      [`compute-sanitizer` (4-tool)], [`16/16` CLEAN (`0` err)], [`16/16` CLEAN (`0` err)], [CLEAN (`nuc`/`mc`/`astro`)], [_Pending_],
      [`spx33g_sp3` micro (`220560x33G`)], [`0.827 s` (`2,610 MiB`)], [`1.763 s` (`2,478 MiB`)], [`2.674 s` (`2,310 MiB`)], [_Pending_],
      [`gpu-kernels-bench` `33G`], [`0.799 s` (`1,180.3 GB/s`)], [`1.763 s` (`650.7 GB/s`)], [`2.699 s` (`1:64` FP64)], [_Pending_],
      [`cuda-verify-oracle` `dk_eff`], [`2.40e-14` (`15.54 J`, PASS)], [`2.40e-14` (`16.73 J`, PASS)], [PASS (`10/10` checks)], [_Pending_],
      [`bepu-hero` Regime A (`93` rep)], [`299.8 s`, `72.96 GiB`, `32` lanes], [`1,753.6 s`, `24.75 GiB`, `10` lanes], [— (`24 GB` VRAM cap)], [_Pending_],
      [`bepu-hero` Regime B (`93` rep)], [`117.2 s`, `61.96 GiB`, `59` lanes], [— (`standard` single-regime)], [— (`24 GB` VRAM cap)], [_Pending_],
      [`pin-cutout-bench` (`ring4-scp`)], [`84.4 s` (`ultra`, `225,390` cells)], [`70.2 s` (`std`, `53,154` cells)], [—], [_Pending_],
      [`atg-bench` `cram_64x64` `s6_tc`], [`1.62×` (`1,193.3 GF/s`, `1.30e-13`)], [— (CPU fallback logged)], [`2.49×` (`478.4 GF/s`)], [_Pending_],
      [`nsight compute` (`ncu`)], [`PASS` (`39` passes `sp3_compact_*`)], [—], [`PASS` (`48/48`, `0` spills)], [_Pending_],
      [`atome-mc` `6/6` cubin spill], [`0 B` stores / `0 B` loads], [`0 B` stores / `0 B` loads], [`0/0 B` (`234/234` all)], [_Pending_],
      [`mc_cuda_bench` `compact_into` (`64k`)], [`414.5 M/s` (`0.158 ms`)], [`113.3 M/s`], [`126.0 M/s` (`0.520 ms`)], [_Pending_],
      [`mc_cuda_bench` `canonical_reduce_f64`], [`2,643.7 M/s` (`0.099 ms`)], [`827.7 M/s` (`0.317 ms`)], [`729.8 M/s` (`0.359 ms`)], [_Pending_],
    )
  ],
  caption: [`v0.2.0` Cross-Architecture Qualification Table comparing live flagship `G4 Blackwell` (`results_gpu/g4/v020_g4_blackwell/`) and `A100-SXM4-40GB` (`results_gpu/a100/v020_a100_40gb/`, top-level `bepu_hero_top_telemetry.csv` for the `10`-lane `24.75 GiB` run) alongside upcoming nuclear-lab entry-tier GPUs (`L4 Ada sm_89`, `Tesla T4 sm_75`). Both executed GPUs pass `79/79` live tests, 4-tool `compute-sanitizer`, and strict `0`-spill MC cubin checks.],
) <tab:v020-cross-gpu>

= Apple M2 CPU Pass 3 Microbenchmark & PMU Baseline <sec:bench-cpu-pass3>

The `v0.2.0` CPU baseline (`benchmarks/results_cpu/apple_m2/`, Apple M2 `8` cores, `24.0 GiB` RAM, `RUSTFLAGS=-C target-cpu=native`) passed all `15/15` CI-gated hardware PMU thresholds (`scripts/check_cpu_pmu_thresholds.py`, `0` breaches). @tab:bench-cpu-pmu renders the live archived PMU counters directly from `cpu_pmu_counters.csv`.

#let m2-pmu = csv("results_cpu/apple_m2/pmu/cpu_pmu_counters.csv")

#figure(
  block[
    #set text(size: 5.5pt)
    #set table(inset: (x: 1.8pt, y: 2.5pt))
    #table(
      columns: (0.58fr, 1.56fr, 0.48fr, 0.62fr, 0.62fr, 0.62fr, 0.54fr, 0.58fr, 0.62fr, 1.28fr),
      align: (left, left, right, right, right, right, right, right, right, center),
      table.header(
        [*Layer*], [*Workload*], [*IPC*], [*L1D Ld*], [*L1D St*], [*L1D Tot*], [*dTLB*], [*Br MPKI*], [*MPMI*], [*TMA U/P/D/Disc %*],
      ),
      ..m2-pmu.slice(1).map(r => (
        raw(r.at(0)),
        raw(r.at(1)),
        raw(r.at(7)),
        raw(r.at(10)),
        raw(r.at(11)),
        raw(r.at(12)),
        raw(r.at(14)),
        raw(r.at(21)),
        raw(r.at(23)),
        raw(r.at(24) + "/" + r.at(25) + "/" + r.at(26) + "/" + r.at(27)),
      )).flatten(),
    )
  ],
  caption: [Locked Apple M2 CPU Pass 3 hardware PMU counters (`benchmarks/results_cpu/apple_m2/pmu/cpu_pmu_counters.csv`, `xctrace`). All `15/15` thresholds pass (`0` breaches); `MPKI` = misses per 1k instructions, `MPMI` = MemSpec flushes per 1M instructions.],
) <tab:bench-cpu-pmu>

#figure(
  block[
    #set text(size: 7.2pt)
    #set table(inset: (x: 3.0pt, y: 2.9pt))
    #table(
      columns: (0.85fr, 1.5fr, 1.05fr, 1.5fr),
      align: (left, left, right, left),
      table.header([*Layer*], [*Headline Kernel*], [*Pass 3 Result*], [*Key Architectural State*]),
      [`atome-core`], [`tdma_solve_batch4`], [`3.13 µs` (`4` sys)], [`5.093 IPC`, `66.7%` TMA Useful, `3.1x/sys`],
      [`atome-ndgen`], [`broadr_point_sigma1_64` / `Pu-241`], [`101.7 µs` (`50.35x`)], [`5.778 IPC`, `69.1%` Useful, `1->8D`: `4.66x`/`4.47x`],
      [`atome-mc`], [`bank_compact_into` (`256k`) / `reduce`], [`285.0 M/s` / `1.84 G/s`], [`dTLB 0.379`, `0.17 MPMI`, `0.9%` Disc],
      [`atome-nuclear`], [`continuous_mc_godiva` (`8T`) / `pcg_fine`], [`10.14M p/s` / `17.93 ms`], [`3.72x` 8T scaling, `1T`: `3.405 IPC`],
      [`atome-astro`], [`kerr_grrt` / `karras` / `lbvh` / `sph`], [`342.1 / 0.38 / 2.89 / 2.35 ms`], [`2.08x` (`0`-ULP) / `4.44x` / `2.36x` / `1.71x`],
    )
  ],
  caption: [Five-layer Apple M2 CPU Pass 3 headline results (`benchmarks/results_cpu/apple_m2/CPU_MICROBENCH_REPORT.md`).],
) <tab:bench-cpu-headline>

= NVIDIA L4 (`sm_89`) Pass 2 GPU Microbenchmark & NCU Counters <sec:bench-l4-pass2>

The complete `v0.2.0` Pass 2 GPU microbenchmark (`benchmarks/results_gpu/l4/microbench_v020/`, driver `580.82.07`, `CUDA 13.0`, `72 W`) audited all `234` kernel entry points across `22` `.cu` files with *zero register spill stores and zero spill loads* (`ptxas_all_kernels.csv`: `234/234` at `0/0 B` spills).

#let l4-ptx = csv("results_gpu/l4/microbench_v020/ptxas_all_kernels.csv")
#let l4-atg = csv("results_gpu/l4/microbench_v020/nuclear/atg_int8_bench.csv")
#let l4-ncu = csv("results_gpu/l4/microbench_v020/ncu/ncu_all_layers_summary.csv")
#let l4-spills = l4-ptx.slice(1).filter(r => r.at(5).trim() != "0" or r.at(6).trim() != "0").len()

#guide-box([Automated `ptxas` Spill & NCU Summary (`benchmarks/results_gpu/l4/microbench_v020/`)], [
  *`ptxas_all_kernels.csv`:* #str(l4-ptx.len() - 1) compiled entry points audited across `22` `.cu` files — *#l4-spills entries with register spills* (`0 B` spill stores / `0 B` spill loads globally). *`ncu_all_layers_summary.csv`:* #str(l4-ncu.len() - 1) Nsight Compute profiled kernels across `nuclear`, `mc`, and `astro` — `0` live spill requests.
])

#figure(
  block[
    #set text(size: 7.0pt)
    #set table(inset: (x: 2.6pt, y: 2.7pt))
    #table(
      columns: (1.05fr, 1.3fr, 0.72fr, 0.72fr, 0.75fr, 0.72fr, 0.78fr),
      align: (left, left, right, right, right, right, right),
      table.header([*Case*], [*Mode*], [*Slices*], [*Med (ms)*], [*GF/s*], [*Speedup*], [*Rel $L_2$*]),
      ..l4-atg.slice(1).map(r => (
        raw(r.at(0)),
        raw(r.at(5)),
        raw(r.at(6)),
        raw(r.at(7)),
        raw(r.at(8)),
        raw(r.at(9) + "x"),
        raw(r.at(10)),
      )).flatten(),
    )
  ],
  caption: [Live `ATG INT8 -> i64 -> FP64` Tensor-Core GEMM benchmark on NVIDIA L4 (`sm_89`, `results_gpu/l4/microbench_v020/nuclear/atg_int8_bench.csv`). All runs are `wraparound_free=true`.],
) <tab:l4-atg-pass2>

#figure(
  block[
    #set text(size: 7.1pt)
    #set table(inset: (x: 2.9pt, y: 2.8pt))
    #table(
      columns: (0.72fr, 1.45fr, 0.78fr, 0.78fr, 0.68fr, 1.15fr),
      align: (left, left, right, right, right, left),
      table.header([*Layer*], [*Kernel (Scale)*], [*P1 (ms)*], [*P2 (ms)*], [*Speedup*], [*Key Change*]),
      [`astro`], [`tde_stream` (`1080p`)], [`17,696.1`], [`386.9`], [*`45.73x`*], [SMEM cache (`3.5 KiB`)],
      [`astro`], [`karras_build` (`n=4096`)], [`2.664`], [`1.022`], [*`2.61x`*], [Fused upper merge],
      [`astro`], [`lbvh_gravity` (`n=16384`)], [`13.586`], [`8.131`], [*`1.67x`*], [Upper AABB SMEM],
      [`astro`], [`sph_coupled` (`n=2048`)], [`7.288`], [`4.442`], [*`1.64x`*], [Reduced reg pressure],
      [`astro`], [`star_wolf_rayet` (`1080p`)], [`790.0`], [`603.0`], [*`1.31x`*], [SMEM scene cache],
      [`astro`], [`snia_w7` (`1080p`)], [`1,113.0`], [`862.8`], [*`1.29x`*], [SMEM scene cache],
      [`nuclear`], [`cram16` (`2048z_16n`)], [`2.569`], [`2.132`], [*`1.20x`*], [`56/288 -> 0/0 B` spill],
      [`nuclear`], [`spmv_bsr` (`220560cells`)], [`0.0501`], [`0.0430`], [*`1.17x`*], [`873.0 GB/s` (L2 amp.)],
      [`nuclear`], [`coarse_bicgstab_1block`], [—], [—], [spill fix], [`72/144 -> 0/0 B` spill],
      [`nuclear`], [`subchannel_axial_march`], [—], [—], [spill fix], [`48/48 -> 0/0 B` spill],
    )
  ],
  caption: [Top Pass 1 $arrow.r$ Pass 2 (`G1`--`G6`) NVIDIA L4 (`sm_89`) improvements (`BEFORE_AFTER_L4_G1_G6.md`).],
) <tab:l4-p1-p2-wins>

#figure(
  block[
    #set text(size: 6.4pt)
    #set table(inset: (x: 2.3pt, y: 2.5pt))
    #table(
      columns: (0.62fr, 1.85fr, 0.72fr, 0.56fr, 0.60fr, 0.62fr, 0.62fr, 0.62fr, 0.54fr, 0.45fr),
      align: (left, left, right, right, right, right, right, right, right, right),
      table.header([*Layer*], [*Kernel (representative)*], [*Dur µs*], [*SM %*], [*DRAM %*], [*L1M %*], [*L2M %*], [*BrEff %*], [*Occ %*], [*Regs*]),
      ..for kname in (
        "sp3_compact_spmv_f64",
        "sp3_compact_spmv_dot_alpha_f64",
        "cram16_batched_ipf_f64",
        "atg_ozaki_gemm_tiled_s8_f64",
        "subchannel_pin_tdma_f64",
        "advance_track_and_tally",
        "collision_ce",
        "xs_lookup",
        "grrt_kerr_step",
        "galaxy_volrt_render_nested",
        "galaxy_sph_density_h",
        "stars_tde_trace",
        "stars_supernova_trace",
        "stars_photosphere_trace",
      ) {
        let hit = l4-ncu.slice(1).find(r => r.at(2) == kname)
        if hit != none {
          (
            raw(hit.at(0)),
            raw(hit.at(2)),
            raw(hit.at(4)),
            raw(hit.at(5)),
            raw(hit.at(6)),
            raw(hit.at(8)),
            raw(hit.at(10)),
            raw(hit.at(11)),
            raw(hit.at(15)),
            raw(hit.at(16)),
          )
        } else {
          ()
        }
      },
    )
  ],
  caption: [Representative Nsight Compute (`ncu`) cache, warp branch-efficiency, and occupancy metrics on NVIDIA L4 (`sm_89`, `results_gpu/l4/microbench_v020/ncu/ncu_all_layers_summary.csv`; all `48/48` kernels report `0` live spills).],
) <tab:l4-ncu-summary>

*Apple M2 CPU vs. NVIDIA L4 (`sm_89`) GPU comparison:* Compute-dense parallel workloads show strong L4 wins over the tuned M2 Pass 3 baseline (`schwarzschild_grrt` `3.7x`, `kerr_slowlight_flare` `4.2x`, `kerr_grmhd_mad` `4.5x`, `kerr_pol_230ghz` `3.7x`, `postproc_bloom_ppm` `2.8x`, `direct_nbody 2048` `2.6x`, `atg dense_128x128 s4_tc` `6.22x` vs. FP64, and `tde_stream` `45.73x` vs. Pass 1 GPU). Conversely, Ada Lovelace's `1:64` FP64 throttling and small-batch kernel-launch overhead explain why small `spx-cmp-het` MC (`10k`--`100k`, `0.09x`--`0.38x`, rising to `0.94x` at `1M` / `2.51M p/s`) and `N=4096` LBVH (`0.5x`) favor CPU until problem sizes cross the GPU occupancy knee.

= Cosmology, Astrophysics & Continuous-Energy MC Validation <sec:bench-astro-mc>

#let astro-cert = csv("results_gpu/l4/astro/cert_summary.csv")
#let schw-a100 = csv("../studies/astro/black_hole/schwarzschild/results/a100_18k_imax/run_meta.csv")
#let vps-spx = csv("results_vps_openmc_spx/summary.csv")

#figure(
  block[
    #set text(size: 7.0pt)
    #set table(inset: (x: 2.7pt, y: 2.7pt))
    #table(
      columns: (1.25fr, 0.72fr, 0.9fr, 0.8fr, 0.85fr, 0.72fr),
      align: (left, center, right, right, right, center),
      table.header([*A100 Schwarzschild Stage*], [*Dims*], [*spp*], [*Wall (s)*], [*Mrays/s*], [*Speedup*]),
      ..schw-a100.slice(1).map(r => (
        raw(r.at(0)),
        raw(r.at(1)),
        raw(r.at(2)),
        raw(r.at(4)),
        raw(r.at(6)),
        raw(r.at(8)),
      )).flatten(),
    )
  ],
  caption: [`NVIDIA A100-SXM4-80GB` (`sm_80`) Schwarzschild GRRT campaign (`studies/astro/black_hole/schwarzschild/results/a100_18k_imax/run_meta.csv`), including `334.33x` `0`-ULP parity speedup and True IMAX `18000x12588` (`58B` rays at `55.07 Mrays/s`).],
) <tab:bench-schw-a100>

#figure(
  block[
    #set text(size: 6.9pt)
    #set table(inset: (x: 2.6pt, y: 2.6pt))
    #table(
      columns: (1.1fr, 0.55fr, 0.65fr, 0.95fr, 0.88fr, 0.68fr, 0.72fr, 0.55fr),
      align: (left, center, center, right, right, right, right, center),
      table.header([*SPX State*], [*Mode*], [*Seeds*], [*Active Hist.*], [*$k_"mean"$*], [*SE (pcm)*], [*Wall (h)*], [*Status*]),
      ..vps-spx.slice(1).map(r => (
        raw(r.at(0)),
        raw(r.at(1)),
        raw(r.at(2) + "/" + r.at(3)),
        raw(r.at(4)),
        raw(r.at(5)),
        raw(r.at(8)),
        raw(r.at(11)),
        raw(r.at(12)),
      )).flatten(),
    )
  ],
  caption: [Completed 9-state VPS `OpenMC 0.15.3` CE reference baseline (`benchmarks/results_vps_openmc_spx/summary.csv`, `48` seeds, `3.02B` active histories, `131.50 h` total).],
) <tab:bench-vps-openmc>

- *`atome-astro` L4 (`sm_89`) 5-stage silicon cert (`results_gpu/l4/astro/cert_summary.csv`):* #str(astro-cert.len() - 1)/#str(astro-cert.len() - 1) stages `PASS` (`10/10` kernels `0 B` spill, `ATOME_REQUIRE_GPU=1`, `4` tools × `3` crates `0` errors, `11/11` literature oracles `PASS`).
- *`atome-continuous-mc` L4 (`sm_89`) 5-stage silicon cert (`results_gpu/l4/mc/cert_summary.csv`):* `6/6` kernels `0 B` spill, 4-tool `compute-sanitizer` `0` errors, `gpu_parity.csv` `max_ulp = 0` / `sort_ulp = 0`, `14/14` Tier 1--3 decks executed (`PASS_TOY_FALLBACK` without staged external `Schema 3.0.0-ce` files), weak scaling up to `2.51M p/s` on `spx-cmp-het` (`1M` histories/batch, Pass 2).

= Live Tier 2b GPU Benchmark Visualizations

#for (slot, label, kv) in (
  ("l4", "Colab L4 (sm_89)", l4-kv),
  ("a100", "Colab A100 Ampere (sm_80)", a100-kv),
  ("g4", "Colab G4 Blackwell (sm_120)", g4-kv),
  ("h100", "Colab H100 Hopper (sm_90)", h100-kv),
) {
  if not is-kv-pending(kv) [
    #figure(
      kind: image,
      grid(
        columns: (1fr, 1fr),
        gutter: 6pt,
        image("results_gpu/" + slot + "/gpu_subchannel_outlet.svg", width: 100%),
        image("results_gpu/" + slot + "/gpu_hot_pin_axial.svg", width: 100%),
      ),
      caption: [Benchmark verification maps on #label (#raw("tier=" + kv.at("precision_tier", default: "standard"))): `546`-subchannel MOX outlet temperature (left) and the axial thermal profile of the cladding-limiting pin named in the chart title, from the GPU `TDMA` over #kv.at("tier2b_th_pins") pins (right; the core-wide peak-fuel pin can be elsewhere).],
    )
  ]
}

#pagebreak(weak: true)
#heading(level: 1, numbering: none, outlined: true)[References]
#block[
  #set text(size: 9pt)
  #set par(justify: false)
  #bibliography("../templates/references.yml", title: none, style: "plos")
]
