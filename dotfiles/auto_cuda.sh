path_prepend_unique() {
  local variable_name="$1"
  local path_value="$2"
  local current_value="${!variable_name:-}"

  [ -d "${path_value}" ] || return 0

  if [ -z "${current_value}" ]; then
    export "${variable_name}=${path_value}"
    return 0
  fi

  case ":${current_value}:" in
    *":${path_value}:"*) ;;
    *)
      export "${variable_name}=${path_value}:${current_value}"
      ;;
  esac
}

python_for_cuda_probe() {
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

pytorch_cuda_root() {
  local python_bin
  local cuda_version
  local candidate

  if ! python_bin="$(python_for_cuda_probe)"; then
    return 1
  fi

  cuda_version="$("${python_bin}" - <<'PY' 2>/dev/null || true
try:
    import torch
    print(torch.version.cuda or "")
except Exception:
    print("")
PY
)"

  [ -n "${cuda_version}" ] || return 1

  for candidate in \
    "/usr/local/cuda-${cuda_version}" \
    "/usr/local/cuda-${cuda_version%.*}" \
    /usr/local/cuda
  do
    if [ -d "${candidate}" ]; then
      echo "${candidate}"
      return 0
    fi
  done

  return 1
}

highest_cuda_root() {
  local candidate

  candidate="$(
    find /usr/local -maxdepth 1 -type d -name 'cuda-*' 2>/dev/null \
      | sort -V \
      | tail -n 1
  )"

  if [ -n "${candidate}" ] && [ -d "${candidate}" ]; then
    echo "${candidate}"
    return 0
  fi

  return 1
}

detect_cuda_root() {
  local candidate

  for candidate in "${CUDA_ROOT:-}" "${CUDA_HOME:-}" "${CUDA_PATH:-}"; do
    if [ -n "${candidate}" ] && [ -d "${candidate}" ]; then
      echo "${candidate}"
      return 0
    fi
  done

  if candidate="$(pytorch_cuda_root)"; then
    echo "${candidate}"
    return 0
  fi

  if [ -d /usr/local/cuda ]; then
    echo /usr/local/cuda
    return 0
  fi

  if candidate="$(highest_cuda_root)"; then
    echo "${candidate}"
    return 0
  fi

  return 1
}

do_cuda() {
  local silent=false
  local selected_root

  if [ "${1:-}" = "--silent" ]; then
    silent=true
  fi

  if ! selected_root="$(detect_cuda_root)"; then
    if [ "${silent}" = false ]; then
      echo "CUDA directory was not found. CUDA environment was not modified."
    fi
    return 0
  fi

  export CUDA_ROOT="${selected_root}"
  export CUDA_HOME="${selected_root}"
  export CUDA_PATH="${selected_root}"
  export CUDADIR="${selected_root}"

  path_prepend_unique PATH "${selected_root}/bin"
  path_prepend_unique LD_LIBRARY_PATH "${selected_root}/lib64"
  path_prepend_unique LD_LIBRARY_PATH "${selected_root}/lib"

  if [ "${silent}" = false ]; then
    echo "CUDA root: ${selected_root}"
    if command -v nvcc >/dev/null 2>&1; then
      nvcc --version
    fi
  fi
}
