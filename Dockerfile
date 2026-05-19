ARG BASE_IMAGE=ubuntu:22.04
FROM ${BASE_IMAGE}

SHELL ["/bin/bash", "-lc"]

ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000
ARG CONTAINER_WORKSPACE_DIR=/home/dev/workspace
ARG INSTALL_ROS=auto
ARG ROS_DISTRO=
ARG NODE_MAJOR=22

ENV DEBIAN_FRONTEND=noninteractive
ENV CONTAINER_WORKSPACE_DIR=${CONTAINER_WORKSPACE_DIR}
ENV CONDA_DIR=/opt/conda
ENV PATH=${CONDA_DIR}/bin:${PATH}

RUN apt-get update \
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
    tmux \
    vim \
    wget \
    xauth \
 && locale-gen en_US.UTF-8 \
 && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash - \
 && apt-get install -y --no-install-recommends nodejs \
 && npm install -g @openai/codex \
 && npm cache clean --force \
 && codex --version \
 && rm -rf /var/lib/apt/lists/*

RUN if [ "${INSTALL_ROS}" = "true" ] || [ "${INSTALL_ROS}" = "auto" ]; then \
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
          rm -rf /var/lib/apt/lists/*; \
        fi; \
      fi; \
    fi

COPY envs /opt/docker-dev-adapter/envs

RUN python3 -m pip install --no-cache-dir -r /opt/docker-dev-adapter/envs/requirements.txt \
 || python3 -m pip install --break-system-packages --no-cache-dir -r /opt/docker-dev-adapter/envs/requirements.txt

RUN if ! command -v conda >/dev/null 2>&1; then \
      curl -fsSL "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh" -o /tmp/miniforge.sh \
      && bash /tmp/miniforge.sh -b -p "${CONDA_DIR}" \
      && rm /tmp/miniforge.sh; \
    fi \
 && (conda env create -f /opt/docker-dev-adapter/envs/environment.yml \
     || conda env update -f /opt/docker-dev-adapter/envs/environment.yml --prune) \
 && conda run -n ai3d python -m pip install --no-cache-dir -r /opt/docker-dev-adapter/envs/requirements.txt \
 && conda clean -afy

RUN if ! getent group "${USER_GID}" >/dev/null; then \
      groupadd --gid "${USER_GID}" "${USERNAME}"; \
    fi \
 && if ! id -u "${USERNAME}" >/dev/null 2>&1; then \
      useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash "${USERNAME}"; \
    fi \
 && mkdir -p "/home/${USERNAME}" "${CONTAINER_WORKSPACE_DIR}" "${CONDA_DIR}" \
 && chown -R "${USER_UID}:${USER_GID}" "/home/${USERNAME}" "${CONTAINER_WORKSPACE_DIR}" "${CONDA_DIR}" /opt/docker-dev-adapter \
 && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}" \
 && chmod 0440 "/etc/sudoers.d/${USERNAME}"

COPY dotfiles/container.bashrc /tmp/dotfiles/container.bashrc
COPY dotfiles/aliases.common.sh /tmp/dotfiles/aliases.common.sh
COPY dotfiles/auto_ros.sh /tmp/dotfiles/auto_ros.sh
COPY dotfiles/auto_conda.sh /tmp/dotfiles/auto_conda.sh
COPY dotfiles/auto_cuda.sh /tmp/dotfiles/auto_cuda.sh

RUN install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/container.bashrc "/home/${USERNAME}/.bashrc" \
 && install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/aliases.common.sh "/home/${USERNAME}/.aliases.common.sh" \
 && install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/auto_ros.sh "/home/${USERNAME}/.auto_ros.sh" \
 && install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/auto_conda.sh "/home/${USERNAME}/.auto_conda.sh" \
 && install -m 0644 -o "${USER_UID}" -g "${USER_GID}" /tmp/dotfiles/auto_cuda.sh "/home/${USERNAME}/.auto_cuda.sh" \
 && rm -rf /tmp/dotfiles

USER ${USERNAME}
WORKDIR ${CONTAINER_WORKSPACE_DIR}

CMD ["bash"]
