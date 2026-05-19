detect_ros_distro() {
  local candidate

  if [ -n "${ROS_DISTRO:-}" ] && [ -f "/opt/ros/${ROS_DISTRO}/setup.bash" ]; then
    echo "${ROS_DISTRO}"
    return 0
  fi

  for candidate in humble jazzy iron rolling foxy galactic; do
    if [ -f "/opt/ros/${candidate}/setup.bash" ]; then
      echo "${candidate}"
      return 0
    fi
  done

  return 1
}

source_if_exists() {
  local path="$1"

  if [ -f "${path}" ]; then
    . "${path}"
  fi
}

source_ros_workspaces() {
  local setup_file

  shopt -s nullglob
  for setup_file in "$HOME"/*_ws/install/local_setup.bash; do
    source_if_exists "${setup_file}"
  done
  shopt -u nullglob
}

source_ros_completions() {
  source_if_exists /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash
  source_if_exists /usr/share/colcon_cd/function/colcon_cd.sh
  source_if_exists /usr/share/vcstool-completion/vcs.bash
}

ros_workspace_dir() {
  echo "$HOME/${ROS_WS:-ros2_ws}"
}

rosws() {
  cd "$(ros_workspace_dir)"
}

cw() {
  cd "$(ros_workspace_dir)"
}

cs() {
  cd "$(ros_workspace_dir)/src"
}

cb() {
  local ws

  ws="$(ros_workspace_dir)"
  mkdir -p "${ws}"
  (
    cd "${ws}"
    colcon build "$@"
  )
}

cbp() {
  if [ "$#" -eq 0 ]; then
    echo "Usage: cbp <package> [package...]"
    return 1
  fi

  cb --packages-select "$@"
}

cbu() {
  if [ "$#" -eq 0 ]; then
    echo "Usage: cbu <package> [package...]"
    return 1
  fi

  cb --packages-up-to "$@"
}

ct() {
  local ws

  ws="$(ros_workspace_dir)"
  (
    cd "${ws}"
    colcon test "$@"
  )
}

ctp() {
  if [ "$#" -eq 0 ]; then
    echo "Usage: ctp <package> [package...]"
    return 1
  fi

  ct --packages-select "$@"
}

ctr() {
  local ws

  ws="$(ros_workspace_dir)"
  (
    cd "${ws}"
    colcon test-result --verbose "$@"
  )
}

sis() {
  local ws

  ws="$(ros_workspace_dir)"
  source_if_exists "${ws}/install/local_setup.bash"
}

do_ros() {
  local distro

  if ! distro="$(detect_ros_distro)"; then
    echo "[ERROR] No ROS installation was found under /opt/ros."
    return 1
  fi

  source "/opt/ros/${distro}/setup.bash"

  export ROS_DISTRO="${distro}"
  export ROS_WS="${ROS_WS:-ros2_ws}"
  export ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-17}"
  export RMW_IMPLEMENTATION="${RMW_IMPLEMENTATION:-rmw_fastrtps_cpp}"

  source_ros_workspaces
  source_ros_completions

  alias ccd='cd ~/.ros/log'
  alias rt='ros2 topic list'
  alias re='ros2 topic echo'
  alias rn='ros2 node list'
  alias rqt='rqt'
  alias af='ament_flake8'
  alias ac='ament_cpplint'
  alias testpub='ros2 topic pub /chatter std_msgs/msg/String "{data: hello}"'
  alias testsub='ros2 topic echo /chatter'
  alias testpubimg='ros2 topic pub /image sensor_msgs/msg/Image "{}"'
  alias testsubimg='ros2 topic echo /image'
  alias killgazebo='killall -9 gazebo gzserver gzclient 2>/dev/null || true'

  export RCUTILS_CONSOLE_OUTPUT_FORMAT='[{severity}]: {message}'
  export RCUTILS_COLORIZED_OUTPUT=1
  export RCUTILS_LOGGING_USE_STDOUT=0
  export RCUTILS_LOGGING_BUFFERED_STREAM=1

  PS1='\[\e[0;36m\][${ROS_WS}]\[\e[m\]\u@\h:\[\e[0;31m\]\w\[\e[m\]$ '

  echo "ROS ${ROS_DISTRO} is enabled. Workspace: $(ros_workspace_dir)"
}
