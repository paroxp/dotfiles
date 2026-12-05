HISTFILE=~/.config/zsh/.histfile
HISTSIZE=50000
SAVEHIST=$HISTSIZE

# Share history between running shells as commands run; drop duplicates and
# lines starting with a space
setopt EXTENDED_HISTORY SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS
setopt autocd

# Completion. compinit's check for insecure directories (compaudit) asks
# $commands whether there is a getent, and for a name zsh has not hashed yet
# that makes it read every directory on PATH, which is slow where many are
# Windows ones (WSL). Have zsh find getent first, as running it would. Where
# there is none hash says so, and compaudit manages without, as it always has.
hash getent 2>/dev/null
autoload -U compinit; compinit

eval "$(starship init zsh)"
source <(fzf --zsh)

set -o vi
bindkey -v '^?' backward-delete-char
# Switch to normal mode on Esc after 10 ms instead of 400 ms
KEYTIMEOUT=1

# Alt+Left / Alt+Right move a word back / forward and Alt+Backspace deletes
# one, as in fish, bash and nvim. Like them, stop at / inside paths.
WORDCHARS=${WORDCHARS//\/}
for keymap in viins vicmd; do
  bindkey -M $keymap '^[[1;3D' backward-word
  bindkey -M $keymap '^[[1;3C' emacs-forward-word
  bindkey -M $keymap '^[^?' backward-kill-word
done
unset keymap

# Shared with bash: PATH, GnuPG, aliases, environment, tmux picker
source ~/.config/shell/common.sh
