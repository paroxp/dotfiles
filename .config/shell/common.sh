# Shared by bash and zsh; sourced at the end of ~/.bashrc and
# ~/.config/zsh/.zshrc. fish has its own equivalents in ~/.config/fish/.

# The user's own commands (these dotfiles' scripts, pipx, Claude Code), ahead
# of the system's, as conf.d/00-local-bin.fish does for fish. Before asdf, so
# its shims below still come first.
local_bin="$HOME/.local/bin"
case ":$PATH:" in
  *":$local_bin:"*) ;;
  *) export PATH="$local_bin:$PATH" ;;
esac
unset local_bin

# asdf: put its shims first on PATH, as conf.d/asdf.fish does for fish
asdf_shims="${ASDF_DATA_DIR:-$HOME/.asdf}/shims"
case ":$PATH:" in
  *":$asdf_shims:"*) ;;
  *) export PATH="$asdf_shims:$PATH" ;;
esac
unset asdf_shims

# GnuPG / YubiKey. See ~/.github/YUBIKEY.md.
if command -v gpgconf >/dev/null 2>&1; then
  if [ -z "$SSH_CONNECTION" ] || [ -z "$SSH_AUTH_SOCK" ]; then
    export SSH_AUTH_SOCK=$(gpgconf --list-dirs agent-ssh-socket)
  fi
  # Logged in remotely: never try a GUI pinentry (read by pinentry-auto).
  # Unlike conf.d/gnupg.fish, also in a shell that has no terminal.
  [ -n "$SSH_CONNECTION" ] && export PINENTRY_USER_DATA=tty
  # Only where tty can name the terminal on stdin. Where it cannot (no
  # terminal, or one this shell cannot see by name) it would give GPG_TTY a
  # wrong value, and updatestartuptty would move the agent's PIN prompt for
  # SSH away from the terminal that has one.
  if gpg_tty=$(tty 2>/dev/null); then
    export GPG_TTY="$gpg_tty"
    gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
  fi
  unset gpg_tty
fi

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
