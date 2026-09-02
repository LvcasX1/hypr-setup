#!/bin/sh
# Dim the panel as an idle warning, and put it back afterwards.
#
# Why this is not just `brightnessctl -s set 10%` / `brightnessctl -r` inline
# in hypridle.conf, which is what it used to be:
#
# 1. `-s` saved unconditionally. hypridle re-arms its timers after a
#    suspend/resume without the user having touched anything, so the dim can
#    fire a SECOND time while the panel is already dimmed. `-s` then records
#    the DIMMED value as the baseline, and the later `-r` faithfully restores
#    the dim. That is why brightness had to be turned up by hand after an
#    unlock. Saving only when the panel is above the dim level makes it
#    idempotent: re-dimming an already-dim panel keeps the real baseline.
#
# 2. The restore has to happen after the panel is powered on. hypridle fires
#    on-resume in listener-definition order, and the dpms listener is last, so
#    `-r` used to write the backlight while the panel was still DPMS-off —
#    where the write does not survive the panel re-initialising. `restore` is
#    therefore called again from the dpms listener; `-r` is idempotent so
#    calling it twice costs nothing.
set -eu

DIM_PCT=10

case "${1:-}" in
    dim)
        max=$(brightnessctl m)
        cur=$(brightnessctl g)
        # Integer maths: the same rounding brightnessctl itself uses.
        target=$(( max * DIM_PCT / 100 ))
        # Already at or below the dim level — keep the saved baseline as is.
        [ "$cur" -gt "$target" ] || exit 0
        brightnessctl -s set "${DIM_PCT}%" >/dev/null
        ;;
    restore)
        # No saved value (a reboot wipes /run) is not an error.
        brightnessctl -r >/dev/null 2>&1 || true
        ;;
    kbd-dim)
        cur=$(brightnessctl -d spi::kbd_backlight -c leds g)
        [ "$cur" -gt 0 ] || exit 0
        brightnessctl -sd spi::kbd_backlight -c leds set 0 >/dev/null
        ;;
    kbd-restore)
        brightnessctl -rd spi::kbd_backlight -c leds >/dev/null 2>&1 || true
        ;;
    *)
        echo "usage: $0 {dim|restore|kbd-dim|kbd-restore}" >&2
        exit 2
        ;;
esac
