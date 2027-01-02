#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Combined turnkey NVIDIA GPU validation runner for Phase 2.3 (atome-astro),
# Phase 3 (atome-continuous-mc), and Phase 4 (atome-nuclear Paper 1 NCU CSV
# closure + live-GPU re-check).
#
# Usage (Colab A100 / L4 / G4):
#   bash atome-results/scripts/colab_phase2_phase4_gpu_validate.sh [options]
#
# Stages:
#   Part 1 (Phase 4):   Export CSV counters from archived ncu_counters.ncu-rep
#                       (auto-discovered on Drive or via --ncu-rep), or recapture
#                       with `gpu_bench --mode counters --kernels spmv`.
#   Part 2 (Phase 4):   Re-verify atome-nuclear live-GPU parity tests
#                       (ATOME_REQUIRE_GPU=1), atome-th h_conv_scale tests,
#                       4-tool compute-sanitizer, and full atome-cuda GPU
#                       microbench (gpu_bench --mode micro --kernels all).
#   Part 3 (Phase 3):   Run atome-nuclear/scripts/mc_gpu_cert.sh (5-stage cert:
#                       6/6 nvcc 0-spill, live parity + parity-gpu, 4-tool
#                       sanitizer, Tier 1-3 decks, mc_cuda_bench, scaling &
#                       energy-sort ablation).
#   Part 4 (Phase 2.3): Run atome-astro/scripts/gpu_silicon_cert.sh (5-stage cert:
#                       10/10 nvcc 0-spill, live-GPU parity, 4-tool sanitizer,
#                       11/11 oracles, gpu_microbench.sh).
#   Pack:               Writes COMBINED_GPU_SCORECARD.md + SHA256SUMS + tarball.

set -euo pipefail

DRY_RUN=0
SKIP_4K=0
SKIP_SANITIZE=0
SKIP_MICRO=0
SKIP_ASTRO=0
SKIP_MC=0
SKIP_NUCLEAR=0
RERUN_NCU=0
WITH_10M=0
NO_TAR=0
APPEND_SCORECARD=0
NCU_REP=""
MC_BUNDLE=""
MC_OPENMC_XS=""
SLOT="auto"
OUT_DIR=""

usage() {
  cat <<'EOF'
Usage: scripts/colab_phase2_phase4_gpu_validate.sh [options]

Options:
  --slot <auto|t4|l4|a100|g4|h100>  GPU slot label (default: auto)
  --out-dir <dir>                   Output directory (default: export/phase2_phase4_gpu/<slot>_<UTC>)
  --ncu-rep <path>                  Existing ncu_counters.ncu-rep for Paper 1 CSV export
  --rerun-ncu                       Force fresh NCU spmv capture even if .ncu-rep exists
  --mc-bundle <path>                Prebuilt Schema 3.0.0-ce bundle.h5 for Phase 3 MC cert
  --mc-openmc-xs <dir>              OpenMC HDF5 dir converted for Phase 3 MC cert
  --with-10m                        Include 10M histories/batch in Phase 3 scaling sweep
  --skip-4k                         Skip 4K frames in atome-astro gpu_microbench.sh
  --skip-sanitize                   Skip 4-tool compute-sanitizer in Parts 2, 3 & 4
  --skip-micro                      Skip Phase 4 nuclear GPU microbench (gpu_bench --mode micro)
  --skip-nuclear                    Skip Parts 1 & 2 (Phase 4 nuclear checks)
  --skip-mc                         Skip Part 3 (Phase 3 continuous-MC cert)
  --skip-astro                      Skip Part 4 (Phase 2.3 astro cert)
  --no-tar                          Skip final SHA256SUMS + tarball packing (for staged notebook runs)
  --append-scorecard                Append rows if COMBINED_GPU_SCORECARD.md already exists
  --dry-run                         Validate paths & print planned commands without GPU
  -h, --help                        Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --slot) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; SLOT="$2"; shift 2 ;;
    --out-dir) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; OUT_DIR="$2"; shift 2 ;;
    --ncu-rep) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; NCU_REP="$2"; shift 2 ;;
    --mc-bundle) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; MC_BUNDLE="$2"; shift 2 ;;
    --mc-openmc-xs) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; MC_OPENMC_XS="$2"; shift 2 ;;
    --rerun-ncu) RERUN_NCU=1; shift ;;
    --with-10m) WITH_10M=1; shift ;;
    --skip-4k) SKIP_4K=1; shift ;;
    --skip-sanitize) SKIP_SANITIZE=1; shift ;;
    --skip-micro) SKIP_MICRO=1; shift ;;
    --skip-nuclear) SKIP_NUCLEAR=1; shift ;;
    --skip-mc) SKIP_MC=1; shift ;;
    --skip-astro) SKIP_ASTRO=1; shift ;;
    --no-tar) NO_TAR=1; shift ;;
    --append-scorecard) APPEND_SCORECARD=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "error: unknown flag '$1'" >&2; usage >&2; exit 2 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
