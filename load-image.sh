#!/usr/bin/env bash
# Build (with nix, if available) and load the sandbox image into msb.
#
#   If msb isn't available locally:
#   nix run ".#ndm-load"
#
#   If msb is available locally:
#   ./load-image.sh
#
#   If only the image tar is available locally:
#   SANDBOX_TARBALL=image.tar ./load-image.sh
set -euo pipefail

image="${SANDBOX_IMAGE:-nix-dev-microsandbox-image:latest}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
flake_dir="${SANDBOX_FLAKE_DIR:-$script_dir}"

if ! command -v msb >/dev/null 2>&1; then
  echo "error: 'msb' not found on PATH" >&2
  exit 1
fi

# Build the image with nix unless a tarball was given directly
tarball="${SANDBOX_TARBALL:-}"
if [[ -z "$tarball" ]]; then
  if ! command -v nix >/dev/null 2>&1; then
    echo "error: no nix and no SANDBOX_TARBALL; nothing to load" >&2
    exit 1
  fi

  echo "Building $image ..."
  tarball="$(cd "$flake_dir" && nix build .#nix-dev-microsandbox-image --no-link --print-out-paths 2>/dev/null | tail -1)"
  if [[ -z "$tarball" ]]; then
    echo "error: nix build failed" >&2
    exit 1
  fi
fi

if [[ ! -f "$tarball" ]]; then
  echo "error: no image tarball at $tarball" >&2
  exit 1
fi

# msb expects a plain tar (not gzip), so decompress when needed
tar_input="$(readlink -f "$tarball")"
case "$tar_input" in
*.gz | *.tgz)
  tar_input="$(mktemp)"
  trap 'rm -f "$tar_input"' EXIT
  gzip -dc "$(readlink -f "$tarball")" >"$tar_input"
  ;;
esac

echo "Loading image '$image' ..."
msb image load -i "$tar_input" -t "$image"
