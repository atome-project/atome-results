#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Environment preparation for superphenix-multiphysics-report (ATOME-REPORT-01, v0.2.0).
set -euo pipefail

export PATH="${HOME}/.cargo/bin:${PATH}"
export RUSTUP_TOOLCHAIN="${RUSTUP_TOOLCHAIN:-stable}"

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

verify_sha256_stdin() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c -
  else
    shasum -a 256 -c -
  fi
}

install_linux_deps() {
  if [[ "$(uname -s)" != "Linux" ]] || ! command -v apt-get >/dev/null 2>&1; then
    return 0
  fi
  if command -v pkg-config >/dev/null 2>&1 \
    && [[ -f /usr/include/fontconfig/fontconfig.h ]] \
    && { [[ -f /usr/include/hdf5/serial/hdf5.h ]] || [[ -f /usr/include/hdf5.h ]]; }; then
    return 0
  fi
  local apt_prefix=()
  if [[ "$(id -u)" -ne 0 ]] && command -v sudo >/dev/null 2>&1; then
    apt_prefix=(sudo)
  fi
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] apt-get install build-essential pkg-config libhdf5-dev libfontconfig1-dev fonts-dejavu-core curl ca-certificates git xz-utils"
    return 0
  fi
  "${apt_prefix[@]}" apt-get update || true
  DEBIAN_FRONTEND=noninteractive "${apt_prefix[@]}" apt-get install -y --no-install-recommends \
    build-essential pkg-config libhdf5-dev libfontconfig1-dev fonts-dejavu-core curl ca-certificates git xz-utils
}

export_ubuntu_hdf5_fallback() {
  if [[ "$(uname -s)" == "Linux" && -f "/usr/include/hdf5/serial/hdf5.h" ]]; then
    export CPATH="/usr/include/hdf5/serial${CPATH:+:${CPATH}}"
    export LIBRARY_PATH="/usr/lib/x86_64-linux-gnu/hdf5/serial${LIBRARY_PATH:+:${LIBRARY_PATH}}"
  fi
}

install_rustup_verified() {
  local arch target sha url tmpdir tmp rc=0
  arch="$(uname -m)"
  case "${arch}" in
    x86_64|amd64) target="x86_64-unknown-linux-gnu"; sha="${ATOME_RUSTUP_SHA256_X86_64}" ;;
    aarch64|arm64) target="aarch64-unknown-linux-gnu"; sha="${ATOME_RUSTUP_SHA256_AARCH64}" ;;
    *) echo "error: install Rust manually on '${arch}'" >&2; return 1 ;;
  esac
  url="https://static.rust-lang.org/rustup/archive/${ATOME_RUSTUP_VERSION}/${target}/rustup-init"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] download ${url}, verify sha256=${sha}, run rustup-init -y --profile minimal --default-toolchain stable"
    return 0
  fi
  tmpdir="$(mktemp -d)"
  tmp="${tmpdir}/rustup-init"
  if ! curl --proto '=https' --tlsv1.2 -fsSL --retry 3 -o "${tmp}" "${url}"; then
    rm -rf "${tmpdir}"
    return 1
  fi
  if ! printf '%s  %s\n' "${sha}" "${tmp}" | verify_sha256_stdin; then
    rm -rf "${tmpdir}"
    return 1
  fi
  chmod +x "${tmp}"
  "${tmp}" -y --profile minimal --default-toolchain stable || rc=$?
  rm -rf "${tmpdir}"
  if [[ "${rc}" -ne 0 ]]; then
    return "${rc}"
  fi
  export PATH="${HOME}/.cargo/bin:${PATH}"
}

ensure_rust_toolchain() {
  if ! command -v rustup >/dev/null 2>&1; then
    install_rustup_verified
  fi
  if [[ "${RUSTUP_TOOLCHAIN}" == "stable" ]] && ! cargo --version >/dev/null 2>&1; then
    run rustup toolchain install stable --profile minimal
  fi
}

write_nuclear_cargo_patch() {
  local cfg="${WORK_DIR}/atome-nuclear/.cargo/config.toml"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] write ${cfg} ([patch.crates-io] for atome-core)"
    return 0
  fi
  mkdir -p "${WORK_DIR}/atome-nuclear/.cargo"
  cat > "${cfg}" <<'EOF'
[patch.crates-io]
atome-kernel = { path = "../atome-core/crates/atome-kernel" }
atome-mesh = { path = "../atome-core/crates/atome-mesh" }
atome-uq = { path = "../atome-core/crates/atome-uq" }
atome-viz = { path = "../atome-core/crates/atome-viz" }
EOF
}

write_results_cargo_patch() {
  local src="${WORK_DIR}/atome-results/.cargo/config.toml.example"
  local dst="${WORK_DIR}/atome-results/.cargo/config.toml"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] cp ${src} ${dst}"
    return 0
  fi
  cp "${src}" "${dst}"
}

echo "[install_env] report=superphenix-multiphysics-report mode=${MODE} tag=${ATOME_TAG} work=${WORK_DIR} toolchain=${RUSTUP_TOOLCHAIN}"
install_linux_deps
export_ubuntu_hdf5_fallback
ensure_rust_toolchain
run mkdir -p "${WORK_DIR}"

for repo in atome-core atome-mc atome-nuclear atome-astro atome-results; do
  if [[ ! -d "${WORK_DIR}/${repo}/.git" ]]; then
    run git clone --branch "${ATOME_TAG}" --depth 1 "https://github.com/atome-project/${repo}.git" "${WORK_DIR}/${repo}"
  else
    echo "[install_env] reusing ${WORK_DIR}/${repo}"
  fi
done

write_nuclear_cargo_patch
write_results_cargo_patch

if [[ "${MODE}" == "gpu" ]]; then
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] (cd ${WORK_DIR}/atome-nuclear && cargo build --release --locked -p atome-cli --features cuda)"
  else
    (cd "${WORK_DIR}/atome-nuclear" && cargo build --release --locked -p atome-cli --features cuda)
  fi
  run make -C "${WORK_DIR}/atome-results" release-cuda
else
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[dry-run] (cd ${WORK_DIR}/atome-nuclear && cargo build --release --locked -p atome-cli)"
    echo "[dry-run] (cd ${WORK_DIR}/atome-results && RUSTFLAGS=\"-C target-cpu=native \${RUSTFLAGS:-}\" cargo build --release --locked --manifest-path runners/sfr-bench/Cargo.toml --no-default-features)"
  else
    (cd "${WORK_DIR}/atome-nuclear" && cargo build --release --locked -p atome-cli)
    (cd "${WORK_DIR}/atome-results" && RUSTFLAGS="-C target-cpu=native ${RUSTFLAGS:-}" cargo build --release --locked --manifest-path runners/sfr-bench/Cargo.toml --no-default-features)
  fi
fi
echo "[install_env] DONE (${MODE})"
