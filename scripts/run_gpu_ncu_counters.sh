#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Fast targeted 3-layer NVIDIA Nsight Compute (ncu) hardware counter profiler:
#   - L1/TEX & L2 cache hit/miss %, DRAM & SM throughput %
#   - Warp branch efficiency %, avg divergent branches, active / non-predicated-off threads/warp
#   - Achieved occupancy %, registers/thread, local-memory spill requests
# Covers Nuclear (spmv, pcg, cram, th, pin+atg), Continuous-MC (100k), and Astro (stars, bh, galaxy).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
atome_enable_err_trap

RESULTS_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
atome_resolve_repos "${RESULTS_ROOT}"
MC_DIR="${ATOME_MC_DIR:-${ATOME_ORG_DIR}/atome-mc}"

usage() {
  cat <<'EOF'
Usage:
  scripts/run_gpu_ncu_counters.sh [options]

Options:
  --out-dir <dir>      Output directory (default: export/gpu_ncu/<slot>_<UTC>)
  --layers <list>      all (default) | nuclear | mc | astro | comma-separated subset
  --mc-bundle <path>   Optional Schema 3.0.0-ce bundle.h5 for continuous-mc
  --skip-build         Reuse existing release --features cuda binaries
  --dry-run            Validate paths and print planned ncu commands without GPU
  -h, --help           Show this help message
EOF
}

OUT_DIR=""
LAYERS="all"
MC_BUNDLE=""
SKIP_BUILD=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --out-dir) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; OUT_DIR="$2"; shift 2 ;;
    --layers) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; LAYERS="$2"; shift 2 ;;
    --mc-bundle) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; MC_BUNDLE="$2"; shift 2 ;;
    --skip-build) SKIP_BUILD=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    *) echo "error: unknown flag '$1'" >&2; usage >&2; exit 2 ;;
  esac
done

export PATH="${HOME}/.cargo/bin:${PATH}"
atome_export_ubuntu_hdf5_fallback || true

STAMP="$(date -u +%Y%m%d_%H%M%S)"
SLOT_LABEL="gpu"
if [[ "${DRY_RUN}" -eq 0 ]] && command -v nvidia-smi >/dev/null 2>&1; then
  CAP="$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader | head -n 1 || echo 8.9)"
  SLOT_LABEL="$(atome_resolve_slot_from_cc "${CAP}" || echo "sm_${CAP//./}")"
fi
if [[ -z "${OUT_DIR}" ]]; then
  OUT_DIR="${RESULTS_ROOT}/export/gpu_ncu/${SLOT_LABEL}_${STAMP}"
fi
OUT_DIR="$(atome_abs_path "${OUT_DIR}")"

WANT_NUCLEAR=0
WANT_MC=0
WANT_ASTRO=0
IFS=',' read -r -a _layer_arr <<< "${LAYERS}"
for raw in "${_layer_arr[@]}"; do
  tok="$(printf '%s' "${raw}" | tr '[:upper:]' '[:lower:]' | tr -d ' ')"
  case "${tok}" in
    all) WANT_NUCLEAR=1; WANT_MC=1; WANT_ASTRO=1 ;;
    nuclear) WANT_NUCLEAR=1 ;;
    mc) WANT_MC=1 ;;
    astro) WANT_ASTRO=1 ;;
    "") ;;
    *) echo "error: unknown layer '${tok}' (expected all|nuclear|mc|astro)" >&2; exit 2 ;;
  esac
done

TARGET_RELEASE="${CARGO_TARGET_DIR:-${ATOME_RESULTS_DIR}/target}/release"
SFR_BIN="${TARGET_RELEASE}/atome-sfr-bench"
MC_BIN="${CARGO_TARGET_DIR:-${ATOME_NUCLEAR_DIR}/target}/release/atome-continuous-mc"
ASTRO_TARGET="${CARGO_TARGET_DIR:-${ATOME_ASTRO_DIR}/target}/release"
PTX_CACHE_ARGS=()
if [[ -n "${ATOME_PTX_CACHE_DIR:-}" ]]; then
  PTX_CACHE_ARGS=(--ptx-cache "${ATOME_PTX_CACHE_DIR}")
