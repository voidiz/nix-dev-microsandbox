#!/usr/bin/env bash
# Boot an isolated dev sandbox with microsandbox (msb).
#
# Requires `msb` in $PATH and the sandbox OCI image loaded in msb (see
# load-image.sh).
#
# Usage:
#   ./run-sandbox.sh                                      # interactive bash
#   ./run-sandbox.sh -- pnpm dev                          # command in the VM
#   ./run-sandbox.sh -p 5173:5173 -m 2G -- pnpm dev       # set msb flags
#   nix run ".#ndm-run" -- -p 5173:5173 -- pnpm dev       # same via the flake
#
# Mounts the current directory at /workspace (override with SANDBOX_WORKSPACE)
# and copies configs (~/.pi, ~/.kiro) from the host.
set -euo pipefail

image="${SANDBOX_IMAGE:-nix-dev-microsandbox-image:latest}"
workspace="${SANDBOX_WORKSPACE:-$(pwd)}"

if ! command -v msb >/dev/null 2>&1; then
  echo "error: 'msb' not found on PATH" >&2
  exit 1
fi

if ! msb image ls 2>/dev/null | grep -q "^$image"; then
  echo "error: image '$image' is not loaded in msb" >&2
  exit 1
fi

# Split args: everything before the first `--` is forwarded to msb, everything
# after it runs inside the VM.
msb_flags=()
vm_cmd=()
after_dd=0
for arg in "$@"; do
  if [[ $after_dd -eq 1 ]]; then
    vm_cmd+=("$arg")
  elif [[ "$arg" == "--" ]]; then
    after_dd=1
  else
    msb_flags+=("$arg")
  fi
done

run=(
  msb run "$image"
  "${msb_flags[@]}"
  --entrypoint /root/entrypoint.sh
  -w /workspace
  -v "$workspace:/workspace"
)

# Seed configs from host machine
for seed in ".pi" ".kiro" ".local/share/kiro-cli"; do
  if [[ -d "$HOME/$seed" ]]; then
    run+=(--copy-dir "$HOME/$seed:/root/$seed")
  fi
done

# Mount a named value for docker data (see
# https://docs.microsandbox.dev/recipes/docker/docker-in-sandbox)
run+=(--mount-named "${SANDBOX_DOCKER_VOLUME:-docker-data}:/var/lib/docker:kind=disk,size=${SANDBOX_DOCKER_SIZE:-10G}")

tty_override=0
for flag in "${msb_flags[@]}"; do
  case "$flag" in
  -t | --tty | --no-tty) tty_override=1 ;;
  esac
done

# Allocate a tty if in a terminal and the user hasn't set the option themselves
if [[ -t 0 && $tty_override -eq 0 ]]; then
  run+=(-t)
fi

if [[ ${#vm_cmd[@]} -eq 0 ]]; then
  exec "${run[@]}"
else
  exec "${run[@]}" -- "${vm_cmd[@]}"
fi
