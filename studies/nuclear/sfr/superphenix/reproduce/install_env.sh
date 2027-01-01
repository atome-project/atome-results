#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Environment preparation for superphenix-multiphysics-report (ATOME-REPORT-01, v0.2.0).
set -euo pipefail

MODE="cpu"
DRY_RUN=0
ATOME_TAG="${ATOME_TAG:-v0.2.0}"
WORK_DIR="${ATOME_WORK_DIR:-${PWD}/atome_work}"

ATOME_RUSTUP_VERSION="1.29.4"
ATOME_RUSTUP_SHA256_X86_64="dd881cd289f588cae10e098b675fe77e2dc66cba7246a2ef2381f33a0f363c13"
ATOME_RUSTUP_SHA256_AARCH64="62688ed6e38d7331725d3d7d6029811188350be85d74f07f6edf22929a8a9125"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --cpu) MODE="cpu"; shift ;;
    --gpu) MODE="gpu"; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) echo "Usage: bash install_env.sh [--cpu | --gpu] [--dry-run]"; exit 0 ;;
    *) echo "error: unknown flag '$1'" >&2; exit 2 ;;
  esac
done

run() {
  if [[ "${DRY_RUN}" -eq 1 ]]; then printf '[dry-run] %s\n' "$*"; else "$@"; fi
}

install_rustup_verified() {
  local arch target sha url tmp
  arch="$(uname -m)"
  case "${arch}" in
    x86_64|amd64) target="x86_64-unknown-linux-gnu"; sha="${ATOME_RUSTUP_SHA256_X86_64}" ;;
    aarch64|arm64) target="aarch64-unknown-linux-gnu"; sha="${ATOME_RUSTUP_SHA256_AARCH64}" ;;
    *) echo "error: install Rust manually on '${arch}'" >&2; return 1 ;;
  esac
  url="https://static.rust-lang.org/rustup/archive/${ATOME_RUSTUP_VERSION}/${target}/rustup-init"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] download ${url}, verify sha256=${sha}, run rustup-init -y --profile minimal"
    return 0
  fi
  tmp="$(mktemp)"
  curl --proto '=https' --tlsv1.2 -fsSL --retry 3 -o "${tmp}" "${url}"
  printf '%s  %s\n' "${sha}" "${tmp}" | sha256sum -c -
  chmod +x "${tmp}"
  "${tmp}" -y --profile minimal
  rm -f "${tmp}"
  export PATH="${HOME}/.cargo/bin:${PATH}"
}

echo "[install_env] report=superphenix-multiphysics-report mode=${MODE} tag=${ATOME_TAG}"
command -v cargo >/dev/null 2>&1 || install_rustup_verified
run mkdir -p "${WORK_DIR}"

for repo in atome-core atome-nuclear atome-results; do
  if [[ ! -d "${WORK_DIR}/${repo}/.git" ]]; then
    run git clone --branch "${ATOME_TAG}" --depth 1 "https://github.com/atome-project/${repo}.git" "${WORK_DIR}/${repo}"
  fi
done

if [[ "${MODE}" == "gpu" ]]; then
  run cargo build --release --locked --manifest-path "${WORK_DIR}/atome-nuclear/Cargo.toml" -p atome-cli --features cuda
  run make -C "${WORK_DIR}/atome-results" release-cuda
else
  run cargo build --release --locked --manifest-path "${WORK_DIR}/atome-nuclear/Cargo.toml" -p atome-cli
  run cargo build --release --locked --manifest-path "${WORK_DIR}/atome-results/runners/sfr-bench/Cargo.toml" --no-default-features
fi
echo "[install_env] DONE (${MODE})"