fi
BUNDLE_ARGS=()
if [[ -n "${MC_BUNDLE}" ]]; then
  BUNDLE_ARGS=(--bundle "${MC_BUNDLE}")
fi

# Dynamically probe NCU sections matching our cache/branch/warp/occupancy schema.
NCU_SEC_ARGS=()
if command -v ncu >/dev/null 2>&1; then
  AVAILABLE_SECS="$(ncu --list-sections 2>/dev/null || true)"
  for sec in SpeedOfLight MemoryWorkloadAnalysis SourceCounters WarpStateStats Occupancy LaunchStats; do
    if printf '%s\n' "${AVAILABLE_SECS}" | grep -qw "${sec}"; then
      NCU_SEC_ARGS+=(--section "${sec}")
    fi
  done
fi
if [[ "${#NCU_SEC_ARGS[@]}" -eq 0 ]]; then
  NCU_SEC_ARGS=(--set full)
fi

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "=== DRY RUN: 3-Layer Targeted GPU NCU Hardware Counter Profiler ==="
  echo "out_dir=${OUT_DIR} layers=${LAYERS} skip_build=${SKIP_BUILD}"
  echo "ncu_sections=${NCU_SEC_ARGS[*]}"
  if [[ "${WANT_NUCLEAR}" -eq 1 ]]; then
    echo "  [nuclear/spmv]    ncu_nuclear_spmv.csv     -k regex:sp3_compact_(spmv|extract_diag) --launch-count 6"
    echo "  [nuclear/pcg]     ncu_nuclear_pcg.csv      -k regex:sp3_(pcg_|compact_pcg_|group_scatter) --launch-skip 2 --launch-count 10"
    echo "  [nuclear/cram]    ncu_nuclear_cram.csv     -k regex:cram16_ --launch-count 2"
    echo "  [nuclear/th]      ncu_nuclear_th.csv       -k regex:subchannel_(axial_march|pin_tdma) --launch-count 4"
    echo "  [nuclear/pin_atg] ncu_nuclear_pin_atg.csv  -k regex:(sp3_reconstruct_pins|atg_) --launch-count 8"
  fi
  if [[ "${WANT_MC}" -eq 1 ]]; then
    echo "  [mc/spx100k]      ncu_mc_spx100k.csv       --launch-skip 10 --launch-count 24 (100k histories)"
  fi
  if [[ "${WANT_ASTRO}" -eq 1 ]]; then
    echo "  [astro/stars]     ncu_astro_stars.csv      -k regex:stars_ --launch-count 7 (512x288)"
    echo "  [astro/bh]        ncu_astro_bh.csv         -k regex:(grrt_|postproc_) --launch-skip 1 --launch-count 12 (256x144 kerr)"
    echo "  [astro/galaxy_lbvh]    ncu_astro_galaxy_lbvh.csv    -k regex:galaxy_(tree_|lbvh_) --launch-count 16 (16k spiral+sph)"
    echo "  [astro/galaxy_compute] ncu_astro_galaxy_compute.csv -k regex:galaxy_(sph_|volrt_) --launch-count 12 (16k spiral+sph+volrt)"
  fi
  echo "[aggregate] ${OUT_DIR}/ncu_all_layers_summary.csv + ${OUT_DIR}/NCU_CACHE_BRANCH_REPORT.md"
  exit 0
fi

if ! command -v ncu >/dev/null 2>&1; then
  atome_log_warn "Nsight Compute 'ncu' not found on PATH; skipping 3-layer NCU capture."
  exit 0
fi
if ! command -v python3 >/dev/null 2>&1; then
  echo "error: python3 not found on PATH" >&2
  exit 1
fi

mkdir -p "${OUT_DIR}"
TMP_WL="$(mktemp -d)"
trap 'rm -rf "${TMP_WL}"' EXIT

