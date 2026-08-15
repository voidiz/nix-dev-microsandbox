#!/bin/bash

set -euo pipefail

if [[ -x /root/docker-up ]]; then
  /root/docker-up >/dev/null 2>&1 || true
fi

exec "$@"
