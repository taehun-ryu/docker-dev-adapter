#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [ -f "${PROJECT_ROOT}/.env" ]; then
  set -a
  # shellcheck disable=SC1090
  . "${PROJECT_ROOT}/.env"
  set +a
fi

usage() {
  echo "Usage: $0 [flags(v,d,e)] -- <image> <container_name> [docker run args...]"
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

require_value() {
  local flag="$1"
  local value="${2:-}"

  if [ -z "${value}" ]; then
    echo "[ERROR] ${flag} requires a value."
    usage
    exit 1
  fi
}

EXTRA_VOLUMES=()
EXTRA_DEVICES=()
EXTRA_ENVS=()

while [ "$#" -gt 0 ]; do
  if [ "$1" = "--" ]; then
    shift
    break
  fi

  if [ "$1" = "-v" ] || [ "$1" = "--volume" ]; then
    require_value "$1" "${2:-}"
    EXTRA_VOLUMES+=("--volume=$2")
    shift 2
    continue
  fi

  if [ "$1" = "-d" ] || [ "$1" = "--device" ]; then
    require_value "$1" "${2:-}"
    EXTRA_DEVICES+=("--device=$2")
    shift 2
    continue
  fi

  if [ "$1" = "-e" ] || [ "$1" = "--env" ]; then
    require_value "$1" "${2:-}"
    EXTRA_ENVS+=("--env=$2")
    shift 2
    continue
  fi

  echo "[ERROR] Unknown option before --: $1"
  usage
  exit 1
done

if [ "$#" -lt 2 ]; then
  usage
  exit 1
fi

IMAGE="$1"
CONTAINER_NAME_ARG="$2"
shift 2
EXTRA_ARGS=("$@")

USERNAME="${USERNAME:-$(id -un)}"
CONTAINER_HOME="/home/${USERNAME}"
HOST_DATASETS_DIR="${HOST_DATASETS_DIR:-${HOME}/datasets}"
CONTAINER_DATASETS_DIR="${CONTAINER_DATASETS_DIR:-${CONTAINER_HOME}/datasets}"
XAUTHORITY_PATH="${XAUTHORITY_PATH:-$(detect_xauthority)}"
HOST_GITCONFIG_PATH="${HOST_GITCONFIG_PATH:-$(detect_gitconfig)}"
CONTAINER_XAUTHORITY="${CONTAINER_HOME}/.Xauthority"

mkdir -p "${HOST_DATASETS_DIR}"

COMMON_VOLUMES=(
  "--volume=/tmp/.X11-unix:/tmp/.X11-unix:rw"
  "--volume=${XAUTHORITY_PATH}:${CONTAINER_XAUTHORITY}:ro"
  "--volume=${HOST_GITCONFIG_PATH}:${CONTAINER_HOME}/.gitconfig:ro"
  "--volume=${HOST_DATASETS_DIR}:${CONTAINER_DATASETS_DIR}:rw"
)

COMMON_ENVS=(
  "--env=DISPLAY=${DISPLAY:-:0}"
  "--env=XAUTHORITY=${CONTAINER_XAUTHORITY}"
  "--env=QT_X11_NO_MITSHM=1"
  "--env=NVIDIA_DRIVER_CAPABILITIES=all"
)

if [ -n "${ROS_DISTRO:-}" ]; then
  COMMON_ENVS+=("--env=ROS_DISTRO=${ROS_DISTRO}")
fi

if [ -n "${ROS_WS:-}" ]; then
  COMMON_ENVS+=("--env=ROS_WS=${ROS_WS}")
fi

if [ -n "${ROS_DOMAIN_ID:-}" ]; then
  COMMON_ENVS+=("--env=ROS_DOMAIN_ID=${ROS_DOMAIN_ID}")
fi

if [ -n "${CUDA_ROOT:-}" ]; then
  COMMON_ENVS+=("--env=CUDA_ROOT=${CUDA_ROOT}")
fi

COMMON_DEVICES=()
for dev in /dev/video*; do
  [ -e "${dev}" ] && COMMON_DEVICES+=("--device=${dev}")
done

if command -v xhost >/dev/null 2>&1; then
  xhost +si:localuser:"$(id -un)" >/dev/null || true
fi

docker run -it \
  --name="${CONTAINER_NAME_ARG}" \
  --net=host \
  --ipc=host \
  --privileged \
  --gpus all \
  "${COMMON_VOLUMES[@]}" \
  "${EXTRA_VOLUMES[@]}" \
  "${COMMON_DEVICES[@]}" \
  "${EXTRA_DEVICES[@]}" \
  "${COMMON_ENVS[@]}" \
  "${EXTRA_ENVS[@]}" \
  "${IMAGE}" \
  "${EXTRA_ARGS[@]}"