# Build missing release --features cuda binaries (unless --skip-build).
if [[ "${SKIP_BUILD}" -eq 0 ]]; then
  if [[ "${WANT_NUCLEAR}" -eq 1 ]]; then
    if [[ ! -x "${SFR_BIN}" ]]; then
      atome_log_info "Building release --features cuda atome-sfr-bench"
      make -C "${ATOME_RESULTS_DIR}" release-cuda
    fi
    if [[ ! -f "${ATOME_RESULTS_DIR}/superphenix/core_map/superphenix_919.json" ]]; then
      make -C "${ATOME_RESULTS_DIR}" core-map "CLI_FEATURES=--no-default-features --features cuda"
    fi
  fi
  if [[ "${WANT_MC}" -eq 1 && ! -x "${MC_BIN}" ]]; then
    atome_log_info "Building release --features cuda atome-continuous-mc"
    (cd "${ATOME_NUCLEAR_DIR}" && cargo build -p atome-continuous-mc --features cuda --release --locked)
  fi
  if [[ "${WANT_ASTRO}" -eq 1 ]]; then
    if [[ ! -x "${ASTRO_TARGET}/atome-stars" || ! -x "${ASTRO_TARGET}/atome-astro" || ! -x "${ASTRO_TARGET}/atome-galaxy" ]]; then
      atome_log_info "Building release --features cuda atome-astro binaries"
      (cd "${ATOME_ASTRO_DIR}" && cargo build --release --features cuda -p atome-astro-rt -p atome-astro-galaxy -p atome-astro-stars)
    fi
  fi
fi