atome_enable_err_trap
RESULTS_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PARENT_ROOT="$(cd "${RESULTS_ROOT}/.." && pwd)"

NUCLEAR_DIR="${ATOME_NUCLEAR_DIR:-${PARENT_ROOT}/atome-nuclear}"
ASTRO_DIR="${ATOME_ASTRO_DIR:-${PARENT_ROOT}/atome-astro}"

if [[ "${SKIP_NUCLEAR}" -eq 0 && ! -f "${NUCLEAR_DIR}/scripts/gpu_bench" ]]; then
  echo "error: atome-nuclear/scripts/gpu_bench not found at ${NUCLEAR_DIR}" >&2
  exit 1
fi
if [[ "${SKIP_MC}" -eq 0 && ! -f "${NUCLEAR_DIR}/scripts/mc_gpu_cert.sh" ]]; then
  echo "error: atome-nuclear/scripts/mc_gpu_cert.sh not found at ${NUCLEAR_DIR}" >&2
  exit 1
fi
if [[ "${SKIP_ASTRO}" -eq 0 && ! -f "${ASTRO_DIR}/scripts/gpu_silicon_cert.sh" ]]; then
  echo "error: atome-astro/scripts/gpu_silicon_cert.sh not found at ${ASTRO_DIR}" >&2
  exit 1
fi

# Auto-discover archived C0 ncu_counters.ncu-rep on Google Drive if unset.
if [[ -z "${NCU_REP}" && "${RERUN_NCU}" -eq 0 ]]; then
  DRIVE_BASE="/content/drive/MyDrive/atome/results"
  if [[ -d "${DRIVE_BASE}" ]]; then
    FOUND_REP="$(find "${DRIVE_BASE}" -maxdepth 6 -name 'ncu_counters.ncu-rep' 2>/dev/null | head -n 1 || true)"
    if [[ -n "${FOUND_REP}" ]]; then
      NCU_REP="${FOUND_REP}"
    fi
  fi
fi

STAMP="$(date -u +%Y%m%d_%H%M%S)"
SLOT_LABEL="${SLOT}"
if [[ "${SLOT}" == "auto" && "${DRY_RUN}" -eq 0 ]] && command -v nvidia-smi >/dev/null 2>&1; then
  CAP="$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader | head -n 1)"
  case "${CAP}" in
    7.5) SLOT_LABEL="t4" ;;
    8.9) SLOT_LABEL="l4" ;;
    8.0) SLOT_LABEL="a100" ;;
    9.0) SLOT_LABEL="h100" ;;
    12.*) SLOT_LABEL="g4" ;;
    *) SLOT_LABEL="sm_${CAP//./}" ;;
  esac
fi
if [[ -z "${OUT_DIR}" ]]; then
  OUT_DIR="${RESULTS_ROOT}/export/phase2_phase4_gpu/${SLOT_LABEL}_${STAMP}"
fi

