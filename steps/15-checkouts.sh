#!/usr/bin/env bash
# Third-party checkouts the configs need but that no package provides.
#
# .zshrc hard-depends on all of this: it does `source $ZSH/oh-my-zsh.sh`, sets
# ZSH_THEME=powerlevel10k/powerlevel10k, and lists deja and
# zsh-syntax-highlighting in plugins=(). Without them zsh errors on every start,
# which is why this runs before anything is linked.
head1 "checkouts"

ZSH_DIR="${ZSH:-$HOME/.oh-my-zsh}"
OMZ_CUSTOM="$ZSH_DIR/custom"

# clone_or_have <url> <dest>
clone_or_have() {
    local url="$1" dest="$2" name; name="$(basename "$dest")"
    if [ -d "$dest/.git" ]; then
        have "$name"
    elif run git clone --depth 1 -q "$url" "$dest"; then
        ok "$name"
    else
        err "$name ($url)"
    fi
}

clone_or_have https://github.com/ohmyzsh/ohmyzsh.git \
              "$ZSH_DIR"
clone_or_have https://github.com/romkatv/powerlevel10k.git \
              "$OMZ_CUSTOM/themes/powerlevel10k"
clone_or_have https://github.com/zsh-users/zsh-syntax-highlighting.git \
              "$OMZ_CUSTOM/plugins/zsh-syntax-highlighting"
clone_or_have https://github.com/Giammarco-Ferranti/deja.git \
              "$OMZ_CUSTOM/plugins/deja"

# The deja plugin is a Go program; the shell hook shells out to the binary.
# Built from the checkout above rather than fetched, so the two cannot drift.
DEJA_SRC="$OMZ_CUSTOM/plugins/deja"
if have_cmd deja; then
    have "deja binary"
elif [ -d "$DEJA_SRC/cmd/deja" ] && have_cmd go; then
    run mkdir -p "$HOME/.local/bin"
    if run bash -c "cd '$DEJA_SRC' && go build -o '$HOME/.local/bin/deja' ./cmd/deja"; then
        ok "deja built -> ~/.local/bin/deja"
    else
        warn "deja build failed — the plugin falls back to 'deja init zsh' and will warn"
    fi
else
    warn "deja not built (needs go)"
fi
