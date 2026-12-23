#!/usr/bin/env bash
# Installs the Solitude SDDM theme and points SDDM at it.
#
#   sudo sddm/install.sh [path/to/background.jpg]
#
# With no argument it takes the wallpaper and monitor scale of the session it
# is run from. The theme has to live under /usr/share, which is why this is a
# copy rather than a manifest entry — the manifest only links into $HOME.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/solitude"
DEST="/usr/share/sddm/themes/solitude"
CONF="/etc/sddm.conf.d/10-solitude.conf"

if [[ $EUID -ne 0 ]]; then
    echo "error: needs root — run: sudo $0 $*" >&2
    exit 1
fi

# The account behind sudo: owner of the wallpaper, and the login fallback.
ACCOUNT="${SUDO_USER:-}"
[[ "$ACCOUNT" == root ]] && ACCOUNT=""

BG="${1:-}"
SCALE=""
if [[ -n "$ACCOUNT" ]]; then
    USER_HOME="$(getent passwd "$ACCOUNT" | cut -d: -f6)"
    if [[ -z "$BG" ]]; then
        BG="$(sed -n 's/^\s*path\s*=\s*//p' "$USER_HOME/.config/hypr/hyprpaper.conf" 2>/dev/null | head -n1 || true)"
        BG="${BG/#\~/$USER_HOME}"
        [[ -f "$BG" ]] || BG=""
    fi
    # Empty when Hyprland is not running, as on a first install.
    SCALE="$(sudo -u "$ACCOUNT" XDG_RUNTIME_DIR="/run/user/$(id -u "$ACCOUNT")" \
        hyprctl -i 0 monitors 2>/dev/null | sed -n 's/^\s*scale: \([0-9.]*\)$/\1/p' | head -n1 || true)"
fi
BG="${BG:-$HERE/../backgrounds/1-on-pole.jpg}"
# Not running Hyprland is no reason to forget a scale already worked out.
[[ -n "$SCALE" ]] || SCALE="$(sed -n 's/^uiScale=//p' "$DEST/theme.conf" 2>/dev/null || true)"
[[ -n "$SCALE" ]] || SCALE="$(sed -n 's/^uiScale=//p' "$SRC/theme.conf")"

if [[ ! -f "$BG" ]]; then
    echo "error: background not found: $BG" >&2
    exit 1
fi

# Root owns the theme, since the greeter executes it. Only the picture belongs
# to the user, so the bar's wallpaper picker can keep it current without sudo.
install -dm755 -o root -g root "$DEST"
install -m644 -o root -g root "$SRC/Main.qml" "$SRC/LoginSurface.qml" "$SRC/metadata.desktop" "$DEST/"
install -m644 -o "${ACCOUNT:-root}" -g root "$BG" "$DEST/background.jpg"

# theme.conf is rewritten rather than copied, so the fallback account is baked
# in at install time and no username is ever committed to the repo.
sed -e "s|^defaultUser=.*|defaultUser=$ACCOUNT|" -e "s|^uiScale=.*|uiScale=$SCALE|" \
    "$SRC/theme.conf" | install -m644 -o root -g root /dev/stdin "$DEST/theme.conf"

# The session's cursor is Adwaita at 24, scaled by the compositor; the greeter
# has to be handed the final size.
install -dm755 /etc/sddm.conf.d
cat > "$CONF" <<CONF
[Theme]
Current=solitude
CursorTheme=Adwaita
CursorSize=$(awk -v s="$SCALE" 'BEGIN { printf "%d", 24 * s + 0.5 }')
CONF
chmod 644 "$CONF"

echo "installed:  $DEST"
echo "configured: $CONF"
echo "wallpaper:  $BG"
echo "scale:      $SCALE"
echo "user:       ${ACCOUNT:-<none — set defaultUser in $DEST/theme.conf>}"
echo
echo "preview it without logging out:"
echo "  sddm-greeter-qt6 --test-mode --theme $DEST"