MC_ARGS=(--out-dir "${OUT_DIR}/mc")
if [[ -n "${MC_BUNDLE}" ]]; then
  MC_ARGS+=(--bundle "${MC_BUNDLE}")
fi
if [[ -n "${MC_OPENMC_XS}" ]]; then
  MC_ARGS+=(--openmc-xs "${MC_OPENMC_XS}")
fi
if [[ "${WITH_10M}" -eq 1 ]]; then
  MC_ARGS+=(--with-10m)
fi
if [[ "${SKIP_SANITIZE}" -eq 1 ]]; then
  MC_ARGS+=(--skip-sanitize)
fi

ASTRO_ARGS=(--out-dir "${OUT_DIR}/astro")
if [[ "${SKIP_4K}" -eq 0 ]]; then
  ASTRO_ARGS+=(--also-4k)
fi
if [[ "${SKIP_SANITIZE}" -eq 1 ]]; then
  ASTRO_ARGS+=(--skip-sanitize)
fi

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "=== DRY RUN: Combined Phase 2.3 (Astro) + Phase 3 (MC) + Phase 4 (Nuclear) GPU Validation ==="
  echo "slot=${SLOT_LABEL} out_dir=${OUT_DIR}"
  echo "nuclear_dir=${NUCLEAR_DIR}"
  echo "astro_dir=${ASTRO_DIR}"
  if [[ "${SKIP_NUCLEAR}" -eq 0 ]]; then
    if [[ -n "${NCU_REP}" && "${RERUN_NCU}" -eq 0 ]]; then
      echo "[Part 1/4] Phase 4 NCU CSV export: ${NUCLEAR_DIR}/scripts/gpu_bench ${SLOT} --mode export-ncu --ncu-rep ${NCU_REP} --label phase4_ncu_compact"
    else
      echo "[Part 1/4] Phase 4 NCU recapture + CSV: ${NUCLEAR_DIR}/scripts/gpu_bench ${SLOT} --mode counters --kernels spmv --label phase4_ncu_compact"
    fi
    echo "[Part 2/4] Phase 4 Nuclear live-GPU: cargo test -p atome-th --locked && gpu_bench ${SLOT} --mode tests --label phase4_tests"
    if [[ "${SKIP_SANITIZE}" -eq 0 ]]; then
      echo "           + 4-tool compute-sanitizer: ${NUCLEAR_DIR}/scripts/gpu_bench ${SLOT} --mode sanitize --label phase4_sanitize"
    else
      echo "           + compute-sanitizer SKIPPED (--skip-sanitize)"
    fi
    if [[ "${SKIP_MICRO}" -eq 0 ]]; then
      echo "           + GPU microbench (all kernels): ${NUCLEAR_DIR}/scripts/gpu_bench ${SLOT} --mode micro --kernels all --label phase4_micro"
    else
      echo "           + GPU microbench SKIPPED (--skip-micro)"
    fi
  else
    echo "[Part 1-2/4] SKIPPED (--skip-nuclear)"
  fi
  if [[ "${SKIP_MC}" -eq 0 ]]; then
    echo "[Part 3/4] Phase 3 Continuous-MC cert: bash ${NUCLEAR_DIR}/scripts/mc_gpu_cert.sh ${MC_ARGS[*]}"
  else
    echo "[Part 3/4] SKIPPED (--skip-mc)"
  fi
  if [[ "${SKIP_ASTRO}" -eq 0 ]]; then
    echo "[Part 4/4] Phase 2.3 Astro cert: bash ${ASTRO_DIR}/scripts/gpu_silicon_cert.sh ${ASTRO_ARGS[*]}"
  else
    echo "[Part 4/4] SKIPPED (--skip-astro)"
  fi
  if [[ "${NO_TAR}" -eq 0 ]]; then
    echo "[Pack] Write ${OUT_DIR}/COMBINED_GPU_SCORECARD.md, SHA256SUMS, and tarball"
  else
    echo "[Pack] SKIPPED (--no-tar); scorecard at ${OUT_DIR}/COMBINED_GPU_SCORECARD.md"
  fi
  echo "=== DRY RUN OK ==="
  exit 0
