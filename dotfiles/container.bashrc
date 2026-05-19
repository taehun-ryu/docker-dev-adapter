# ~/.bashrc for adapted development containers.

case $- in
  *i*) ;;
  *) return ;;
esac

HISTCONTROL=ignoreboth
HISTSIZE=5000
HISTFILESIZE=10000
HISTTIMEFORMAT="%m-%d %H:%M "
shopt -s histappend
shopt -s checkwinsize

case "$TERM" in
  xterm-color|*-256color)
    color_prompt=yes
    ;;
esac

if [ -x /usr/bin/dircolors ]; then
  test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
  alias ls='ls --color=auto'
  alias grep='grep --color=auto'
  alias fgrep='fgrep --color=auto'
  alias egrep='egrep --color=auto'
fi

if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

if [ "$color_prompt" = yes ]; then
  PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
  PS1='\u@\h:\w\$ '
fi
unset color_prompt

[ -f ~/.aliases.common.sh ] && . ~/.aliases.common.sh
[ -f ~/.auto_ros.sh ] && . ~/.auto_ros.sh
[ -f ~/.auto_conda.sh ] && . ~/.auto_conda.sh
[ -f ~/.auto_cuda.sh ] && . ~/.auto_cuda.sh

if declare -F do_cuda >/dev/null 2>&1; then
  do_cuda --silent || true
fi
