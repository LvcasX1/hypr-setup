#!/usr/bin/env bash
# Installs the Solitude greeter theme and puts SDDM on Wayland.
#
# The theme has to live under /usr/share, so this is a copy rather than a
# manifest entry — the manifest only ever links into $HOME.
head1 "greeter"

THEME_SRC="$REPO_ROOT/sddm/solitude"

if [ ! -d "$THEME_SRC" ]; then
    err "theme missing: $THEME_SRC"
elif ! have_cmd sddm; then
    warn "sddm not installed — skipping"
else
    need_sudo "install the greeter theme"
    # Copies the theme, bakes in the account, wallpaper and monitor scale, and
    # selects it. Usable on its own to refresh the greeter.
    run sudo "$REPO_ROOT/sddm/install.sh" && ok "/usr/share/sddm/themes/solitude"

    # metadata.desktop asks for QtVersion=6, which SDDM turns into the path
    # /usr/bin/sddm-greeter-qt6. Miss that binary and the greeter loads the
    # theme with the Qt5 one, rejects its versionless imports, and falls back to its
    # embedded theme — with nothing on screen to say why.
    have_cmd sddm-greeter-qt6 || warn "sddm-greeter-qt6 absent — greeter will fall back to the embedded theme"

    # SDDM defaults to DisplayServer=x11, and that greeter's Xorg is started
    # with -noreset — it stays alive on vt2 for the whole session, holding the
    # GPU alongside Hyprland. Wayland avoids that. The theme is QML either way.
    if have_cmd weston; then
        run sudo tee /etc/sddm.conf.d/10-wayland.conf >/dev/null <<'CONF'
[General]
DisplayServer=wayland

[Wayland]
CompositorCommand=weston --shell=kiosk
EnableHiDPI=true
CONF
        ok "/etc/sddm.conf.d/10-wayland.conf (greeter on wayland)"
    else
        warn "weston absent — greeter stays on X11; pacman -S weston to fix"
    fi
fi
