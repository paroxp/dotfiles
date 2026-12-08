# Shared by bash and zsh; sourced at the end of ~/.bashrc and
# ~/.config/zsh/.zshrc. fish has its own equivalents in ~/.config/fish/.

# asdf: put its shims first on PATH, as conf.d/asdf.fish does for fish
asdf_shims="${ASDF_DATA_DIR:-$HOME/.asdf}/shims"
case ":$PATH:" in
  *":$asdf_shims:"*) ;;
  *) export PATH="$asdf_shims:$PATH" ;;
esac
unset asdf_shims

alias config="git --git-dir=${HOME}/.dotfiles/ --work-tree=${HOME}"
alias grep='grep --color=auto'
alias ping='ping -c 5'

# GNU ls (Linux) and BSD ls (macOS) take different options for the same thing
if command ls --version >/dev/null 2>&1; then
  alias ls='ls --color=tty --human-readable'
else
  alias ls='ls -G -h'
fi

# iproute2's ip is Linux only
if [ "$(uname -s)" = Linux ]; then
  alias ip='ip --color=auto'
fi

export EDITOR="nvim"
export LESS="-R"
export FZF_DEFAULT_OPTS="--color=16,prompt:blue,pointer:yellow,hl:yellow,hl+:yellow,marker:green --bind=alt-left:backward-word,alt-right:forward-word"

# Per-machine settings, not tracked
if [ -r ~/.config/shell/local.sh ]; then
  . ~/.config/shell/local.sh
fi

# Offer to attach to a tmux session; see ~/.local/bin/tmux-pick.
# TMUX_PICKED stops shells started from this one from asking again.
if [ -z "$TMUX_PICKED" ] && [ -x "$HOME/.local/bin/tmux-pick" ]; then
  export TMUX_PICKED=1
  "$HOME/.local/bin/tmux-pick"
fi
