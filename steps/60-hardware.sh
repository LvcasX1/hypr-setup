#!/usr/bin/env bash
# MacBookPro14,x fixes: the libinput keyboard override, then suspend, NVMe
# resume, keyboard backlight, wifi, lid.
#
# The suspend set is gated on the model, and asked for besides — none of it is
# meaningful on other hardware and some of it (the NVMe quirk) is specific
# enough to be worth not applying blind.
#
# The libinput override is gated on the device rather than the model, and is not
# asked for: it is one additive file that can only ever match an Apple SPI
# keyboard, and without it disable_while_typing in input.lua is inert. See the
# file itself for why the stock Apple quirks do not cover this keyboard.
head1 "hardware"

MODEL="$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown)"
SCRIPT="$REPO_ROOT/scripts/macbook-suspend-fix.sh"
QUIRKS_SRC="$REPO_ROOT/etc/libinput/local-overrides.quirks"
QUIRKS_DEST="/etc/libinput/local-overrides.quirks"

# ---------------------------------------------------------- libinput: dwt
# libinput loads quirks when it adds a device, so this lands on the next login
# rather than immediately.
if ! grep -q "Apple SPI Keyboard" /proc/bus/input/devices 2>/dev/null; then
    have "no Apple SPI keyboard — libinput override not needed"
elif [ ! -f "$QUIRKS_SRC" ]; then
    warn "$QUIRKS_SRC missing"
elif cmp -s "$QUIRKS_SRC" "$QUIRKS_DEST" 2>/dev/null; then
    have "$QUIRKS_DEST"
else
    need_sudo "install the libinput override"
    if run sudo install -Dm644 "$QUIRKS_SRC" "$QUIRKS_DEST"; then
        ok "$QUIRKS_DEST (dwt pairs on the next login)"
    else
        err "$QUIRKS_DEST"
    fi
fi
echo

case "$MODEL" in
    MacBookPro14,*)
        if [ ! -x "$SCRIPT" ]; then
            warn "$SCRIPT missing"
        else
            ok "detected $MODEL"
            if confirm "apply the MacBook suspend/power fixes?"; then
                need_sudo "hardware fixes"
                run sudo "$SCRIPT" || err "hardware fixes failed"
            else
                warn "skipped — run scripts/macbook-suspend-fix.sh later"
            fi
        fi
        ;;
    *)
        have "not a MacBookPro14 ($MODEL) — skipping"
        ;;
esac
