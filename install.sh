#!/usr/bin/env bash
###############################################################################
# install.sh — Install the portable Plastimatch binary bundle
#
# Downloads a prebuilt, self-contained Plastimatch release from GitHub
# releases, extracts it, and symlinks the `plastimatch` binary into
# ~/.local/bin so it's available on your PATH.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/lippisch2/plastimatch-installer/main/install.sh | bash
#   # or, to install a specific version:
#   INSTALL_VERSION=1.0.0 bash install.sh
#
# Requirements:
#   - x86_64 Linux with glibc >= 2.38 (Fedora 39+, Ubuntu 24.04+, Debian 13+)
#   - curl or wget, tar
###############################################################################
set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration (override via environment)
# ---------------------------------------------------------------------------
REPO_OWNER="${REPO_OWNER:-lippisch2}"
REPO_NAME="${REPO_NAME:-plastimatch-installer}"
INSTALL_VERSION="${INSTALL_VERSION:-latest}"
INSTALL_PREFIX="${INSTALL_PREFIX:-$HOME/.local}"
APP_DIR="${INSTALL_PREFIX}/opt/plastimatch"
BIN_DIR="${INSTALL_PREFIX}/bin"
TARBALL_NAME="plastimatch-1.10.0-linux-x86_64.tar.gz"

# Map version -> release tag / asset name
# Normalize version: strip a leading "v" so both "1.0.0" and "v1.0.0" work
INSTALL_VERSION_NORM="${INSTALL_VERSION#v}"

if [ "${INSTALL_VERSION_NORM}" = "latest" ]; then
  RELEASE_URL="https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}/releases/latest"
else
  RELEASE_URL="https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}/releases/tags/v${INSTALL_VERSION_NORM}"
fi

echo "==> plastimatch installer"
echo "    repo:   ${REPO_OWNER}/${REPO_NAME}"
echo "    version: ${INSTALL_VERSION}"
echo "    prefix: ${INSTALL_PREFIX}"

# ---------------------------------------------------------------------------
# Prerequisites
# ---------------------------------------------------------------------------
need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "ERROR: required command '$1' not found on PATH" >&2
    exit 1
  fi
}
need_cmd tar
need_cmd curl || need_cmd wget

# ---------------------------------------------------------------------------
# Resolve download URL for the release asset
# ---------------------------------------------------------------------------
echo "==> Resolving release asset URL ..."
if command -v curl >/dev/null 2>&1; then
  RELEASE_JSON="$(curl -fsSL "${RELEASE_URL}" 2>/dev/null || true)"
else
  RELEASE_JSON="$(wget -qO- "${RELEASE_URL}" 2>/dev/null || true)"
fi

if [ -z "${RELEASE_JSON}" ] || ! echo "${RELEASE_JSON}" | grep -q '"tag_name"'; then
  echo "ERROR: could not fetch release info from ${RELEASE_URL}" >&2
  echo "       Check your internet connection and that the release exists." >&2
  exit 1
fi

TAG_NAME="$(echo "${RELEASE_JSON}" | grep -o '"tag_name": *"[^"]*"' | head -1 | sed 's/.*: *"\([^"]*\)"/\1/')"
echo "    release tag: ${TAG_NAME}"

DOWNLOAD_URL="https://github.com/${REPO_OWNER}/${REPO_NAME}/releases/download/${TAG_NAME}/${TARBALL_NAME}"

# Verify the asset actually exists (HEAD request)
if command -v curl >/dev/null 2>&1; then
  HTTP_CODE="$(curl -fsSL -o /dev/null -w "%{http_code}" "${DOWNLOAD_URL}" 2>/dev/null || echo "000")"
else
  HTTP_CODE="$(wget -q --spider "${DOWNLOAD_URL}" 2>&1 | grep -o 'HTTP/[0-9.]* [0-9]*' | tail -1 | awk '{print $2}' || echo "000")"
fi

if [ "${HTTP_CODE}" != "200" ]; then
  echo "ERROR: asset not found at ${DOWNLOAD_URL} (HTTP ${HTTP_CODE})" >&2
  echo "       Make sure a release tagged ${TAG_NAME} has been created and" >&2
  echo "       ${TARBALL_NAME} uploaded as an asset." >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# Download + extract
# ---------------------------------------------------------------------------
echo "==> Downloading ${TARBALL_NAME} ..."
TMPDIR="$(mktemp -d)"
trap 'rm -rf "${TMPDIR}"' EXIT

if command -v curl >/dev/null 2>&1; then
  curl -fsSL -o "${TMPDIR}/${TARBALL_NAME}" "${DOWNLOAD_URL}"
else
  wget -qO "${TMPDIR}/${TARBALL_NAME}" "${DOWNLOAD_URL}"
fi

echo "==> Installing to ${APP_DIR} ..."
rm -rf "${APP_DIR}"
mkdir -p "${APP_DIR}"
tar -xzf "${TMPDIR}/${TARBALL_NAME}" -C "${APP_DIR}" --strip-components=1

# Verify the binary exists
if [ ! -x "${APP_DIR}/bin/plastimatch" ]; then
  echo "ERROR: expected ${APP_DIR}/bin/plastimatch not found after extraction" >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# Symlink into ~/.local/bin
# ---------------------------------------------------------------------------
mkdir -p "${BIN_DIR}"
ln -sf "${APP_DIR}/bin/plastimatch" "${BIN_DIR}/plastimatch"

echo ""
echo "==> Installed successfully!"
echo "    Binary:   ${APP_DIR}/bin/plastimatch"
echo "    Symlink:  ${BIN_DIR}/plastimatch"
echo ""
echo "    Quick check:"
echo "      plastimatch --version"
echo ""
echo "If 'plastimatch: command not found', add this to your ~/.bashrc or ~/.zshrc:"
echo "  export PATH=\"${BIN_DIR}:\$PATH\""
echo ""
echo "Then open a new terminal and run:"
echo "  plastimatch --help"
