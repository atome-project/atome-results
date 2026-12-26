#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# NJOY-free reactivity parity checker comparing native
# `atome-ndgen --no-njoy` (`build-native-mg`) bundles against NJOY2016 bundles
# at a default threshold of `< 10.0 pcm`.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/check_njoy_free_parity.sh --dry-run [options]
  scripts/check_njoy_free_parity.sh --native-bundle <dir> --njoy-bundle <dir> [options]

Options:
  --native-bundle <dir>   Path to native `atome-ndgen --no-njoy` NuclearDataBundle
  --njoy-bundle <dir>     Path to reference NJOY2016 NuclearDataBundle
  --bin <path>            Path to `atome-sfr-bench` binary (auto-detected if omitted)
  --threshold-pcm <val>   Maximum allowed |k_native - k_njoy| * 1e5 in pcm (default: 10.0)
  --out-dir <dir>         Output directory for njoy_free_parity.csv (default: export/njoy_free_parity)
  --dry-run               Verify CLI/script wiring without requiring external JEFF-3.3 downloads
  -h, --help              Show this help message
EOF
}

NATIVE_BUNDLE=""
NJOY_BUNDLE=""
CLI_BIN=""
THRESHOLD_PCM="10.0"
OUT_DIR=""
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --native-bundle) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; NATIVE_BUNDLE="$2"; shift 2 ;;
    --njoy-bundle) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; NJOY_BUNDLE="$2"; shift 2 ;;
    --bin) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; CLI_BIN="$2"; shift 2 ;;
    --threshold-pcm) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; THRESHOLD_PCM="$2"; shift 2 ;;
    --out-dir) [[ $# -ge 2 ]] || { echo "error: $1 requires a value" >&2; exit 2; }; OUT_DIR="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    *) echo "error: unknown option '$1'" >&2; usage >&2; exit 2 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
OUT_DIR="${OUT_DIR:-${ROOT_DIR}/export/njoy_free_parity}"
NDGEN_DIR="${ATOME_NDGEN_DIR:-${ROOT_DIR}/../atome-ndgen}"
PIPELINE_SH="${NDGEN_DIR}/scripts/colab_jeff33_pipeline.sh"

# Validate threshold is a positive finite number.
if ! awk -v t="${THRESHOLD_PCM}" 'BEGIN { exit !(t + 0 > 0) }'; then
  echo "error: --threshold-pcm must be a positive number, got '${THRESHOLD_PCM}'" >&2
  exit 2
fi

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "[njoy-free-parity] dry-run self-check"
  echo "  repo_root:     ${ROOT_DIR}"
  echo "  ndgen_dir:     ${NDGEN_DIR}"
  echo "  threshold_pcm: ${THRESHOLD_PCM}"
  echo "  out_dir:       ${OUT_DIR}"
  if [[ -f "${PIPELINE_SH}" ]]; then
    if grep -q -- '--no-njoy' "${PIPELINE_SH}"; then
      echo "  ndgen_flag:    --no-njoy verified in ${PIPELINE_SH}"
    else
      echo "error: --no-njoy flag not found in ${PIPELINE_SH}" >&2
      exit 1
    fi
  else
    echo "  ndgen_flag:    sibling pipeline script absent (standalone mode)"
  fi
  echo "  planned_cmd_native: ${PIPELINE_SH} --no-njoy --out-bundle <native_dir>"
  echo "  planned_cmd_njoy:   ${PIPELINE_SH} --install-njoy --out-bundle <njoy_dir>"
  echo "  planned_compare:    atome-sfr-bench verify-2g-kinf <native_dir> vs <njoy_dir> (|dk| < ${THRESHOLD_PCM} pcm)"
  echo "[njoy-free-parity] dry-run OK"
  exit 0
fi

if [[ -z "${NATIVE_BUNDLE}" || -z "${NJOY_BUNDLE}" ]]; then
  echo "error: live mode requires --native-bundle <dir> and --njoy-bundle <dir> (or use --dry-run)" >&2
  usage >&2
  exit 2
fi

for d in "${NATIVE_BUNDLE}" "${NJOY_BUNDLE}"; do
  if [[ ! -f "${d}/manifest.json" ]]; then
    echo "error: missing manifest.json in bundle '${d}'" >&2
    exit 1
  fi
done

if [[ -z "${CLI_BIN}" ]]; then
  TARGET_DIR="${CARGO_TARGET_DIR:-${ROOT_DIR}/target}"
  if [[ -x "${TARGET_DIR}/release/atome-sfr-bench" ]]; then
    CLI_BIN="${TARGET_DIR}/release/atome-sfr-bench"
  elif [[ -x "${TARGET_DIR}/debug/atome-sfr-bench" ]]; then
    CLI_BIN="${TARGET_DIR}/debug/atome-sfr-bench"
  else
    echo "[njoy-free-parity] building atome-sfr-bench..."
    cargo build -p atome-sfr-bench --manifest-path "${ROOT_DIR}/Cargo.toml"
    CLI_BIN="${TARGET_DIR}/debug/atome-sfr-bench"
  fi
fi

mkdir -p "${OUT_DIR}"
NATIVE_OUT="$("${CLI_BIN}" verify-2g-kinf "${NATIVE_BUNDLE}")"
NJOY_OUT="$("${CLI_BIN}" verify-2g-kinf "${NJOY_BUNDLE}")"

K_NATIVE="$(printf '%s\n' "${NATIVE_OUT}" | sed -n 's/.*two_group_kinf=\([0-9.eE+-]*\).*/\1/p' | head -n 1)"
K_NJOY="$(printf '%s\n' "${NJOY_OUT}" | sed -n 's/.*two_group_kinf=\([0-9.eE+-]*\).*/\1/p' | head -n 1)"

if [[ -z "${K_NATIVE}" || -z "${K_NJOY}" ]]; then
  echo "error: failed to parse two_group_kinf output (native='${NATIVE_OUT}', njoy='${NJOY_OUT}')" >&2
  exit 1
fi

DELTA_PCM="$(awk -v kn="${K_NATIVE}" -v kj="${K_NJOY}" 'BEGIN { d = (kn - kj) * 1.0e5; if (d < 0) d = -d; printf "%.6f", d }')"
PASS="$(awk -v d="${DELTA_PCM}" -v t="${THRESHOLD_PCM}" 'BEGIN { print (d < t) ? "true" : "false" }')"

CSV="${OUT_DIR}/njoy_free_parity.csv"
{
  echo "k_native,k_njoy,abs_delta_k_pcm,threshold_pcm,pass"
  echo "${K_NATIVE},${K_NJOY},${DELTA_PCM},${THRESHOLD_PCM},${PASS}"
} > "${CSV}"

echo "[njoy-free-parity] k_native=${K_NATIVE} k_njoy=${K_NJOY} |dk|=${DELTA_PCM} pcm (threshold < ${THRESHOLD_PCM} pcm) pass=${PASS}"
if [[ "${PASS}" != "true" ]]; then
  echo "error: NJOY-free parity gate failed (|dk|=${DELTA_PCM} pcm >= ${THRESHOLD_PCM} pcm)" >&2
  exit 1
fi
