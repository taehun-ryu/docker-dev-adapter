find_conda_base() {
  local candidate

  if command -v conda >/dev/null 2>&1; then
    candidate="$(conda info --base 2>/dev/null || true)"
    if [ -n "${candidate}" ] && [ -d "${candidate}" ]; then
      echo "${candidate}"
      return 0
    fi
  fi

  for candidate in \
    /opt/conda \
    /usr/local/conda \
    "$HOME/miniconda3" \
    "$HOME/anaconda3" \
    /root/miniconda3 \
    /root/anaconda3
  do
    if [ -d "${candidate}" ]; then
      echo "${candidate}"
      return 0
    fi
  done

  return 1
}

do_conda() {
  local env_name="${1:-}"
  local conda_base

  if ! conda_base="$(find_conda_base)"; then
    echo "[ERROR] conda was not found in this container."
    return 1
  fi

  if [ -f "${conda_base}/etc/profile.d/conda.sh" ]; then
    . "${conda_base}/etc/profile.d/conda.sh"
  else
    export PATH="${conda_base}/bin:${PATH}"
  fi

  if [ -n "${env_name}" ]; then
    conda activate "${env_name}"
  else
    conda activate
  fi

  echo "Conda is enabled: ${CONDA_DEFAULT_ENV:-base}"
}
