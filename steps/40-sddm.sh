#!/usr/bin/env bash
# Installs the Solitude greeter theme and puts SDDM on Wayland.
#
# The theme has to live under /usr/share, so this is a copy rather than a
# manifest entry — the manifest only ever links into $HOME.
head1 "greeter"

THEME_SRC="$REPO_ROOT/sddm/solitude"
THEME_DEST="/usr/share/sddm/themes/solitude"
BG="$REPO_ROOT/backgrounds/2-wreakage.jpg"

if [ ! -d "$THEME_SRC" ]; then
    err "theme missing: $THEME_SRC"
elif ! have_cmd sddm; then
    warn "sddm not installed — skipping"
else
    need_sudo "install the greeter theme"
    run sudo install -d /etc/sddm.conf.d
    run sudo rm -rf "$THEME_DEST"
    run sudo mkdir -p "$THEME_DEST"
    run sudo cp -a "$THEME_SRC/." "$THEME_DEST/"
    [ -f "$BG" ] && run sudo cp "$BG" "$THEME_DEST/background.jpg"
    ok "$THEME_DEST"

    run sudo tee /etc/sddm.conf.d/10-solitude.conf >/dev/null <<'CONF'
[Theme]
Current=solitude
CONF
    ok "/etc/sddm.conf.d/10-solitude.conf"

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
