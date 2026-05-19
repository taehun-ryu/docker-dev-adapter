#!/usr/bin/env bash
set -euo pipefail

section() {
  echo
  echo "## $1"
}

python_bin() {
  if command -v python3 >/dev/null 2>&1; then
    command -v python3
    return 0
  fi

  if command -v python >/dev/null 2>&1; then
    command -v python
    return 0
  fi

  return 1
}

section "OS"
if [ -f /etc/os-release ]; then
  cat /etc/os-release
else
  uname -a
fi

section "User"
id
whoami

section "Python"
if py="$(python_bin)"; then
  echo "python: ${py}"
  "${py}" --version
else
  echo "python: not found"
fi

section "Conda"
if command -v conda >/dev/null 2>&1; then
  command -v conda
  conda --version
  conda info --base || true
else
  echo "conda: not found"
fi

section "ROS"
find /opt/ros -maxdepth 1 -mindepth 1 -type d -printf '%f\n' 2>/dev/null || true

section "CUDA"
find /usr/local -maxdepth 1 -type d -name 'cuda*' -printf '%p\n' 2>/dev/null || true
if command -v nvcc >/dev/null 2>&1; then
  nvcc --version
else
  echo "nvcc: not found"
fi

section "NVIDIA"
if command -v nvidia-smi >/dev/null 2>&1; then
  nvidia-smi
else
  echo "nvidia-smi: not found"
fi

section "PyTorch"
if py="$(python_bin)"; then
  "${py}" - <<'PY' || true
try:
    import torch
    print("torch:", torch.__version__)
    print("torch.version.cuda:", torch.version.cuda)
except Exception as exc:
    print("PyTorch not available:", exc)
PY
fi

section "Important Environment"
for name in PATH LD_LIBRARY_PATH CUDA_ROOT CUDA_HOME CUDA_PATH ROS_DISTRO ROS_WS; do
  printf '%s=%s\n' "${name}" "${!name:-}"
done
