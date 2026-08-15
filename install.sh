#!/usr/bin/env bash
# Install nix-dev-microsandbox launchers (ndm-run, ndm-load) for non-Nix
# environments.
#
#   ./install.sh
#   or
#   curl -fsSL https://raw.githubusercontent.com/voidiz/nix-dev-microsandbox/main/install.sh | bash
#
#   ./install.sh --uninstall
set -euo pipefail

repo_url="${REPO_URL:-https://github.com/voidiz/nix-dev-microsandbox}"
install_dir="${INSTALL_DIR:-$HOME/.local/share/nix-dev-microsandbox}"
bin_dir="${BIN_DIR:-$HOME/.local/bin}"

usage() {
  cat <<EOF
usage: ${0##*/} [--uninstall] [-h]

Installs nix-dev-microsandbox: clones (or updates) the repo to
  $install_dir
and symlinks the launchers to
  $bin_dir/ndm-run   (run-sandbox.sh)
  $bin_dir/ndm-load  (load-image.sh)

Options:
  --uninstall   remove the symlinks and the cloned repo
  -h, --help    show this help

Environment:
  REPO_URL, INSTALL_DIR, BIN_DIR   override the defaults
EOF
}

uninstall() {
  local removed=0
  for name in ndm-run ndm-load; do
    if [[ -L "$bin_dir/$name" ]]; then
      rm "$bin_dir/$name"
      echo "removed symlink: $bin_dir/$name"
      removed=1
    fi
  done

  if [[ -d "$install_dir/.git" ]]; then
    rm -rf "$install_dir"
    echo "removed install: $install_dir"
    removed=1
  fi

  if ((removed == 0)); then
    echo "nothing to uninstall" >&2
  fi
}

case "${1:-}" in
-h | --help)
  usage
  exit 0
  ;;
--uninstall)
  uninstall
  exit 0
  ;;
"") ;;
*)
  echo "unknown option: $1" >&2
  usage >&2
  exit 1
  ;;
esac

if ! command -v git >/dev/null 2>&1; then
  echo "error: 'git' is required to install from $repo_url" >&2
  exit 1
fi

mkdir -p "$bin_dir"

if [[ -d "$install_dir/.git" ]]; then
  echo "updating $install_dir"
  git -C "$install_dir" pull --ff-only
else
  mkdir -p "$(dirname "$install_dir")"
  git clone "$repo_url" "$install_dir"
fi

ln -sf "$install_dir/run-sandbox.sh" "$bin_dir/ndm-run"
ln -sf "$install_dir/load-image.sh" "$bin_dir/ndm-load"

echo "installed: $bin_dir/ndm-run, $bin_dir/ndm-load"
if [[ ":$PATH:" != *":$bin_dir:"* ]]; then
  echo "warning: $bin_dir is not on your PATH"
fi

if ! command -v msb >/dev/null 2>&1; then
  echo "warning: 'msb' (microsandbox) not found on PATH" >&2
fi
