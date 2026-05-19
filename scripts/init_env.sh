#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_DIR="${PROJECT_ROOT}/env.local"
ACTIVE_ENV_LINK="${PROJECT_ROOT}/.env"

DEFAULT_BASE_IMAGE="nvidia/cuda:12.4.1-cudnn-devel-ubuntu22.04"
BASE_IMAGE_INPUT="${DEFAULT_BASE_IMAGE}"
HOST_CODE_DIR_INPUT=""
FORCE=false

while [ "$#" -gt 0 ]; do
  case "$1" in
    --force)
      FORCE=true
      shift
      ;;
    *)
      if [[ "$1" = /* ]] || [[ "$1" = .* ]] || [ -d "$1" ]; then
        if [ -n "${HOST_CODE_DIR_INPUT}" ]; then
          echo "[ERROR] HOST_CODE_DIR was provided more than once: $1"
          echo "Usage: ./scripts/init_env.sh [BASE_IMAGE] [HOST_CODE_DIR] [--force]"
          exit 1
        fi
        HOST_CODE_DIR_INPUT="$1"
        shift
      elif [ "${BASE_IMAGE_INPUT}" = "${DEFAULT_BASE_IMAGE}" ]; then
        BASE_IMAGE_INPUT="$1"
        shift
      else
        echo "[ERROR] Unknown argument: $1"
        echo "Usage: ./scripts/init_env.sh [BASE_IMAGE] [HOST_CODE_DIR] [--force]"
        exit 1
      fi
      ;;
  esac
done

sanitize_name() {
  local value="$1"

  echo "${value}" \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E 's/[^a-z0-9_.-]+/-/g' \
    | sed -E 's/^-+|-+$//g'
}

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

detect_gitconfig() {
  if [ -n "${HOST_GITCONFIG_PATH:-}" ] && [ -f "${HOST_GITCONFIG_PATH}" ]; then
    echo "${HOST_GITCONFIG_PATH}"
    return 0
  fi

  if [ -f "${HOME}/.gitconfig" ]; then
    echo "${HOME}/.gitconfig"
    return 0
  fi

  mkdir -p "${PROJECT_ROOT}/.cache"
  touch "${PROJECT_ROOT}/.cache/empty.gitconfig"
  echo "${PROJECT_ROOT}/.cache/empty.gitconfig"
}

USERNAME="${USERNAME:-$(id -un)}"
USER_UID="${USER_UID:-$(id -u)}"
USER_GID="${USER_GID:-$(id -g)}"
IMAGE_USERNAME="$(sanitize_name "${USERNAME}")"

if [ -n "${HOST_CODE_DIR_INPUT}" ]; then
  HOST_WORKSPACE_DIR="$(realpath -m "${HOST_CODE_DIR_INPUT}")"
else
  HOST_WORKSPACE_DIR="${HOST_WORKSPACE_DIR:-${HOME}/workspace}"
  HOST_WORKSPACE_DIR="$(realpath -m "${HOST_WORKSPACE_DIR}")"
fi

PROJECT_NAME="${PROJECT_NAME:-$(basename "${HOST_WORKSPACE_DIR}")}"
PROJECT_NAME="$(sanitize_name "${PROJECT_NAME}")"
ENV_FILE="${ENV_DIR}/${PROJECT_NAME}.env"

ADAPTED_IMAGE="${ADAPTED_IMAGE:-${IMAGE_USERNAME}/${PROJECT_NAME}-adapted:latest}"
CONTAINER_NAME="${CONTAINER_NAME:-${PROJECT_NAME}-dev}"
HOST_DATASETS_DIR="${HOST_DATASETS_DIR:-${HOME}/datasets}"
HOST_GITCONFIG_PATH="$(detect_gitconfig)"
CONTAINER_WORKSPACE_DIR="${CONTAINER_WORKSPACE_DIR:-/home/${USERNAME}/workspace}"
CONTAINER_DATASETS_DIR="${CONTAINER_DATASETS_DIR:-/home/${USERNAME}/datasets}"
ROS_WS="${ROS_WS:-ros2_ws}"
ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-17}"
ROS_DISTRO="${ROS_DISTRO:-}"
INSTALL_ROS="${INSTALL_ROS:-auto}"
INSTALL_CERES="${INSTALL_CERES:-auto}"
INSTALL_PANGOLIN="${INSTALL_PANGOLIN:-auto}"
CUDA_ROOT="${CUDA_ROOT:-}"
XAUTHORITY_PATH="${XAUTHORITY_PATH:-$(detect_xauthority)}"
NODE_MAJOR="${NODE_MAJOR:-22}"

mkdir -p "${HOST_WORKSPACE_DIR}"
mkdir -p "${HOST_DATASETS_DIR}"
mkdir -p "${ENV_DIR}"

if [ -f "${ENV_FILE}" ] && [ "${FORCE}" != true ]; then
  ln -sfn "env.local/${PROJECT_NAME}.env" "${ACTIVE_ENV_LINK}"
  echo "Env file already exists and was not overwritten:"
  echo "${ENV_FILE}"
  echo
  echo "Active env: ${ACTIVE_ENV_LINK} -> env.local/${PROJECT_NAME}.env"
  echo
  echo "Use --force to regenerate it."
  echo
  cat "${ENV_FILE}"
  exit 0
fi

cat > "${ENV_FILE}" <<EOF
# Docker Dev Adapter env for project: ${PROJECT_NAME}
# Generated on: $(date -Iseconds)
#
# HOST_* values are paths/users on the Ubuntu host machine.
# CONTAINER_* values are paths inside the Docker container.

# Base image and generated Docker names.
BASE_IMAGE=${BASE_IMAGE_INPUT}
PROJECT_NAME=${PROJECT_NAME}

ADAPTED_IMAGE=${ADAPTED_IMAGE}
CONTAINER_NAME=${CONTAINER_NAME}

# Container user. These values mirror the current host user to avoid
# root-owned files in mounted code directories.
USERNAME=${USERNAME}
USER_UID=${USER_UID}
USER_GID=${USER_GID}

# Host-side paths.
# HOST_WORKSPACE_DIR is your git-cloned code repo on the host.
# HOST_DATASETS_DIR is your dataset directory on the host.
# HOST_GITCONFIG_PATH is mounted read-only into the container.
HOST_WORKSPACE_DIR=${HOST_WORKSPACE_DIR}
HOST_DATASETS_DIR=${HOST_DATASETS_DIR}
HOST_GITCONFIG_PATH=${HOST_GITCONFIG_PATH}

# Container-side paths.
# The host code repo appears at CONTAINER_WORKSPACE_DIR in the container.
# The host dataset directory appears at CONTAINER_DATASETS_DIR in the container.
CONTAINER_WORKSPACE_DIR=${CONTAINER_WORKSPACE_DIR}
CONTAINER_DATASETS_DIR=${CONTAINER_DATASETS_DIR}

# ROS settings.
ROS_DISTRO=${ROS_DISTRO}
ROS_WS=${ROS_WS}
ROS_DOMAIN_ID=${ROS_DOMAIN_ID}
INSTALL_ROS=${INSTALL_ROS}

# Common research libraries.
# Values: auto, true, false.
INSTALL_CERES=${INSTALL_CERES}
INSTALL_PANGOLIN=${INSTALL_PANGOLIN}

# CUDA and GUI/X11 settings.
CUDA_ROOT=${CUDA_ROOT}
XAUTHORITY_PATH=${XAUTHORITY_PATH}

# Node.js major version used to install Codex CLI.
NODE_MAJOR=${NODE_MAJOR}
EOF

ln -sfn "env.local/${PROJECT_NAME}.env" "${ACTIVE_ENV_LINK}"

echo "Generated ${ENV_FILE}:"
cat "${ENV_FILE}"
echo
echo "Active env: ${ACTIVE_ENV_LINK} -> env.local/${PROJECT_NAME}.env"
