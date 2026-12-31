#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Dedicated full-stack NVIDIA GPU microbenchmark suite across all Atome CUDA layers:
#   Stage 0: GPU / driver / clock / repo telemetry
#   Stage 1: Hardened nvcc -cubin -Xptxas=-v 0-spill audit across ALL .cu kernels (nuclear + mc + astro)
#   Stage 2: atome-nuclear GPU microbench (all kernels + precond ablation + optional ATG/NCU/NSYS)
#   Stage 3: atome-mc (mc_cuda_bench) & atome-continuous-mc GPU scaling + tier throughput probe
#   Stage 4: atome-astro GPU microbench (Stars 1080p/4K kernel-only + Black Hole + Galaxy)
#   Stage 5: Unified gpu_microbench_master.csv, CPU<->GPU speedup report, SHA256SUMS, tarball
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
  scripts/run_gpu_microbench_suite.sh [options]

Options:
  --slot <auto|t4|l4|a100|g4|h100>  GPU slot label (default: auto)
  --out-dir <dir>                   Output directory (default: export/gpu_microbench/<slot>_<UTC>)
  --cpu-baseline <csv>              CPU master CSV for speedup ratios (auto-detects apple_m2 baseline)
  --nuclear-iters <N>               Timed CUDA-Event iterations for nuclear microbench (default: 20)
  --astro-iters <N>                 Timed kernel launches for astro microbench (default: 15)
  --astro-warmup <N>                Warmup launches for astro microbench (default: 3)
  --mc-bundle <path>                Optional real Schema 3.0.0-ce bundle.h5 for continuous-mc
  --with-10m                        Include 10M histories/batch in continuous-mc scaling sweep
  --with-atg                        Run atome-sfr-bench atg-bench --backend gpu --fast (Ozaki INT8 vs FP64)
  --with-ncu                        Capture unified 3-layer NCU cache/branch/warp counters
  --only-ncu                        Run ONLY the fast 3-layer NCU counter pass (skip timing stages)
  --with-nsys                       Capture Nsight Systems timeline for nuclear
  --skip-ptx                        Skip Stage 1 ptxas 0-spill audit
  --skip-nuclear                    Skip Stage 2 nuclear GPU microbench
  --skip-precond                    Skip Stage 2 preconditioner ablation
  --skip-mc                         Skip Stage 3 mc_cuda_bench & continuous-mc scaling
  --skip-astro                      Skip Stage 4 astro GPU microbench
  --skip-4k                         Skip 4K Stars microbench in Stage 4
  --no-tar                          Skip final tarball packing
  --dry-run                         Validate paths and print planned commands without GPU
  -h, --help                        Show this help message
EOF
}

SLOT="auto"
OUT_DIR=""
CPU_BASELINE=""
NUCLEAR_ITERS=20
ASTRO_ITERS=15
ASTRO_WARMUP=3
MC_BUNDLE=""
WITH_10M=0
WITH_ATG=0
WITH_NCU=0
ONLY_NCU=0
WITH_NSYS=0
SKIP_PTX=0
SKIP_NUCLEAR=0
SKIP_PRECOND=0
SKIP_MC=0
SKIP_ASTRO=0
SKIP_4K=0
NO_TAR=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --slot) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; SLOT="$2"; shift 2 ;;
    --out-dir) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; OUT_DIR="$2"; shift 2 ;;
    --cpu-baseline) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; CPU_BASELINE="$2"; shift 2 ;;
    --nuclear-iters) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; NUCLEAR_ITERS="$2"; shift 2 ;;
    --astro-iters) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; ASTRO_ITERS="$2"; shift 2 ;;
    --astro-warmup) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; ASTRO_WARMUP="$2"; shift 2 ;;
    --mc-bundle) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; MC_BUNDLE="$2"; shift 2 ;;
    --with-10m) WITH_10M=1; shift ;;
    --with-atg) WITH_ATG=1; shift ;;
    --with-ncu) WITH_NCU=1; shift ;;
    --only-ncu) ONLY_NCU=1; WITH_NCU=1; SKIP_PTX=1; SKIP_NUCLEAR=1; SKIP_MC=1; SKIP_ASTRO=1; shift ;;
    --with-nsys) WITH_NSYS=1; shift ;;
    --skip-ptx) SKIP_PTX=1; shift ;;
    --skip-nuclear) SKIP_NUCLEAR=1; shift ;;
    --skip-precond) SKIP_PRECOND=1; shift ;;
    --skip-mc) SKIP_MC=1; shift ;;
    --skip-astro) SKIP_ASTRO=1; shift ;;
    --skip-4k) SKIP_4K=1; shift ;;
    --no-tar) NO_TAR=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    *) echo "error: unknown flag '$1'" >&2; usage >&2; exit 2 ;;
  esac
done

if [[ -z "${CPU_BASELINE}" && -f "${RESULTS_ROOT}/benchmarks/results_cpu/apple_m2/cpu_microbench_master.csv" ]]; then
  CPU_BASELINE="${RESULTS_ROOT}/benchmarks/results_cpu/apple_m2/cpu_microbench_master.csv"
fi

STAMP="$(date -u +%Y%m%d_%H%M%S)"
SLOT_LABEL="${SLOT}"
SM_ARCH="sm_89"
GPU_NAME="unknown"
VRAM_MIB="0"
DRIVER_VER="unknown"
CLOCKS="unknown"
POWER_LIMIT="unknown"

