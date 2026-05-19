#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

detect_xauthority() {
  if [ -n "${XAUTHORITY:-}" ] && [ -f "${XAUTHORITY}" ]; then
    echo "${XAUTHORITY}"
    return 0
  fi

  if [ -f "/run/user/$(id -u)/gdm/Xauthority" ]; then
    echo "/run/user/$(id -u)/gdm/Xauthority"
    return 0
  fi

  echo "${HOME}/.Xauthority"
}

cd "${PROJECT_ROOT}"

export XAUTHORITY_PATH="$(detect_xauthority)"

if command -v xhost >/dev/null 2>&1; then
  xhost +si:localuser:"$(id -un)" >/dev/null || true
fi

# shellcheck disable=SC1091
. "${PROJECT_ROOT}/scripts/compose_env.sh"

compose_with_env up -d dev
compose_with_env exec dev bash
