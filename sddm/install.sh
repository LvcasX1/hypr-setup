#!/usr/bin/env bash
# Installs the Solitude SDDM theme and points SDDM at it.
#
#   sudo ./install.sh [path/to/background.jpg]
#
# The theme has to live under /usr/share, which is why this is a copy rather
# than an entry in dotfiles.conf — that manifest only links into $HOME and
# $XDG_CONFIG_HOME.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/solitude"
DEST="/usr/share/sddm/themes/solitude"
CONF="/etc/sddm.conf.d/10-solitude.conf"
BG="${1:-$HERE/../backgrounds/2-wreakage.jpg}"

if [[ $EUID -ne 0 ]]; then
    echo "error: needs root — run: sudo $0 $*" >&2
    exit 1
fi
if [[ ! -f "$BG" ]]; then
    echo "error: background not found: $BG" >&2
    exit 1
fi

install -dm755 "$DEST"
install -m644 "$SRC/Main.qml" "$SRC/LoginSurface.qml" "$SRC/metadata.desktop" "$DEST/"
install -m644 "$BG" "$DEST/background.jpg"

# theme.conf is rewritten rather than copied, so the fallback account is baked
# in at install time and no username is ever committed to the repo.
sed "s|^defaultUser=.*|defaultUser=${SUDO_USER:-}|" "$SRC/theme.conf" > "$DEST/theme.conf"
chmod 644 "$DEST/theme.conf"

install -dm755 /etc/sddm.conf.d
printf '[Theme]\nCurrent=solitude\n' > "$CONF"
chmod 644 "$CONF"

echo "installed:  $DEST"
echo "configured: $CONF  (Current=solitude)"
echo "fallback user: ${SUDO_USER:-<none — set defaultUser in $DEST/theme.conf>}"
echo
echo "preview it without logging out:"
echo "  sddm-greeter-qt6 --test-mode --theme $DEST"