fi

for tool in nvidia-smi cargo sha256sum tar; do
  if ! command -v "${tool}" >/dev/null 2>&1; then
    echo "error: required tool '${tool}' not found in PATH" >&2
    exit 1
  fi
done

GPU_NAME="$(nvidia-smi --query-gpu=name --format=csv,noheader | head -n 1)"
CAP="$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader | head -n 1)"
DRIVER_VER="$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -n 1)"

mkdir -p "${OUT_DIR}/nuclear" "${OUT_DIR}/mc" "${OUT_DIR}/astro" "${OUT_DIR}/logs"
SCORECARD="${OUT_DIR}/COMBINED_GPU_SCORECARD.md"
if [[ "${APPEND_SCORECARD}" -eq 0 || ! -f "${SCORECARD}" ]]; then
  cat > "${SCORECARD}" <<EOF
# Combined Phase 2.3 (Astro) + Phase 3 (Continuous-MC) + Phase 4 (Nuclear) GPU Scorecard

- **Timestamp (UTC):** \`${STAMP}\`
- **GPU:** \`${GPU_NAME}\` (CC \`${CAP}\`, driver \`${DRIVER_VER}\`)
- **Output directory:** \`${OUT_DIR}\`

| Part | Check | Status | Artifact |
| :--- | :--- | :---: | :--- |
EOF
fi

record_row() {
  local part="$1" check="$2" status="$3" art="$4"
  echo "| ${part} | ${check} | **${status}** | \`${art}\` |" >> "${SCORECARD}"
}

if [[ "${SKIP_NUCLEAR}" -eq 0 ]]; then
  echo "=== [Part 1/4] Phase 4: Paper 1 NCU CSV export / capture ==="
  if [[ -n "${NCU_REP}" && "${RERUN_NCU}" -eq 0 ]]; then
    bash "${NUCLEAR_DIR}/scripts/gpu_bench" "${SLOT}" \
      --mode export-ncu --ncu-rep "${NCU_REP}" --label phase4_ncu_compact \
      2>&1 | tee "${OUT_DIR}/logs/part1_ncu_export.log"
    record_row "Phase 4" "NCU CSV export (from archived .ncu-rep)" "PASS" "nuclear/ncu_counters.csv"
  else
    bash "${NUCLEAR_DIR}/scripts/gpu_bench" "${SLOT}" \
      --mode counters --kernels spmv --label phase4_ncu_compact \
      2>&1 | tee "${OUT_DIR}/logs/part1_ncu_capture.log"
    record_row "Phase 4" "NCU spmv recapture + CSV export" "PASS" "nuclear/ncu_counters.csv"
  fi
  NCU_SRC="${NUCLEAR_DIR}/export/gpu_bench/${SLOT_LABEL}/phase4_ncu_compact"
  if [[ -d "${NCU_SRC}" ]]; then
    cp -r "${NCU_SRC}/." "${OUT_DIR}/nuclear/"
  fi

  echo "=== [Part 2/4] Phase 4: atome-nuclear live-GPU + atome-th h_conv_scale ==="
  (cd "${NUCLEAR_DIR}" && cargo test -p atome-th --locked -- subchannel) \
    2>&1 | tee "${OUT_DIR}/logs/part2_atome_th.log"
  record_row "Phase 4" "atome-th h_conv_scale tests" "PASS" "logs/part2_atome_th.log"

  bash "${NUCLEAR_DIR}/scripts/gpu_bench" "${SLOT}" \
    --mode tests --label phase4_tests \
    2>&1 | tee "${OUT_DIR}/logs/part2_gpu_tests.log"
  record_row "Phase 4" "atome-cuda ATOME_REQUIRE_GPU=1 tests" "PASS" "logs/part2_gpu_tests.log"

  if [[ "${SKIP_SANITIZE}" -eq 0 ]]; then
    bash "${NUCLEAR_DIR}/scripts/gpu_bench" "${SLOT}" \
      --mode sanitize --label phase4_sanitize \
      2>&1 | tee "${OUT_DIR}/logs/part2_sanitize.log"
    record_row "Phase 4" "atome-cuda 4-tool compute-sanitizer" "PASS" "logs/part2_sanitize.log"
  else
    record_row "Phase 4" "atome-cuda 4-tool compute-sanitizer" "SKIP" "--skip-sanitize"
  fi

  if [[ "${SKIP_MICRO}" -eq 0 ]]; then
    bash "${NUCLEAR_DIR}/scripts/gpu_bench" "${SLOT}" \
      --mode micro --kernels all --label phase4_micro \
      2>&1 | tee "${OUT_DIR}/logs/part2_nuclear_microbench.log"
    MICRO_SRC="${NUCLEAR_DIR}/export/gpu_bench/${SLOT_LABEL}/phase4_micro"
    if [[ -d "${MICRO_SRC}" ]]; then
      mkdir -p "${OUT_DIR}/nuclear/microbench"
      cp -r "${MICRO_SRC}/." "${OUT_DIR}/nuclear/microbench/"
    fi
    record_row "Phase 4" "atome-cuda GPU microbench (all kernels)" "PASS" "nuclear/microbench/gpu_micro_bench.csv"
  else
    record_row "Phase 4" "atome-cuda GPU microbench (all kernels)" "SKIP" "--skip-micro"
  fi
fi

if [[ "${SKIP_MC}" -eq 0 ]]; then
  echo "=== [Part 3/4] Phase 3: atome-continuous-mc 5-stage GPU silicon cert ==="
  bash "${NUCLEAR_DIR}/scripts/mc_gpu_cert.sh" "${MC_ARGS[@]}" \
    2>&1 | tee "${OUT_DIR}/logs/part3_mc_cert.log"
  record_row "Phase 3" "atome-continuous-mc 5-stage GPU cert" "PASS" "mc/cert_summary.csv"
fi

if [[ "${SKIP_ASTRO}" -eq 0 ]]; then
  echo "=== [Part 4/4] Phase 2.3: atome-astro 5-stage GPU silicon cert ==="
  bash "${ASTRO_DIR}/scripts/gpu_silicon_cert.sh" "${ASTRO_ARGS[@]}" \
    2>&1 | tee "${OUT_DIR}/logs/part4_astro_cert.log"
  record_row "Phase 2.3" "atome-astro 5-stage GPU silicon cert" "PASS" "astro/cert_summary.csv"
fi

if [[ "${NO_TAR}" -eq 1 ]]; then
  cat "${SCORECARD}"
  echo "=== STAGE COMPLETE (--no-tar): ${OUT_DIR} ==="
  exit 0
fi

(
  cd "${OUT_DIR}"
  find . -type f ! -name 'SHA256SUMS' | sort | xargs sha256sum > SHA256SUMS
)

TAR_OUT="${RESULTS_ROOT}/export/atome_phase2_phase4_gpu_${SLOT_LABEL}.tar.gz"
OUT_PARENT="$(dirname "${OUT_DIR}")"
OUT_NAME="$(basename "${OUT_DIR}")"
TAR_PORTABLE_FLAGS=()
if tar --version 2>/dev/null | grep -qi bsdtar; then
  TAR_PORTABLE_FLAGS=(--no-xattrs --no-mac-metadata)
fi
COPYFILE_DISABLE=1 tar ${TAR_PORTABLE_FLAGS[@]+"${TAR_PORTABLE_FLAGS[@]}"} -czf "${TAR_OUT}" -C "${OUT_PARENT}" "${OUT_NAME}"
if [[ -d "/content/drive/MyDrive/atome/results" ]]; then
  cp "${TAR_OUT}" "/content/drive/MyDrive/atome/results/$(basename "${TAR_OUT}")"
fi
cat "${SCORECARD}"
echo "=== TAR READY: ${TAR_OUT} ==="