if [[ "${DRY_RUN}" -eq 0 ]] && command -v nvidia-smi >/dev/null 2>&1; then
  GPU_NAME="$(nvidia-smi --query-gpu=name --format=csv,noheader | head -n 1 || echo unknown)"
  CAP="$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader | head -n 1 || echo 8.9)"
  SM_ARCH="sm_${CAP//./}"
  VRAM_MIB="$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -n 1 || echo 0)"
  DRIVER_VER="$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -n 1 || echo unknown)"
  CLOCKS="$(nvidia-smi --query-gpu=clocks.sm,clocks.mem --format=csv,noheader | head -n 1 || echo unknown)"
  POWER_LIMIT="$(nvidia-smi --query-gpu=power.limit --format=csv,noheader | head -n 1 || echo unknown)"
  if [[ "${SLOT}" == "auto" ]]; then
    SLOT_LABEL="$(atome_resolve_slot_from_cc "${CAP}" || echo "sm_${CAP//./}")"
  fi
fi

if [[ -z "${OUT_DIR}" ]]; then
  OUT_DIR="${RESULTS_ROOT}/export/gpu_microbench/${SLOT_LABEL}_${STAMP}"
fi
OUT_DIR="$(atome_abs_path "${OUT_DIR}")"

MC_COUNTS="10000,100000,1000000"
if [[ "${WITH_10M}" -eq 1 ]]; then
  MC_COUNTS="10000,100000,1000000,10000000"
fi

ASTRO_4K_FLAG=()
if [[ "${SKIP_4K}" -eq 0 ]]; then
  ASTRO_4K_FLAG=(--also-4k)
fi

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "=== DRY RUN: Atome Full GPU Microbenchmark Suite ==="
  echo "slot=${SLOT_LABEL} arch=${SM_ARCH} out_dir=${OUT_DIR}"
  echo "cpu_baseline=${CPU_BASELINE:-none}"
  echo "repos: core=${ATOME_CORE_DIR} mc=${MC_DIR} nuclear=${ATOME_NUCLEAR_DIR} astro=${ATOME_ASTRO_DIR} results=${ATOME_RESULTS_DIR}"
  if [[ "${SKIP_PTX}" -eq 0 ]]; then
    echo "[Stage 1] nvcc -std=c++20 -cubin -Xptxas=-v -arch=${SM_ARCH} --fmad=false --ftz=false --prec-div=true --prec-sqrt=true (nuclear + mc + astro .cu)"
  fi
  if [[ "${SKIP_NUCLEAR}" -eq 0 ]]; then
    echo "[Stage 2] bash ${ATOME_NUCLEAR_DIR}/scripts/gpu_bench ${SLOT} --mode micro --kernels all --iters ${NUCLEAR_ITERS} --label full_gpu_micro"
    if [[ "${SKIP_PRECOND}" -eq 0 ]]; then
      echo "          bash ${ATOME_NUCLEAR_DIR}/scripts/gpu_bench ${SLOT} --mode micro --kernels precond_ablation --iters 10 --label full_gpu_precond"
    fi
    [[ "${WITH_ATG}" -eq 1 ]] && echo "          atome-sfr-bench atg-bench ${OUT_DIR}/nuclear/atg_gpu --backend gpu --fast"
    [[ "${WITH_NCU}" -eq 1 ]] && echo "          bash ${ATOME_NUCLEAR_DIR}/scripts/gpu_bench ${SLOT} --mode counters --kernels spmv,pcg,cram,th --label full_gpu_ncu"
    [[ "${WITH_NSYS}" -eq 1 ]] && echo "          bash ${ATOME_NUCLEAR_DIR}/scripts/gpu_bench ${SLOT} --mode timeline --label full_gpu_nsys"
  fi
  if [[ "${SKIP_MC}" -eq 0 ]]; then
    echo "[Stage 3] cargo bench -p atome-mc-cuda --bench mc_cuda_bench"
    echo "          atome-continuous-mc bench-scaling --deck spx-cmp-het ${MC_BUNDLE:+--bundle ${MC_BUNDLE}} --backend gpu --counts ${MC_COUNTS} --batches 8 --inactive 2 --order both"
    echo "          atome-continuous-mc run on icbep-godiva, spx-cmp-het, fusion-dt-lipb (100k x 8 batches)"
    [[ "${WITH_NCU}" -eq 1 ]] && echo "          ncu --launch-count 30 atome-continuous-mc run --deck spx-cmp-het"
  fi
  if [[ "${SKIP_ASTRO}" -eq 0 ]]; then
    echo "[Stage 4] bash ${ATOME_ASTRO_DIR}/scripts/gpu_microbench.sh --suite all --res 1920x1080 ${ASTRO_4K_FLAG[*]} --warmup ${ASTRO_WARMUP} --iters ${ASTRO_ITERS} --out-dir ${OUT_DIR}/astro"
  fi
  if [[ "${WITH_NCU}" -eq 1 ]]; then
    echo "[Stage 4.5] bash ${SCRIPT_DIR}/run_gpu_ncu_counters.sh --out-dir ${OUT_DIR}/ncu --layers $( [[ "${ONLY_NCU}" -eq 1 ]] && echo all || echo auto )"
  fi
  echo "[Stage 5] Aggregate gpu_microbench_master.csv + GPU_MICROBENCH_REPORT.md + SHA256SUMS + tarball"
  exit 0
fi

export PATH="${HOME}/.cargo/bin:${PATH}"
REQ_TOOLS=(python3 tar)
if [[ "${SKIP_PTX}" -eq 0 || "${SKIP_NUCLEAR}" -eq 0 || "${SKIP_MC}" -eq 0 || "${SKIP_ASTRO}" -eq 0 || "${ONLY_NCU}" -eq 1 ]]; then
  REQ_TOOLS+=(nvidia-smi)
fi
if [[ "${SKIP_PTX}" -eq 0 ]]; then
  REQ_TOOLS+=(nvcc)
fi
if [[ "${SKIP_NUCLEAR}" -eq 0 || "${SKIP_MC}" -eq 0 || "${SKIP_ASTRO}" -eq 0 || "${ONLY_NCU}" -eq 1 ]]; then
  REQ_TOOLS+=(cargo)
fi
for tool in "${REQ_TOOLS[@]}"; do
  if ! command -v "${tool}" >/dev/null 2>&1; then
    echo "error: required tool '${tool}' not found in PATH" >&2
    exit 1
  fi
done
atome_export_ubuntu_hdf5_fallback || true

mkdir -p "${OUT_DIR}/nuclear" "${OUT_DIR}/mc" "${OUT_DIR}/astro" "${OUT_DIR}/logs"

# - Stage 0: GPU & Environment Telemetry - #
if [[ "${SKIP_PTX}" -eq 0 || "${SKIP_NUCLEAR}" -eq 0 || "${SKIP_MC}" -eq 0 || "${SKIP_ASTRO}" -eq 0 || ! -f "${OUT_DIR}/env.txt" ]]; then
{
  echo "timestamp_utc=${STAMP}"
  echo "gpu=${GPU_NAME}"
  echo "arch=${SM_ARCH}"
  echo "slot=${SLOT_LABEL}"
  echo "vram_mib=${VRAM_MIB}"
  echo "driver=${DRIVER_VER}"
  echo "clocks=${CLOCKS}"
  echo "power_limit=${POWER_LIMIT}"
  echo "nvcc=$(command -v nvcc >/dev/null 2>&1 && nvcc --version | tail -n 1 || echo unknown)"
  echo "rustc=$(command -v rustc >/dev/null 2>&1 && rustc --version || echo unknown)"
  for entry in \
    "atome-core:${ATOME_CORE_DIR}" \
    "atome-mc:${MC_DIR}" \
    "atome-nuclear:${ATOME_NUCLEAR_DIR}" \
    "atome-astro:${ATOME_ASTRO_DIR}" \
    "atome-results:${ATOME_RESULTS_DIR}"; do
    rname="${entry%%:*}"
    rpath="${entry#*:}"
    if [[ -d "${rpath}/.git" ]]; then
      rbr="$(git -C "${rpath}" rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
      rsha="$(git -C "${rpath}" rev-parse --short HEAD 2>/dev/null || echo unknown)"
      echo "repo_${rname//-/_}=${rbr}@${rsha}"
    fi
  done
} > "${OUT_DIR}/env.txt"
fi

# - Stage 1: Hardened ptxas Audit Across All Atome CUDA Kernels - #
if [[ "${SKIP_PTX}" -eq 0 ]]; then
  atome_log_info "[Stage 1/5] Hardened nvcc -cubin -Xptxas=-v (${SM_ARCH}, strict 0-spill)"
  PTX_TMP="$(mktemp -d)"
  PTX_LOG="${OUT_DIR}/ptxas_raw.log"
  : > "${PTX_LOG}"
  for cu in \
    "${ATOME_NUCLEAR_DIR}"/crates/atome-cuda/kernels/*.cu \
    "${ATOME_NUCLEAR_DIR}"/crates/atome-continuous-mc/kernels/*.cu \
    "${MC_DIR}"/crates/atome-mc-cuda/kernels/*.cu \
    "${ATOME_ASTRO_DIR}"/crates/atome-astro-*/kernels/*.cu; do
    [[ -f "${cu}" ]] || continue
    inc_flags=(-I "${ATOME_NUCLEAR_DIR}/crates/atome-cuda/kernels" -I "${MC_DIR}/crates/atome-mc-cuda/kernels")
    echo "--- nvcc ${cu} ---" | tee -a "${PTX_LOG}"
    nvcc -std=c++20 -cubin -Xptxas=-v -arch="${SM_ARCH}" \
      --fmad=false --ftz=false --prec-div=true --prec-sqrt=true \
      "${inc_flags[@]}" \
      "${cu}" -o "${PTX_TMP}/$(basename "${cu%.cu}").cubin" 2>&1 | tee -a "${PTX_LOG}"
  done
  rm -rf "${PTX_TMP}"
  python3 - "${PTX_LOG}" "${OUT_DIR}/ptxas_all_kernels.csv" <<'PY'
import csv, re, sys
from pathlib import Path

log_text = Path(sys.argv[1]).read_text()
out_csv = Path(sys.argv[2])
cur_path = ""
cur_file = ""
cur_fn = ""
rows = []
strict_spills = []
nuclear_warn_spills = []
for line in log_text.splitlines():
    m_f = re.match(r"^--- nvcc (.+) ---$", line)
    if m_f:
        cur_path = m_f.group(1)
        cur_file = Path(cur_path).name
        cur_fn = ""
        continue
    m_fn = re.search(r"Compiling entry function '([^']+)'", line)
    if m_fn:
        cur_fn = m_fn.group(1)
        continue
    m_fp = re.search(r"Function properties for (\S+)", line)
    if m_fp:
        cur_fn = m_fp.group(1)
        continue
    m_sp = re.search(r"(\d+) bytes stack frame, (\d+) bytes spill stores, (\d+) bytes spill loads", line)
    if m_sp:
        stack_b, ss, sl = int(m_sp.group(1)), int(m_sp.group(2)), int(m_sp.group(3))
        rows.append([cur_file, cur_fn, "", "0", stack_b, ss, sl])
        if ss > 0 or sl > 0:
            if "/crates/atome-cuda/kernels/" in cur_path:
                nuclear_warn_spills.append((cur_file, cur_fn, ss, sl))
            else:
                strict_spills.append((cur_file, cur_fn, ss, sl))
        continue
    m_reg = re.search(r"Used (\d+) registers(?:,\s*(\d+) bytes smem)?", line)
    if m_reg and rows and rows[-1][1] == cur_fn and rows[-1][2] == "":
        rows[-1][2] = int(m_reg.group(1))
        m_sm = re.search(r"(\d+) bytes smem", line)
        rows[-1][3] = int(m_sm.group(1)) if m_sm else 0

with out_csv.open("w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["file", "entry", "regs", "smem_bytes", "stack_bytes", "spill_stores", "spill_loads"])
    w.writerows(rows)

if strict_spills:
    print(f"PTXAS_SPILL_CHECK=FAIL (strict: {strict_spills})", file=sys.stderr)
    sys.exit(1)
if nuclear_warn_spills:
    print(
        f"PTXAS_SPILL_CHECK=PASS_WITH_NUCLEAR_SPILL_WARN ({len(rows)} functions; "
        f"0 B spill in mc/astro; atome-cuda spills to optimize: {nuclear_warn_spills})"
    )
else:
    print(f"PTXAS_SPILL_CHECK=PASS ({len(rows)} functions, 0 bytes spill)")
PY
fi

# - Stage 2: atome-nuclear GPU Microbench - #
if [[ "${SKIP_NUCLEAR}" -eq 0 ]]; then
  atome_log_info "[Stage 2/5] Running atome-nuclear GPU microbench (--kernels all --iters ${NUCLEAR_ITERS})"
  bash "${ATOME_NUCLEAR_DIR}/scripts/gpu_bench" "${SLOT}" \
    --mode micro --kernels all --iters "${NUCLEAR_ITERS}" --label full_gpu_micro \
    2>&1 | tee "${OUT_DIR}/logs/stage2_nuclear_micro.log"
  if [[ -d "${ATOME_NUCLEAR_DIR}/export/gpu_bench/${SLOT_LABEL}/full_gpu_micro" ]]; then
    cp -r "${ATOME_NUCLEAR_DIR}/export/gpu_bench/${SLOT_LABEL}/full_gpu_micro/." "${OUT_DIR}/nuclear/"
  fi

  if [[ "${SKIP_PRECOND}" -eq 0 ]]; then
    atome_log_info "[Stage 2b/5] Preconditioner ablation (--kernels precond_ablation)"
    bash "${ATOME_NUCLEAR_DIR}/scripts/gpu_bench" "${SLOT}" \
      --mode micro --kernels precond_ablation --iters 10 --label full_gpu_precond \
      2>&1 | tee "${OUT_DIR}/logs/stage2_nuclear_precond.log"
    if [[ -d "${ATOME_NUCLEAR_DIR}/export/gpu_bench/${SLOT_LABEL}/full_gpu_precond" ]]; then
      mkdir -p "${OUT_DIR}/nuclear/precond"
      cp -r "${ATOME_NUCLEAR_DIR}/export/gpu_bench/${SLOT_LABEL}/full_gpu_precond/." "${OUT_DIR}/nuclear/precond/"
    fi
  fi

  if [[ "${WITH_ATG}" -eq 1 ]]; then
    atome_log_info "[Stage 2c/5] ATG 5-insight GPU benchmark (Ozaki INT8 vs FP64)"
    (cd "${ATOME_RESULTS_DIR}" && cargo build --release -p atome-sfr-bench --no-default-features --features cuda)
    SFR_BIN="${CARGO_TARGET_DIR:-${ATOME_RESULTS_DIR}/target}/release/atome-sfr-bench"
    "${SFR_BIN}" atg-bench "${OUT_DIR}/nuclear/atg_gpu" \
      --backend gpu --fast 2>&1 | tee "${OUT_DIR}/logs/stage2_atg_gpu.log"
  fi

  if [[ "${WITH_NSYS}" -eq 1 ]] && command -v nsys >/dev/null 2>&1; then
    atome_log_info "[Stage 2e/5] Nsight Systems timeline"
    if bash "${ATOME_NUCLEAR_DIR}/scripts/gpu_bench" "${SLOT}" \
      --mode timeline --iters 3 --label full_gpu_nsys \
      2>&1 | tee "${OUT_DIR}/logs/stage2_nuclear_nsys.log"; then
      if [[ -d "${ATOME_NUCLEAR_DIR}/export/gpu_bench/${SLOT_LABEL}/full_gpu_nsys" ]]; then
        mkdir -p "${OUT_DIR}/nuclear/nsys"
        cp -r "${ATOME_NUCLEAR_DIR}/export/gpu_bench/${SLOT_LABEL}/full_gpu_nsys/." "${OUT_DIR}/nuclear/nsys/"
      fi
    else
      atome_log_warn "[Stage 2e/5] Nsight Systems skipped/failed"
    fi
  fi
fi

# - Stage 3: atome-mc & atome-continuous-mc GPU Microbench - #
if [[ "${SKIP_MC}" -eq 0 ]]; then
  atome_log_info "[Stage 3a/5] Running atome-mc-cuda substrate bench (mc_cuda_bench)"
  (cd "${MC_DIR}" && cargo bench -p atome-mc-cuda --bench mc_cuda_bench) \
    2>&1 | tee "${OUT_DIR}/mc/mc_cuda_bench.log"

  atome_log_info "[Stage 3b/5] Building & running atome-continuous-mc GPU scaling sweep"
  (cd "${ATOME_NUCLEAR_DIR}" && cargo build -p atome-continuous-mc --features cuda --release --locked)
  MC_BIN="${CARGO_TARGET_DIR:-${ATOME_NUCLEAR_DIR}/target}/release/atome-continuous-mc"
  BUNDLE_ARGS=()
  if [[ -n "${MC_BUNDLE}" ]]; then
    BUNDLE_ARGS=(--bundle "${MC_BUNDLE}")
  fi

  rm -f "${OUT_DIR}/mc/mc_gpu_scaling.csv"
  "${MC_BIN}" bench-scaling --deck spx-cmp-het ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"} \
    --backend gpu --counts "${MC_COUNTS}" --batches 8 --inactive 2 --seed 42 --order both \
    --out-csv "${OUT_DIR}/mc/mc_gpu_scaling.csv" \
    2>&1 | tee "${OUT_DIR}/logs/stage3_mc_scaling.log"

  atome_log_info "[Stage 3c/5] Cross-tier GPU throughput probe (icbep-godiva, spx-cmp-het, fusion-dt-lipb)"
  rm -f "${OUT_DIR}/mc/mc_gpu_tiers.csv"
  for deck in icbep-godiva spx-cmp-het fusion-dt-lipb; do
    "${MC_BIN}" run --deck "${deck}" --backend gpu \
      --histories 100000 --batches 8 --inactive 2 --seed 42 \
      --physics ce --order energy --out-csv "${OUT_DIR}/mc/mc_gpu_tiers.csv" \
      2>&1 | tee "${OUT_DIR}/logs/stage3_mc_${deck}.log"
  done
fi

# - Stage 4: atome-astro GPU Microbench - #
if [[ "${SKIP_ASTRO}" -eq 0 ]]; then
  atome_log_info "[Stage 4/5] Running atome-astro GPU microbench (Stars + BH + Galaxy)"
  bash "${ATOME_ASTRO_DIR}/scripts/gpu_microbench.sh" \
    --suite all --res 1920x1080 ${ASTRO_4K_FLAG[@]+"${ASTRO_4K_FLAG[@]}"} \
    --warmup "${ASTRO_WARMUP}" --iters "${ASTRO_ITERS}" \
    --out-dir "${OUT_DIR}/astro" \
    2>&1 | tee "${OUT_DIR}/logs/stage4_astro_microbench.log"
fi

# - Stage 4.5: Unified 3-Layer Targeted NCU Hardware Counter Pass - #
if [[ "${WITH_NCU}" -eq 1 ]]; then
  NCU_LAYERS="all"
  if [[ "${ONLY_NCU}" -eq 0 ]]; then
    _nl=()
    [[ "${SKIP_NUCLEAR}" -eq 0 ]] && _nl+=("nuclear")
    [[ "${SKIP_MC}" -eq 0 ]] && _nl+=("mc")
    [[ "${SKIP_ASTRO}" -eq 0 ]] && _nl+=("astro")
    if [[ "${#_nl[@]}" -gt 0 ]]; then
      NCU_LAYERS="$(IFS=,; echo "${_nl[*]}")"
    fi
  fi
  atome_log_info "[Stage 4.5/5] Running unified 3-layer NCU counter profiler (layers=${NCU_LAYERS})"
  NCU_ARGS=(--out-dir "${OUT_DIR}/ncu" --layers "${NCU_LAYERS}")
  [[ -n "${MC_BUNDLE}" ]] && NCU_ARGS+=(--mc-bundle "${MC_BUNDLE}")
  bash "${SCRIPT_DIR}/run_gpu_ncu_counters.sh" "${NCU_ARGS[@]}" \
    2>&1 | tee "${OUT_DIR}/logs/stage4_5_ncu_all_layers.log" || true
fi

# - Stage 5: Aggregate Master CSV, CPU<->GPU Speedup Report, SHA256SUMS & Tarball - #
atome_log_info "[Stage 5/5] Aggregating GPU master CSV & CPU<->GPU speedup report"
python3 - "${OUT_DIR}" "${CPU_BASELINE}" <<'PY'
import csv, sys
from pathlib import Path

out = Path(sys.argv[1])
cpu_path = Path(sys.argv[2]) if sys.argv[2] else None
env = {}
if (out / "env.txt").exists():
    for line in (out / "env.txt").read_text().splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            env[k] = v

cpu_lookup = {}
if cpu_path and cpu_path.exists():
    for r in csv.DictReader(cpu_path.open()):
        cpu_lookup[(r["layer"], r["kernel"], r["scale"])] = r
        cpu_lookup.setdefault((r["layer"], r["kernel"]), r)

rows = []
md = [
    "# Atome Ecosystem — Full GPU Microbenchmark Report",
    "",
    f"- **GPU:** `{env.get('gpu', 'unknown')}` (`{env.get('arch', 'unknown')}`, `{env.get('vram_mib', '?')} MiB` VRAM, driver `{env.get('driver', '?')}`)",
    f"- **Clocks / Power:** `{env.get('clocks', '?')}` | `{env.get('power_limit', '?')}`",
    f"- **CPU Baseline:** `{cpu_path}`" if (cpu_path and cpu_path.exists()) else "- **CPU Baseline:** _(none)_",
    "",
]

ptx_csv = out / "ptxas_all_kernels.csv"
if ptx_csv.exists():
    md += ["## 1. `ptxas` All-Kernel Register & Spill Audit", "",
           "| File | Entry | Regs | SMEM (B) | Stack (B) | Spill S/L |",
           "| :--- | :--- | ---: | ---: | ---: | :---: |"]
    for r in csv.DictReader(ptx_csv.open()):
        if not r["regs"]:
            continue
        md.append(f"| `{r['file']}` | `{r['entry']}` | {r['regs']} | {r['smem_bytes']} | {r['stack_bytes']} | {r['spill_stores']}/{r['spill_loads']} |")
    md.append("")

nuc_csv = out / "nuclear" / "gpu_micro_bench.csv"
if nuc_csv.exists():
    md += ["## 2. `atome-nuclear` CUDA Microbenchmark (`gpu_micro_bench.csv`)", "",
           "| Kernel | Scale | Min (ms) | Median (ms) | P95 (ms) | BW (GB/s) | Eff (%) | VRAM (MiB) | Gate |",
           "| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: |"]
    for r in csv.DictReader(nuc_csv.open()):
        rows.append(["nuclear", "gpu_micro", r["kernel"], r["scale"], r["median_ms"], r["bw_gbps"], "GB/s", f"eff={r['bw_eff_pct']}% gate={r['gate_status']}"])
        md.append(f"| `{r['kernel']}` | `{r['scale']}` | {float(r['min_ms']):.3f} | {float(r['median_ms']):.3f} | {float(r['p95_ms']):.3f} | {float(r['bw_gbps']):.2f} | {float(r['bw_eff_pct']):.1f} | {float(r['vram_mib']):.1f} | **{r['gate_status']}** |")
    md.append("")

atg_gpu_sum = out / "nuclear" / "atg_gpu" / "atg_vs_wave4_summary.csv"
if atg_gpu_sum.exists():
    md += ["### 2b. ATG 5-Insight GPU Summary (`atg_vs_wave4_summary.csv`)", "",
           "| Insight | Metric | Wave 4 Baseline | ATG Result | Verdict |",
           "| :--- | :--- | :--- | :--- | :---: |"]
    for r in csv.DictReader(atg_gpu_sum.open()):
        def _esc(s):
            return (s or "").replace("|", " · ").strip()
        md.append(f"| `{_esc(r.get('insight',''))}` | {_esc(r.get('metric',''))} | {_esc(r.get('wave4_baseline',''))} | {_esc(r.get('atg_result',''))} | **{_esc(r.get('verdict',''))}** |")
    md.append("")

mc_csv = out / "mc" / "mc_gpu_scaling.csv"
if mc_csv.exists():
    md += ["## 3. `atome-continuous-mc` GPU Weak Scaling & Sort Ablation", "",
           "| Order | Histories/batch | Active h | Rate (p/s) | Wall (s) | Speedup vs CPU |",
           "| :--- | ---: | ---: | ---: | ---: | :---: |"]
    for r in csv.DictReader(mc_csv.open()):
        order = r.get("order", "")
        n = r.get("histories_per_batch", r.get("histories", r.get("n", "")))
        act = r.get("active_histories", "")
        rate = float(r.get("active_p_per_s", r.get("rate_p_s", r.get("rate", "0"))) or 0.0)
        wall = float(r.get("wall_s", r.get("wall", "0")) or 0.0)
        base = (
            cpu_lookup.get(("nuclear", f"icbep-godiva_{order}", f"n={n}"))
            or cpu_lookup.get(("nuclear", f"icbep-godiva_{order}", "n=200000"))
        )
        spd = f"{rate / float(base['throughput']):.2f}x" if base and float(base.get("throughput", 0) or 0) > 0 else "—"
        rows.append(["mc", "continuous_mc_gpu", f"spx-cmp-het_{order}", f"n={n}", f"{wall*1e3:.2f}", f"{rate:.1f}", "p/s", f"active={act} vs_cpu={spd}"])
        md.append(f"| `{order}` | {n} | {act} | {rate:.1f} | {wall:.4f} | {spd} |")
    md.append("")

for label, csv_p, layer_k in [
    ("4a. `atome-astro` Stars (1080p Kernel-Only)", out / "astro" / "stars_gpu_microbench.csv", "stars_gpu"),
    ("4b. `atome-astro` Stars (4K Kernel-Only)", out / "astro" / "stars_4k" / "stars_gpu_microbench.csv", "stars_gpu_4k"),
]:
    if not csv_p.exists():
        continue
    md += [f"## {label}", "",
           "| Workload | Dims | Min (ms) | Median (ms) | P95 (ms) | mrays/s | D2H (ms) | Est 18K (s) |",
           "| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for r in csv.DictReader(csv_p.open()):
        dims = f"{r['width']}x{r['height']}"
        rows.append(["astro", layer_k, r["name"], dims, r["median_ms"], r["thr_mrays_s"], "mrays/s", f"d2h={r['d2h_ms']}ms est18k={r['est_18k_s']}s"])
        md.append(f"| `{r['name']}` | {dims} | {float(r['min_ms']):.3f} | {float(r['median_ms']):.3f} | {float(r['p95_ms']):.3f} | {float(r['thr_mrays_s']):.4f} | {float(r['d2h_ms']):.3f} | {float(r['est_18k_s']):.2f} |")
    md.append("")

bh_csv = out / "astro" / "bench_blackhole.csv"
if bh_csv.exists():
    md += ["## 4c. `atome-astro` Black Hole GPU Suite", "",
           "| Benchmark | Backend | Dims | Wall (ms) | Throughput | Speedup vs CPU |",
           "| :--- | :---: | :---: | ---: | ---: | :---: |"]
    for r in csv.DictReader(bh_csv.open()):
        dims = f"{r['width']}x{r['height']}"
        base = cpu_lookup.get(("astro", r["name"], dims))
        spd = f"{float(r['throughput']) / float(base['throughput']):.1f}x" if base and float(base.get("throughput", 0) or 0) > 0 else "—"
        rows.append(["astro", "bh_gpu", r["name"], dims, r["wall_ms"], r["throughput"], r["unit"], f"vs_cpu={spd}"])
        md.append(f"| `{r['name']}` | {r['backend']} | {dims} | {float(r['wall_ms']):.2f} | {float(r['throughput']):.4f} {r['unit']} | {spd} |")
    md.append("")

gal_csv = out / "astro" / "bench_galaxy.csv"
if gal_csv.exists():
    md += ["## 4d. `atome-astro` Galaxy GPU Suite", "",
           "| Benchmark | Backend | N | ms/step | Throughput | Speedup vs CPU |",
           "| :--- | :---: | ---: | ---: | ---: | :---: |"]
    for r in csv.DictReader(gal_csv.open()):
        sc = f"n={r['particles']}"
        base = cpu_lookup.get(("astro", r["name"], sc))
        spd = f"{float(r['throughput']) / float(base['throughput']):.1f}x" if base and float(base.get("throughput", 0) or 0) > 0 else "—"
        rows.append(["astro", "galaxy_gpu", r["name"], sc, r["ms_per_step"], r["throughput"], r["unit"], f"vs_cpu={spd}"])
        md.append(f"| `{r['name']}` | {r['backend']} | {r['particles']} | {float(r['ms_per_step']):.2f} | {float(r['throughput']):.3f} {r['unit']} | {spd} |")
    md.append("")

# - Section 5: NCU Hardware Counters (L1/L2 Cache Misses & Warp Branch Divergence) - #
import io, statistics

def _parse_float(s):
    if s is None:
        return None
    t = str(s).strip().replace(",", "").replace("%", "")
    if not t or t.lower() in ("n/a", "nan", "inf", "-inf"):
        return None
    try:
        return float(t)
    except ValueError:
        return None

def _med_fmt(vals, fmt="{:.2f}"):
    nums = [v for v in vals if v is not None]
    return fmt.format(statistics.median(nums)) if nums else "—"

ncu_unified_csv = out / "ncu" / "ncu_all_layers_summary.csv"
ncu_nuc_csv = out / "nuclear" / "ncu" / "ncu_counters.csv"
ncu_mc_csv = out / "mc" / "ncu_mc_roofline.csv"
if ncu_unified_csv.exists():
    md += [
        "## 5. GPU Hardware Counters (NCU: All 3 Layers — L1/L2 Cache Misses & Warp Branch Divergence)",
        "",
        "| Layer | Target | Kernel | Launches | Dur (µs) | SM % | DRAM % | L1 Miss % | L2 Miss % | Branch Eff % | Div Br | Active Thr/Warp | Not-Pred-Off | Occ % | Regs | Spills |",
        "| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    def _df(r, k):
        v = (r.get(k) or "").strip()
        return v if v else "—"
    for r in csv.DictReader(ncu_unified_csv.open(encoding="utf-8", errors="replace")):
        md.append(
            f"| `{r['layer']}` | `{r['target']}` | `{r['kernel']}` | {r['launches']} | "
            f"{_df(r,'duration_us')} | {_df(r,'sm_pct')} | {_df(r,'dram_pct')} | "
            f"{_df(r,'l1_miss_pct')} | {_df(r,'l2_miss_pct')} | {_df(r,'branch_eff_pct')} | "
            f"{_df(r,'avg_div_branches')} | {_df(r,'active_threads_per_warp')} | "
            f"{_df(r,'not_pred_off_per_warp')} | {_df(r,'achieved_occ_pct')} | "
            f"{_df(r,'regs_per_thread')} | {_df(r,'spill_requests')} |"
        )
    md.append("")
elif ncu_nuc_csv.exists() or ncu_mc_csv.exists():
    md += ["## 5. GPU Hardware Counters (NCU: L1/L2 Cache Misses & Warp Branch Divergence)", ""]

if not ncu_unified_csv.exists() and ncu_nuc_csv.exists():
    by_k = {}
    with ncu_nuc_csv.open(encoding="utf-8", errors="replace") as fh:
        csv_lines = [ln for ln in fh if not ln.startswith("==PROF==") and not ln.startswith("==WARNING==")]
    reader = csv.DictReader(io.StringIO("".join(csv_lines)))
    for r in reader:
        k = (r.get("Kernel Name") or "").strip()
        m = (r.get("Metric Name") or "").strip()
        if not k or not m:
            continue
        rec = by_k.setdefault(k, {"ids": set(), "metrics": {}})
        rec["ids"].add((r.get("ID") or "").strip())
        val = _parse_float(r.get("Metric Value"))
        if val is not None:
            rec["metrics"].setdefault(m, []).append(val)
    if by_k:
        sum_path = ncu_nuc_csv.parent / "ncu_cache_branch_summary.csv"
        sum_rows = []
        md += [
            "### 5a. Nuclear NCU Cache & Branch Summary (`nuclear/ncu/ncu_counters.csv`)",
            "",
            "| Kernel | Launches | Duration (µs) | DRAM (%) | L1/TEX Hit (%) | L1/TEX Miss (%) | L2 Hit (%) | L2 Miss (%) | Branch Eff (%) | Avg Div Branches | Active Thr/Warp | Occ (%) / Warps | Regs | Spill Req |",
            "| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: | ---: | ---: |",
        ]
        for k in sorted(by_k):
            rec = by_k[k]
            mt = rec["metrics"]
            launches = len(rec["ids"])
            dur_s = _med_fmt(mt.get("Duration", []))
            dram_s = _med_fmt(mt.get("DRAM Throughput", []))
            l1_hit_vals = mt.get("L1/TEX Hit Rate", [])
            l1_hit_m = statistics.median(l1_hit_vals) if l1_hit_vals else None
            l1_hit_s = f"{l1_hit_m:.2f}" if l1_hit_m is not None else "—"
            l1_miss_s = f"{max(0.0, 100.0 - l1_hit_m):.2f}" if l1_hit_m is not None else "—"
            l2_hit_vals = mt.get("L2 Hit Rate", [])
            l2_hit_m = statistics.median(l2_hit_vals) if l2_hit_vals else None
            l2_hit_s = f"{l2_hit_m:.2f}" if l2_hit_m is not None else "—"
            l2_miss_s = f"{max(0.0, 100.0 - l2_hit_m):.2f}" if l2_hit_m is not None else "—"
            br_eff_s = _med_fmt(mt.get("Branch Efficiency", []))
            div_br_s = _med_fmt(mt.get("Avg. Divergent Branches", []))
            act_thr_s = _med_fmt(mt.get("Avg. Active Threads Per Warp", []))
            if mt.get("Achieved Occupancy"):
                occ_s = f"{statistics.median(mt['Achieved Occupancy']):.2f}%"
            elif mt.get("Achieved Active Warps Per SM"):
                occ_s = f"{statistics.median(mt['Achieved Active Warps Per SM']):.1f}w"
            else:
                occ_s = "—"
            regs_s = _med_fmt(mt.get("Registers Per Thread", []), "{:.0f}")
            spill_s = _med_fmt(mt.get("Local Memory Spilling Requests", []), "{:.0f}")
            sum_rows.append([k, launches, dur_s, dram_s, l1_hit_s, l1_miss_s, l2_hit_s, l2_miss_s, br_eff_s, div_br_s, act_thr_s, occ_s, regs_s, spill_s])
            md.append(f"| `{k}` | {launches} | {dur_s} | {dram_s} | {l1_hit_s} | {l1_miss_s} | {l2_hit_s} | {l2_miss_s} | {br_eff_s} | {div_br_s} | {act_thr_s} | {occ_s} | {regs_s} | {spill_s} |")
        with sum_path.open("w", newline="") as sf:
            sw = csv.writer(sf)
            sw.writerow(["kernel", "launches", "duration_us", "dram_pct", "l1_hit_pct", "l1_miss_pct", "l2_hit_pct", "l2_miss_pct", "branch_eff_pct", "avg_div_branches", "active_threads_per_warp", "occupancy", "regs_per_thread", "spill_requests"])
            sw.writerows(sum_rows)
        md.append("")

if not ncu_unified_csv.exists() and ncu_mc_csv.exists():
    raw_lines = ncu_mc_csv.read_text(encoding="utf-8", errors="replace").splitlines()
    hdr_idx = None
    for idx, ln in enumerate(raw_lines):
        if '"Kernel Name"' in ln or ln.startswith("ID,") or ln.startswith('"ID",'):
            hdr_idx = idx
            break
    if hdr_idx is not None:
        # Skip optional units row right after header on `ncu --page raw --csv`
        data_lines = [raw_lines[hdr_idx]]
        for ln in raw_lines[hdr_idx + 1:]:
            if ln.startswith("==PROF==") or ln.startswith("==WARNING==") or not ln.strip():
                continue
            if ln.startswith('"","","","",""') or ln.startswith(",,,,"):
                continue
            data_lines.append(ln)
        mc_k = {}
        reader = csv.DictReader(io.StringIO("\n".join(data_lines)))
        cols = reader.fieldnames or []
        def _find_col(*substrs):
            for c in cols:
                cl = c.lower()
                if all(s in cl for s in substrs):
                    return c
            return None
        c_dur = _find_col("duration")
        c_dram = _find_col("dram", "throughput") or _find_col("memory", "throughput")
        c_l1 = _find_col("l1", "hit") or _find_col("l1", "throughput")
        c_l2 = _find_col("l2", "hit") or _find_col("l2", "throughput")
        c_occ = _find_col("warps_active", "pct_of_peak") or _find_col("warps_active", "per_cycle") or _find_col("occupancy")
        c_br = _find_col("branch") or _find_col("not predicated") or _find_col("uniform")
        for r in reader:
            k = (r.get("Kernel Name") or "").strip()
            if not k:
                continue
            rec = mc_k.setdefault(k, {"n": 0, "dur": [], "dram": [], "l1": [], "l2": [], "occ": [], "br": []})
            rec["n"] += 1
            if c_dur: rec["dur"].append(_parse_float(r.get(c_dur)))
            if c_dram: rec["dram"].append(_parse_float(r.get(c_dram)))
            if c_l1: rec["l1"].append(_parse_float(r.get(c_l1)))
            if c_l2: rec["l2"].append(_parse_float(r.get(c_l2)))
            if c_occ: rec["occ"].append(_parse_float(r.get(c_occ)))
            if c_br: rec["br"].append(_parse_float(r.get(c_br)))
        if mc_k:
            md += [
                "### 5b. Continuous-MC NCU Roofline (`mc/ncu_mc_roofline.csv`)",
                "",
                "| Kernel | Launches | Duration | DRAM/Mem | L1 | L2 | Occ | Branch/Pred |",
                "| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
            ]
            for k in sorted(mc_k):
                rec = mc_k[k]
                md.append(f"| `{k}` | {rec['n']} | {_med_fmt(rec['dur'])} | {_med_fmt(rec['dram'])} | {_med_fmt(rec['l1'])} | {_med_fmt(rec['l2'])} | {_med_fmt(rec['occ'])} | {_med_fmt(rec['br'])} |")
            md.append("")
    else:
        md += ["### 5b. Continuous-MC NCU Roofline (`mc/ncu_mc_roofline.csv`)", "", "_(ncu skipped or no CSV header captured — inspect `mc/ncu_mc_roofline.csv`)_", ""]

with (out / "gpu_microbench_master.csv").open("w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["layer", "suite", "kernel", "scale", "median_ms", "throughput", "unit", "detail"])
    w.writerows(rows)

(out / "GPU_MICROBENCH_REPORT.md").write_text("\n".join(md) + "\n")
print(f"Wrote {len(rows)} master GPU rows -> {out / 'gpu_microbench_master.csv'}")
PY

(
  cd "${OUT_DIR}"
  find . -type f ! -name 'SHA256SUMS' | sort | while IFS= read -r rel; do
    printf '%s  %s\n' "$(atome_sha256_file "${rel}")" "${rel}"
  done > SHA256SUMS
)

if [[ "${NO_TAR}" -eq 0 ]]; then
  TAR_OUT="${RESULTS_ROOT}/export/atome_gpu_microbench_${SLOT_LABEL}_${STAMP}.tar.gz"
  mkdir -p "$(dirname "${TAR_OUT}")"
  COPYFILE_DISABLE=1 tar -czf "${TAR_OUT}" -C "$(dirname "${OUT_DIR}")" "$(basename "${OUT_DIR}")"
  if [[ -d "/content/drive/MyDrive/atome/results" ]]; then
    cp "${TAR_OUT}" "/content/drive/MyDrive/atome/results/$(basename "${TAR_OUT}")"
    atome_log_info "Archived tarball to Google Drive: /content/drive/MyDrive/atome/results/$(basename "${TAR_OUT}")"
  fi
  atome_log_info "GPU microbench tarball ready: ${TAR_OUT}"
fi

cat "${OUT_DIR}/GPU_MICROBENCH_REPORT.md"
