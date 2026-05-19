# syntax=docker/dockerfile:1.7

ARG BASE_IMAGE=nvidia/cuda:12.4.1-cudnn-devel-ubuntu22.04
FROM ${BASE_IMAGE}

SHELL ["/bin/bash", "-lc"]

ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000
ARG CONTAINER_WORKSPACE_DIR=/home/dev/workspace
ARG INSTALL_ROS=auto
ARG INSTALL_CERES=auto
ARG INSTALL_PANGOLIN=auto
ARG ROS_DISTRO=
ARG NODE_MAJOR=22

ENV DEBIAN_FRONTEND=noninteractive
ENV CONTAINER_WORKSPACE_DIR=${CONTAINER_WORKSPACE_DIR}
ENV CONDA_DIR=/opt/conda
ENV PATH=${CONDA_DIR}/bin:${PATH}

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update \
 && apt-get install -y --no-install-recommends \
    bash-completion \
    build-essential \
    ca-certificates \
    curl \
    git \
    gnupg \
    locales \
    python3 \
    python3-pip \
    python3-venv \
    software-properties-common \
    sudo \
    cmake \
    pkg-config \
    tmux \
    vim \
    wget \
    xauth \
 && locale-gen en_US.UTF-8

COPY packages/apt.txt /opt/docker-dev-adapter/packages/apt.txt

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    if grep -Ev '^[[:space:]]*(#|$)' /opt/docker-dev-adapter/packages/apt.txt >/tmp/apt-packages.txt; then \
      apt-get update \
      && xargs -r apt-get install -y --no-install-recommends < /tmp/apt-packages.txt; \
    fi

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash - \
 && apt-get install -y --no-install-recommends nodejs \
 && npm install -g @openai/codex \
 && npm cache clean --force \
 && codex --version

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    if [ "${INSTALL_ROS}" = "true" ] || [ "${INSTALL_ROS}" = "auto" ]; then \
      if find /opt/ros -mindepth 2 -maxdepth 2 -name setup.bash 2>/dev/null | grep -q .; then \
        echo "ROS already exists under /opt/ros. Skipping ROS installation."; \
      else \
        . /etc/os-release; \
        ros_distro="${ROS_DISTRO}"; \
        if [ -z "${ros_distro}" ]; then \
          case "${VERSION_CODENAME:-}" in \
            focal) ros_distro=foxy ;; \
            jammy) ros_distro=humble ;; \
            noble) ros_distro=jazzy ;; \
            *) ros_distro="" ;; \
          esac; \
        fi; \
        if [ -z "${ros_distro}" ]; then \
          if [ "${INSTALL_ROS}" = "true" ]; then \
            echo "[ERROR] Could not infer ROS distro for Ubuntu ${VERSION_CODENAME:-unknown}." >&2; \
            exit 1; \
          fi; \
          echo "Could not infer ROS distro for Ubuntu ${VERSION_CODENAME:-unknown}. Skipping ROS installation."; \
        else \
          add-apt-repository universe; \
          curl -fsSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg; \
          echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu ${VERSION_CODENAME} main" > /etc/apt/sources.list.d/ros2.list; \
          apt-get update; \
          apt-get install -y --no-install-recommends "ros-${ros_distro}-desktop" python3-colcon-common-extensions python3-argcomplete python3-vcstool; \
        fi; \
      fi; \
    fi

COPY packages/ros.txt /opt/docker-dev-adapter/packages/ros.txt

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    if grep -Ev '^[[:space:]]*(#|$)' /opt/docker-dev-adapter/packages/ros.txt >/tmp/ros-package-names.txt; then \
      ros_distro="${ROS_DISTRO}"; \
      if [ -z "${ros_distro}" ] && [ -d /opt/ros ]; then \
        ros_distro="$(find /opt/ros -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort | head -n 1)"; \
      fi; \
      if [ -z "${ros_distro}" ]; then \
        echo "[ERROR] packages/ros.txt is not empty, but no ROS distro was found." >&2; \
        exit 1; \
      fi; \
      awk -v distro="${ros_distro}" '{ if ($0 ~ /^ros-/) print $0; else print "ros-" distro "-" $0 }' /tmp/ros-package-names.txt >/tmp/ros-packages.txt; \
      apt-get update \
      && xargs -r apt-get install -y --no-install-recommends < /tmp/ros-packages.txt; \
    fi

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    if [ "${INSTALL_CERES}" = "true" ] || [ "${INSTALL_CERES}" = "auto" ]; then \
      if [ -d /usr/include/ceres ] || pkg-config --exists ceres-solver 2>/dev/null; then \
        echo "Ceres already exists. Skipping Ceres installation."; \
      else \
        apt-get update; \
        if apt-cache show libceres-dev >/dev/null 2>&1; then \
          apt-get install -y --no-install-recommends libceres-dev; \
        elif [ "${INSTALL_CERES}" = "true" ]; then \
          echo "[ERROR] libceres-dev was not found in apt repositories." >&2; \
          exit 1; \
        else \
          echo "libceres-dev was not found in apt repositories. Skipping Ceres installation."; \
        fi; \
      fi; \
    fi

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    --mount=type=cache,target=/tmp/pangolin-cache,sharing=locked \
    if [ "${INSTALL_PANGOLIN}" = "true" ] || [ "${INSTALL_PANGOLIN}" = "auto" ]; then \
      if [ -d /usr/include/pangolin ] || [ -f /usr/local/lib/cmake/Pangolin/PangolinConfig.cmake ] || pkg-config --exists pangolin 2>/dev/null; then \
        echo "Pangolin already exists. Skipping Pangolin installation."; \
      else \
        apt-get update; \
        if apt-cache show libpangolin-dev >/dev/null 2>&1; then \
          apt-get install -y --no-install-recommends libpangolin-dev; \
        else \
          apt-get install -y --no-install-recommends cmake ninja-build pkg-config libgl1-mesa-dev libglew-dev libeigen3-dev libpython3-dev libepoxy-dev; \
          if [ ! -d /tmp/pangolin-cache/Pangolin/.git ]; then \
            rm -rf /tmp/pangolin-cache/Pangolin; \
            git clone --depth 1 https://github.com/stevenlovegrove/Pangolin.git /tmp/pangolin-cache/Pangolin; \
          fi; \
          cmake -S /tmp/pangolin-cache/Pangolin -B /tmp/pangolin-build -G Ninja \
            -DCMAKE_BUILD_TYPE=Release \
            -DBUILD_EXAMPLES=OFF \
            -DBUILD_TESTS=OFF \
            -DBUILD_TOOLS=OFF; \
          cmake --build /tmp/pangolin-build; \
          cmake --install /tmp/pangolin-build; \
          rm -rf /tmp/pangolin-build; \
        fi; \
      fi; \
    fi

