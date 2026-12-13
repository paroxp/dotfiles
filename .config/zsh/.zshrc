HISTFILE=~/.config/zsh/.histfile
HISTSIZE=50000
SAVEHIST=$HISTSIZE

# Share history between running shells as commands run; drop duplicates and
# lines starting with a space
setopt EXTENDED_HISTORY SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS
setopt autocd
# '#' starts a comment on the command line too, as in fish
setopt interactive_comments

# Completion. compinit's check for insecure directories (compaudit) asks
# $commands whether there is a getent, and for a name zsh has not hashed yet
# that makes it read every directory on PATH, which is slow where many are
# Windows ones (WSL). Have zsh find getent first, as running it would. Where
# there is none hash says so, and compaudit manages without, as it always has.
hash getent 2>/dev/null
autoload -U compinit; compinit
# As fish: a menu to move through with Tab and the arrows, each match with
# its description, lower case matching upper case too, and the selection
# on the palette's navy-3 (243364), like fish's
zmodload zsh/complist
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors 'ma=1;97;48;2;36;51;100'
zstyle ':completion:*:descriptions' format '%F{yellow}%d%f'
zstyle ':completion:*' group-name ''
bindkey -M menuselect '^[[Z' reverse-menu-complete
# Up and Down find earlier commands that start with what is typed
autoload -U up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search

eval "$(starship init zsh)"
source <(fzf --zsh)

set -o vi
bindkey -v '^?' backward-delete-char
# Switch to normal mode on Esc after 10 ms instead of 400 ms
KEYTIMEOUT=1

# Alt or Ctrl with Left / Right moves by word. Alt+Backspace deletes one.
# Stop at / inside paths. Bind the full Ctrl sequences so their final D
# and C cannot become vi commands that cut the rest of the line.
WORDCHARS=${WORDCHARS//\/}
for keymap in viins vicmd; do
  bindkey -M $keymap '^[[1;3D' backward-word '^[[1;5D' backward-word
  bindkey -M $keymap '^[[1;3C' emacs-forward-word '^[[1;5C' emacs-forward-word
  bindkey -M $keymap '^[^?' backward-kill-word
  # Home and End, in what terminals and tmux send for them
  bindkey -M $keymap '^[[H' beginning-of-line '^[OH' beginning-of-line '^[[1~' beginning-of-line
  bindkey -M $keymap '^[[F' end-of-line '^[OF' end-of-line '^[[4~' end-of-line
  bindkey -M $keymap '^[[A' up-line-or-beginning-search
  bindkey -M $keymap '^[OA' up-line-or-beginning-search
  bindkey -M $keymap '^[[B' down-line-or-beginning-search
  bindkey -M $keymap '^[OB' down-line-or-beginning-search
done
unset keymap
# Selected text and search matches on navy-3, as in fish
zle_highlight=(region:bg=#243364 isearch:fg=yellow,bg=#243364 paste:none)

# ssh cannot tell gpg-agent which terminal it runs in, so point the agent at
# this one before every command, as conf.d/gnupg.fish does for fish
# (GPG_TTY is set by common.sh, below, where there is a terminal).
autoload -U add-zsh-hook
_gpg_update_tty() {
  [[ -n $GPG_TTY ]] && gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
}
add-zsh-hook preexec _gpg_update_tty

# Suggestions from history in grey as you type, and the command line in
# colour, as fish does. Right arrow or End takes the suggestion, Alt+Right
# one word of it. Each is a package (zsh-autosuggestions,
# zsh-syntax-highlighting), found where Debian, Arch or Homebrew put it;
# without it zsh works as before. Syntax highlighting is loaded last, as it
# has to be.
_zsh_plugin() {
  local dir
  for dir in /usr/share/$1 /usr/share/zsh/plugins/$1 \
    ${HOMEBREW_PREFIX:+$HOMEBREW_PREFIX/share/$1}; do
    [[ -r $dir/$1.zsh ]] && { source $dir/$1.zsh; return }
  done
  return 1
}
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
_zsh_plugin zsh-autosuggestions
# The colours of conf.d/colors.fish, in the terminal's own ANSI palette
typeset -A ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES=(
  default none
  unknown-token fg=9
  reserved-word fg=magenta
  alias fg=12 builtin fg=12 function fg=12 command fg=12
  precommand fg=12 hashed-command fg=12 suffix-alias fg=12
  commandseparator fg=cyan redirection fg=cyan,bold
  single-hyphen-option fg=cyan double-hyphen-option fg=cyan
  single-quoted-argument fg=green double-quoted-argument fg=green
  dollar-quoted-argument fg=green back-quoted-argument fg=magenta
  dollar-double-quoted-argument fg=14 back-double-quoted-argument fg=14
  back-dollar-quoted-argument fg=14
  path underline autodirectory underline globbing fg=14
  assign none comment fg=8
)
_zsh_plugin zsh-syntax-highlighting
unfunction _zsh_plugin

# Shared with bash: PATH, GnuPG, aliases, environment, tmux picker
source ~/.config/shell/common.sh
