#!/usr/bin/env bash
# Themes that are built rather than copied, plus Neovim's external tools.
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

# ------------------------------------------------------------------ telegram
# build.py regenerates solitude.tdesktop-theme from the palette. The built
# .tdesktop-theme is a 1.8M zip and is deliberately not tracked; it is an
# artifact, and this is where it comes from.
if [ -f "$REPO_ROOT/telegram/build.py" ]; then
    if have_cmd python3; then
        if run bash -c "cd '$REPO_ROOT/telegram' && python3 build.py"; then
            ok "telegram/solitude.tdesktop-theme built"
            printf '  %s→%s     apply it: Telegram → Settings → Chat Settings → Browse in Folder\n' \
                "$C_DIM" "$C_RESET"
        else
            warn "telegram theme build failed (needs network on first run)"
        fi
    else
        warn "python3 absent — telegram theme not built"
    fi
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
