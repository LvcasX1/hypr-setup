#!/usr/bin/env bash
# Theming that is applied rather than deployed, plus Neovim's external tools.
head1 "themes"

# ---------------------------------------------------------------- gtk / icons
# GTK apps default to a light theme and sit in the dark palette like a hole.
# hyprland.lua sets these on every start too; doing it here means the very
# first session is already right.
if have_cmd gsettings; then
    run gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
    run gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
    ok "gtk set to dark"
else
    warn "gsettings absent — gtk theme not set"
fi

# -------------------------------------------------------------------- neovim
# Mason drives npm/gem/go/unzip on the host and cannot vendor them, so a
# missing backend fails on every startup rather than once.
if [ -x "$REPO_ROOT/scripts/nvim-deps.sh" ]; then
    if "$REPO_ROOT/scripts/nvim-deps.sh" --check >/dev/null 2>&1; then
        have "neovim external tools"
    else
        warn "neovim is missing external tools — run: scripts/nvim-deps.sh"
    fi
fi
