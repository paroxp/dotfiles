#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# History: keep plenty, skip duplicates and lines starting with a space, and
# append on exit instead of overwriting what other shells saved
HISTSIZE=50000
HISTFILESIZE=$HISTSIZE
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend

# Homebrew on macOS; the installer normally writes this to a login profile
if ! command -v brew >/dev/null 2>&1; then
    if [ -x /opt/homebrew/bin/brew ]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [ -x /usr/local/bin/brew ]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi
fi

# Fallback prompt for machines without starship
PS1='[\u@\h \W]\$ '

if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi
if command -v fzf >/dev/null 2>&1; then
    # shellcheck source=/dev/null
    source <(fzf --bash)
fi

# Shared with zsh: PATH, GnuPG, aliases, environment, tmux picker
# shellcheck source=.config/shell/common.sh
source ~/.config/shell/common.sh
