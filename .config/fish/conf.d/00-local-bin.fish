# The user's own commands (these dotfiles' scripts, pipx, Claude Code), ahead
# of the system's, as ~/.config/shell/common.sh does for bash and zsh. fish
# runs conf.d in name order, so the 00 makes this run before asdf.fish and
# asdf's shims still come first. Not fish_add_path, for the reason asdf.fish
# gives.
set -l local_bin $HOME/.local/bin
if not contains $local_bin $PATH
    set -gx --prepend PATH $local_bin
end
