#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

env_path_for() {
  local env_name="${1:-}"

  if [ -z "${env_name}" ]; then
    echo "${PROJECT_ROOT}/.env"
    return 0
  fi

  if [[ "${env_name}" = /* ]] || [[ "${env_name}" = */* ]]; then
    if [[ "${env_name}" = /* ]]; then
      echo "${env_name}"
    else
      echo "${PROJECT_ROOT}/${env_name}"
    fi
    return 0
  fi

  echo "${PROJECT_ROOT}/env.local/${env_name}.env"
}

compose_with_env() {
  local env_file

  env_file="$(env_path_for "${ENV:-}")"

  if [ ! -f "${env_file}" ]; then
    echo "[ERROR] env file was not found: ${env_file}" >&2
    echo "Run ./scripts/init_env.sh <BASE_IMAGE> <HOST_CODE_DIR> first." >&2
    return 1
  fi

  cd "${PROJECT_ROOT}"
  docker compose --env-file "${env_file}" "$@"
}