COPY envs/environment.yml /opt/docker-dev-adapter/envs/environment.yml

RUN --mount=type=cache,target=/tmp/conda-pkgs,sharing=locked \
    if ! command -v conda >/dev/null 2>&1; then \
      curl -fsSL "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh" -o /tmp/miniforge.sh \
      && bash /tmp/miniforge.sh -b -p "${CONDA_DIR}" \
      && rm /tmp/miniforge.sh; \
    fi \
 && (CONDA_PKGS_DIRS=/tmp/conda-pkgs conda env create -f /opt/docker-dev-adapter/envs/environment.yml \
     || CONDA_PKGS_DIRS=/tmp/conda-pkgs conda env update -f /opt/docker-dev-adapter/envs/environment.yml --prune)

COPY envs/requirements.txt /opt/docker-dev-adapter/envs/requirements.txt

RUN --mount=type=cache,target=/root/.cache/pip,sharing=locked \
    python3 -m pip install -r /opt/docker-dev-adapter/envs/requirements.txt \
 || python3 -m pip install --break-system-packages -r /opt/docker-dev-adapter/envs/requirements.txt

RUN --mount=type=cache,target=/root/.cache/pip,sharing=locked \
    conda run -n ai3d python -m pip install -r /opt/docker-dev-adapter/envs/requirements.txt

RUN if ! getent group "${USER_GID}" >/dev/null; then \
      groupadd --gid "${USER_GID}" "${USERNAME}"; \
    fi \
 && if ! id -u "${USERNAME}" >/dev/null 2>&1; then \
      useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash "${USERNAME}"; \
    fi \
 && mkdir -p "/home/${USERNAME}" "${CONTAINER_WORKSPACE_DIR}" "${CONDA_DIR}" /opt/docker-dev-adapter \
 && chown -R "${USER_UID}:${USER_GID}" "/home/${USERNAME}" "${CONTAINER_WORKSPACE_DIR}" "${CONDA_DIR}" /opt/docker-dev-adapter \
 && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}" \
 && chmod 0440 "/etc/sudoers.d/${USERNAME}"

COPY dotfiles/container.bashrc /tmp/dotfiles/container.bashrc
COPY dotfiles/aliases.common.sh /tmp/dotfiles/aliases.common.sh
COPY dotfiles/auto_ros.sh /tmp/dotfiles/auto_ros.sh
COPY dotfiles/auto_conda.sh /tmp/dotfiles/auto_conda.sh
COPY dotfiles/auto_cuda.sh /tmp/dotfiles/auto_cuda.sh
COPY scripts/probe_env.sh /tmp/scripts/probe_env.sh

RUN install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/container.bashrc "/home/${USERNAME}/.bashrc" \
 && install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/aliases.common.sh "/home/${USERNAME}/.aliases.common.sh" \
 && install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/auto_ros.sh "/home/${USERNAME}/.auto_ros.sh" \
 && install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/auto_conda.sh "/home/${USERNAME}/.auto_conda.sh" \
 && install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/auto_cuda.sh "/home/${USERNAME}/.auto_cuda.sh" \
 && install -d -m 0755 -o "${USER_UID}" -g "${USER_GID}" /opt/docker-dev-adapter/scripts \
 && install -m 0755 -o "${USER_UID}" -g "${USER_GID}" /tmp/scripts/probe_env.sh /opt/docker-dev-adapter/scripts/probe_env.sh \
 && rm -rf /tmp/dotfiles

USER ${USERNAME}
WORKDIR ${CONTAINER_WORKSPACE_DIR}

CMD ["bash"]
