#!/usr/bin/env sh
# pkgaxiom installer.
#
#   curl -fsSL https://raw.githubusercontent.com/Fizan324926/pkgaxiom/main/install.sh | sh
#
# Optional environment variables:
#   PKGAXIOM_VERSION       pin a specific version (e.g. v0.1.0-alpha.1)
#   PKGAXIOM_INSTALL_DIR   install location (default: $HOME/.local/bin)
#   PKGAXIOM_VERIFY=0      skip SHA-256 verification (not recommended)

set -eu

REPO="Fizan324926/pkgaxiom"
INSTALL_DIR="${PKGAXIOM_INSTALL_DIR:-$HOME/.local/bin}"

# ---- platform detection -----------------------------------------------------

uname_s=$(uname -s)
uname_m=$(uname -m)

case "$uname_s" in
  Linux)  os="linux" ;;
  Darwin) os="macos" ;;
  *)
    echo "error: unsupported OS '$uname_s'" >&2
    echo "       supported: Linux, macOS" >&2
    echo "       on Windows, download manually from the releases page" >&2
    exit 1
    ;;
esac

case "$uname_m" in
  x86_64|amd64)  arch="x86_64" ;;
  arm64|aarch64) arch="aarch64" ;;
  *)
    echo "error: unsupported architecture '$uname_m'" >&2
    exit 1
    ;;
esac

asset="pkgaxiom-${os}-${arch}.tar.gz"
sha_asset="${asset}.sha256"

# ---- version ----------------------------------------------------------------

if [ -n "${PKGAXIOM_VERSION:-}" ]; then
  version="$PKGAXIOM_VERSION"
else
  echo "resolving latest pkgaxiom release..."
  if command -v curl >/dev/null 2>&1; then
    fetch_json="curl -fsSL"
  elif command -v wget >/dev/null 2>&1; then
    fetch_json="wget -qO-"
  else
    echo "error: need curl or wget" >&2
    exit 1
  fi
  # Try /releases/latest first (skips prereleases by design).
  version=$($fetch_json "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null \
    | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1 || true)
  # Fall back to the first entry of /releases (includes prereleases) —
  # required during the alpha cycle where no stable release exists.
  if [ -z "$version" ]; then
    version=$($fetch_json "https://api.github.com/repos/${REPO}/releases?per_page=1" 2>/dev/null \
      | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1 || true)
  fi
  if [ -z "$version" ]; then
    echo "error: could not determine latest version" >&2
    echo "       set PKGAXIOM_VERSION=vX.Y.Z to pin" >&2
    exit 1
  fi
fi

echo "installing pkgaxiom $version ($os-$arch) into $INSTALL_DIR"

# ---- download ---------------------------------------------------------------

base="https://github.com/${REPO}/releases/download/${version}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if command -v curl >/dev/null 2>&1; then
  fetch() { curl -fsSL "$1" -o "$2"; }
else
  fetch() { wget -q "$1" -O "$2"; }
fi

echo "  fetching $asset"
fetch "${base}/${asset}" "${tmp}/${asset}" || {
  echo "error: failed to download $asset from $base" >&2
  exit 1
}

# ---- verify sha-256 ---------------------------------------------------------

if [ "${PKGAXIOM_VERIFY:-1}" != "0" ]; then
  echo "  verifying SHA-256"
  if fetch "${base}/${sha_asset}" "${tmp}/${sha_asset}" 2>/dev/null; then
    expected=$(awk '{print $1}' "${tmp}/${sha_asset}")
    if command -v sha256sum >/dev/null 2>&1; then
      actual=$(sha256sum "${tmp}/${asset}" | awk '{print $1}')
    else
      actual=$(shasum -a 256 "${tmp}/${asset}" | awk '{print $1}')
    fi
    if [ "$expected" != "$actual" ]; then
      echo "error: SHA-256 mismatch" >&2
      echo "  expected: $expected" >&2
      echo "  actual:   $actual" >&2
      exit 1
    fi
    echo "    ok"
  else
    echo "  warning: $sha_asset not present; skipping verification" >&2
  fi
fi

# ---- extract + install ------------------------------------------------------

mkdir -p "$INSTALL_DIR"
echo "  extracting"
tar -xzf "${tmp}/${asset}" -C "$tmp"
if [ ! -x "${tmp}/pkgaxiom" ]; then
  echo "error: extracted archive does not contain a pkgaxiom binary" >&2
  exit 1
fi
mv "${tmp}/pkgaxiom" "${INSTALL_DIR}/pkgaxiom"
chmod +x "${INSTALL_DIR}/pkgaxiom"

echo
echo "installed: ${INSTALL_DIR}/pkgaxiom"
"${INSTALL_DIR}/pkgaxiom" version

case ":${PATH}:" in
  *:${INSTALL_DIR}:*) ;;
  *)
    echo
    echo "note: $INSTALL_DIR is not on your PATH"
    echo "add this to your shell profile:"
    echo
    echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
    ;;
esac

echo
echo "next: run 'pkgaxiom help'"
