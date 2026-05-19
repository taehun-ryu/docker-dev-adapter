alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias vi='vim'
alias sb='source ~/.bashrc'

edit_bashrc() {
  "${EDITOR:-vim}" ~/.bashrc
}
alias eb='edit_bashrc'

append_path_unique() {
  local variable_name="$1"
  local path_value="$2"
  local current_value="${!variable_name:-}"

  if [ -z "${current_value}" ]; then
    export "${variable_name}=${path_value}"
    return
  fi

  case ":${current_value}:" in
    *":${path_value}:"*) ;;
    *)
      export "${variable_name}=${current_value}:${path_value}"
      ;;
  esac
}

if [ -d /usr/include/opencv4 ]; then
  append_path_unique CPLUS_INCLUDE_PATH /usr/include/opencv4
fi
