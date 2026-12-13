# Match bash and zsh even when a parent shell already added one of these.
set -l shims "$HOME/.asdf/shims"
if test -n "$ASDF_DATA_DIR"
    set shims "$ASDF_DATA_DIR/shims"
end
set -l local_bin "$HOME/.local/bin"
set -l ordered "$shims" "$local_bin"
for entry in $PATH
    if not contains -- "$entry" "$shims" "$local_bin"
        set -a ordered "$entry"
    end
end
set -gx PATH $ordered
