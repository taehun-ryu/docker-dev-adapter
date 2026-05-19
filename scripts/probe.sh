#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# shellcheck disable=SC1091
. "${PROJECT_ROOT}/scripts/compose_env.sh"

compose_with_env exec dev bash /opt/docker-dev-adapter/scripts/probe_env.sh