# Run one targeted NCU capture non-fatally so virtualized GPU permission quirks never abort remaining layers.
run_ncu_target() {
  local label="$1"
  local out_csv="$2"
  shift 2
  local -a ncu_flags=()
  while [[ $# -gt 0 && "$1" != "--" ]]; do
    ncu_flags+=("$1")
    shift
  done
  shift  # consume '--'
  atome_log_info "[ncu] Capturing ${label} -> $(basename "${out_csv}")"
  if ncu "${NCU_SEC_ARGS[@]}" --csv --page details --target-processes all \
    "${ncu_flags[@]}" -- "$@" > "${out_csv}" 2> "${out_csv%.csv}.stderr"; then
    cat "${out_csv%.csv}.stderr" >&2 || true
    rm -f "${out_csv%.csv}.stderr"
  else
    atome_log_warn "[ncu] ${label} returned non-zero (check ${out_csv%.csv}.stderr)"
    tail -n 10 "${out_csv%.csv}.stderr" >&2 || true
  fi
}

# - Nuclear Layer (5 targeted groups) - #
if [[ "${WANT_NUCLEAR}" -eq 1 ]]; then
  if [[ -x "${SFR_BIN}" ]]; then
    run_ncu_target "nuclear/spmv" "${OUT_DIR}/ncu_nuclear_spmv.csv" \
      -k "regex:sp3_compact_(spmv|extract_diag)" --launch-count 6 -- \
      "${SFR_BIN}" profile-gpu "${TMP_WL}/n_spmv" --kernels spmv,spmv_dot --iters 1 --warmup 0 ${PTX_CACHE_ARGS[@]+"${PTX_CACHE_ARGS[@]}"}

    run_ncu_target "nuclear/pcg" "${OUT_DIR}/ncu_nuclear_pcg.csv" \
      -k "regex:sp3_(pcg_|compact_pcg_|group_scatter)" --launch-skip 2 --launch-count 10 -- \
      "${SFR_BIN}" profile-gpu "${TMP_WL}/n_pcg" --kernels pcg,scatter --iters 1 --warmup 0 ${PTX_CACHE_ARGS[@]+"${PTX_CACHE_ARGS[@]}"}

    run_ncu_target "nuclear/cram" "${OUT_DIR}/ncu_nuclear_cram.csv" \
      -k "regex:cram16_" --launch-count 2 -- \
      "${SFR_BIN}" profile-gpu "${TMP_WL}/n_cram" --kernels cram --iters 1 --warmup 0 ${PTX_CACHE_ARGS[@]+"${PTX_CACHE_ARGS[@]}"}

    run_ncu_target "nuclear/th" "${OUT_DIR}/ncu_nuclear_th.csv" \
      -k "regex:subchannel_(axial_march|pin_tdma)" --launch-count 4 -- \
      "${SFR_BIN}" profile-gpu "${TMP_WL}/n_th" --kernels th --iters 1 --warmup 0 ${PTX_CACHE_ARGS[@]+"${PTX_CACHE_ARGS[@]}"}

    run_ncu_target "nuclear/pin_atg" "${OUT_DIR}/ncu_nuclear_pin_atg.csv" \
      -k "regex:(sp3_reconstruct_pins|atg_)" --launch-count 8 -- \
      "${SFR_BIN}" profile-gpu "${TMP_WL}/n_atg" --kernels pin_recon,atg_int8 --iters 1 --warmup 0 ${PTX_CACHE_ARGS[@]+"${PTX_CACHE_ARGS[@]}"}
  else
    atome_log_warn "Missing ${SFR_BIN}; skipping nuclear NCU captures"
  fi
fi

# - Continuous-MC Layer (100k histories) - #
if [[ "${WANT_MC}" -eq 1 ]]; then
  if [[ -x "${MC_BIN}" ]]; then
    run_ncu_target "mc/spx_cmp_het_100k" "${OUT_DIR}/ncu_mc_spx100k.csv" \
      --launch-skip 10 --launch-count 24 -- \
      "${MC_BIN}" run --deck spx-cmp-het ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"} \
      --backend gpu --histories 100000 --batches 1 --inactive 0 --seed 42 --physics ce --order auto
  else
    atome_log_warn "Missing ${MC_BIN}; skipping MC NCU capture"
  fi
fi

# - Astro Layer (Stars 512p, BH Kerr, Galaxy LBVH+VolRT) - #
if [[ "${WANT_ASTRO}" -eq 1 ]]; then
  if [[ -x "${ASTRO_TARGET}/atome-stars" ]]; then
    run_ncu_target "astro/stars_512p" "${OUT_DIR}/ncu_astro_stars.csv" \
      -k "regex:stars_" --launch-count 7 -- \
      "${ASTRO_TARGET}/atome-stars" --mode microbench --gpu --width 512 --height 288 --warmup 0 --iters 1 --out-dir "${TMP_WL}/a_stars"
  else
    atome_log_warn "Missing ${ASTRO_TARGET}/atome-stars; skipping Stars NCU capture"
  fi

  if [[ -x "${ASTRO_TARGET}/atome-astro" ]]; then
    run_ncu_target "astro/bh_kerr" "${OUT_DIR}/ncu_astro_bh.csv" \
      -k "regex:(grrt_|postproc_)" --launch-skip 1 --launch-count 12 -- \
      "${ASTRO_TARGET}/atome-astro" --mode kerr --gpu --width 256 --height 144 --spp 1 --max-steps 256 --bloom --out-dir "${TMP_WL}/a_bh"
  else
    atome_log_warn "Missing ${ASTRO_TARGET}/atome-astro; skipping BH NCU capture"
  fi

  if [[ -x "${ASTRO_TARGET}/atome-galaxy" ]]; then
    run_ncu_target "astro/galaxy_lbvh" "${OUT_DIR}/ncu_astro_galaxy_lbvh.csv" \
      -k "regex:galaxy_(tree_|lbvh_)" --launch-count 16 -- \
      "${ASTRO_TARGET}/atome-galaxy" --mode spiral --solver sph --gpu --particles 16384 --steps 1 --width 320 --height 180 --out-dir "${TMP_WL}/a_gal_lbvh"
    run_ncu_target "astro/galaxy_compute" "${OUT_DIR}/ncu_astro_galaxy_compute.csv" \
      -k "regex:galaxy_(sph_|volrt_)" --launch-count 12 -- \
      "${ASTRO_TARGET}/atome-galaxy" --mode spiral --solver sph --gpu --particles 16384 --steps 1 --width 320 --height 180 --volrt --volrt-preset tiny --out-dir "${TMP_WL}/a_gal_cmp"
  else
    atome_log_warn "Missing ${ASTRO_TARGET}/atome-galaxy; skipping Galaxy NCU capture"
  fi
fi

# - Aggregate All Details CSVs into Unified Summary CSV + Markdown Report - #
python3 - "${OUT_DIR}" <<'PY'
import csv, io, statistics, sys
from pathlib import Path

out_dir = Path(sys.argv[1])
summary_csv = out_dir / "ncu_all_layers_summary.csv"
report_md = out_dir / "NCU_CACHE_BRANCH_REPORT.md"

def parse_num(s):
    if s is None:
        return None
    t = str(s).strip().replace(",", "").replace("%", "")
    if not t or t.lower() in ("n/a", "nan", "inf", "-inf"):
        return None
    try:
        return float(t)
    except ValueError:
        return None

def dur_to_us(val, unit):
    if val is None:
        return None
    u = (unit or "").strip().lower()
    if u in ("ns", "nsecond", "nseconds"):
        return val / 1000.0
    if u in ("ms", "msecond", "mseconds"):
        return val * 1000.0
    if u in ("s", "second", "seconds"):
        return val * 1_000_000.0
    return val

def infer_layer_target(stem):
    parts = stem.split("_", 2)
    if len(parts) >= 3 and parts[0] == "ncu":
        return parts[1], parts[2]
    if len(parts) == 2 and parts[0] == "ncu":
        return parts[1], "all"
    return "gpu", stem

def med_or_none(vals):
    clean = [v for v in vals if v is not None]
    return statistics.median(clean) if clean else None

def fmt_f(v, nd=2):
    return "" if v is None else f"{v:.{nd}f}"

def disp_f(v, nd=2, suffix=""):
    return "—" if v is None else f"{v:.{nd}f}{suffix}"

all_rows = []
for csv_path in sorted(out_dir.glob("ncu_*.csv")):
    if csv_path.name == summary_csv.name:
        continue
    layer, target = infer_layer_target(csv_path.stem)
    lines = csv_path.read_text(encoding="utf-8", errors="replace").splitlines()
    hdr_idx = None
    for idx, ln in enumerate(lines):
        if '"Kernel Name"' in ln or ln.startswith('"ID",') or ln.startswith("ID,"):
            hdr_idx = idx
            break
    if hdr_idx is None:
        continue
    data_lines = [ln for ln in lines[hdr_idx:] if ln.strip() and not ln.startswith("==PROF==") and not ln.startswith("==WARNING==")]
    by_k = {}
    for r in csv.DictReader(io.StringIO("\n".join(data_lines))):
        k = (r.get("Kernel Name") or "").strip()
        m = (r.get("Metric Name") or "").strip()
        if not k or not m:
            continue
        rec = by_k.setdefault(k, {"ids": set(), "metrics": {}})
        rec["ids"].add((r.get("ID") or "").strip())
        val = parse_num(r.get("Metric Value"))
        if val is not None:
            if m == "Duration":
                val = dur_to_us(val, r.get("Metric Unit"))
            rec["metrics"].setdefault(m, []).append(val)
    for k in sorted(by_k):
        rec = by_k[k]
        mt = rec["metrics"]
        dur_us = med_or_none(mt.get("Duration", []))
        sm_pct = med_or_none(mt.get("Compute (SM) Throughput", []))
        dram_pct = med_or_none(mt.get("DRAM Throughput", []))
        l1_hit = med_or_none(mt.get("L1/TEX Hit Rate", []))
        l1_miss = (max(0.0, 100.0 - l1_hit) if l1_hit is not None else None)
        l2_hit = med_or_none(mt.get("L2 Hit Rate", []))
        l2_miss = (max(0.0, 100.0 - l2_hit) if l2_hit is not None else None)
        br_eff = med_or_none(mt.get("Branch Efficiency", []))
        div_br = med_or_none(mt.get("Avg. Divergent Branches", []))
        act_thr = med_or_none(mt.get("Avg. Active Threads Per Warp", []))
        not_pred = med_or_none(mt.get("Avg. Not Predicated Off Threads Per Warp", []))
        occ = med_or_none(mt.get("Achieved Occupancy", []))
        regs = med_or_none(mt.get("Registers Per Thread", []))
        spills = med_or_none(mt.get("Local Memory Spilling Requests", []))
        all_rows.append({
            "layer": layer,
            "target": target,
            "kernel": k,
            "launches": len(rec["ids"]),
            "duration_us": dur_us,
            "sm_pct": sm_pct,
            "dram_pct": dram_pct,
            "l1_hit_pct": l1_hit,
            "l1_miss_pct": l1_miss,
            "l2_hit_pct": l2_hit,
            "l2_miss_pct": l2_miss,
            "branch_eff_pct": br_eff,
            "avg_div_branches": div_br,
            "active_threads_per_warp": act_thr,
            "not_pred_off_per_warp": not_pred,
            "achieved_occ_pct": occ,
            "regs_per_thread": regs,
            "spill_requests": spills,
        })

cols = [
    "layer", "target", "kernel", "launches", "duration_us", "sm_pct", "dram_pct",
    "l1_hit_pct", "l1_miss_pct", "l2_hit_pct", "l2_miss_pct",
    "branch_eff_pct", "avg_div_branches", "active_threads_per_warp",
    "not_pred_off_per_warp", "achieved_occ_pct", "regs_per_thread", "spill_requests",
]
with summary_csv.open("w", newline="") as f:
    w = csv.writer(f)
    w.writerow(cols)
    for r in all_rows:
        w.writerow([
            r["layer"], r["target"], r["kernel"], r["launches"],
            fmt_f(r["duration_us"]), fmt_f(r["sm_pct"]), fmt_f(r["dram_pct"]),
            fmt_f(r["l1_hit_pct"]), fmt_f(r["l1_miss_pct"]),
            fmt_f(r["l2_hit_pct"]), fmt_f(r["l2_miss_pct"]),
            fmt_f(r["branch_eff_pct"]), fmt_f(r["avg_div_branches"]),
            fmt_f(r["active_threads_per_warp"]), fmt_f(r["not_pred_off_per_warp"]),
            fmt_f(r["achieved_occ_pct"]), fmt_f(r["regs_per_thread"], 0),
            fmt_f(r["spill_requests"], 0),
        ])

md = [
    "# Atome 3-Layer GPU NCU Hardware Counter Report",
    "",
    "| Layer | Target | Kernel | Launches | Dur (µs) | SM % | DRAM % | L1 Miss % | L2 Miss % | Branch Eff % | Div Br | Active Thr/Warp | Not-Pred-Off | Occ % | Regs | Spills |",
    "| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
]
for r in all_rows:
    md.append(
        f"| `{r['layer']}` | `{r['target']}` | `{r['kernel']}` | {r['launches']} | "
        f"{disp_f(r['duration_us'])} | {disp_f(r['sm_pct'])} | {disp_f(r['dram_pct'])} | "
        f"{disp_f(r['l1_miss_pct'])} | {disp_f(r['l2_miss_pct'])} | {disp_f(r['branch_eff_pct'])} | "
        f"{disp_f(r['avg_div_branches'])} | {disp_f(r['active_threads_per_warp'])} | "
        f"{disp_f(r['not_pred_off_per_warp'])} | {disp_f(r['achieved_occ_pct'])} | "
        f"{disp_f(r['regs_per_thread'], 0)} | {disp_f(r['spill_requests'], 0)} |"
    )
if not all_rows:
    md.append("| _none_ | — | _(no NCU details rows captured)_ | 0 | — | — | — | — | — | — | — | — | — | — | — | — |")
md.append("")

# Top highlights (cache misses & warp divergence)
l1_worst = sorted([r for r in all_rows if r["l1_miss_pct"] is not None], key=lambda r: r["l1_miss_pct"], reverse=True)[:5]
br_worst = sorted([r for r in all_rows if r["branch_eff_pct"] is not None], key=lambda r: r["branch_eff_pct"])[:5]
if l1_worst or br_worst:
    md += ["## Highlights", ""]
    if l1_worst:
        md.append("- **Highest L1/TEX miss %:** " + ", ".join(f"`{r['kernel']}` ({r['l1_miss_pct']:.1f}%)" for r in l1_worst))
    if br_worst:
        md.append("- **Lowest warp branch efficiency %:** " + ", ".join(f"`{r['kernel']}` ({r['branch_eff_pct']:.1f}%, {disp_f(r['avg_div_branches'], 1)} div)" for r in br_worst))
    md.append("")

report_md.write_text("\n".join(md) + "\n")
print(f"Wrote {len(all_rows)} NCU kernel rows -> {summary_csv}")
print(report_md.read_text())
PY
