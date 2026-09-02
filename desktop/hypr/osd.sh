#!/bin/sh
# Perform a function-row action, then tell the bar's HUD what the value became.
#
# Volume is deliberately NOT reported here: the shell watches PipeWire directly,
# so it already catches wpctl, the bar's scroll wheel and the audio panel alike.
# Reporting it twice would just fight that. Backlight has no such live source —
# sysfs attribute writes do not raise inotify events — hence this push.
set -eu

KBD='spi::kbd_backlight'
STEP_DISPLAY='5%'
STEP_KBD=16                        # of 255, i.e. the 16 levels macOS shows

hud() { quickshell ipc call osd level "$1" "$2" "${3:-0}" >/dev/null 2>&1 || true; }

pct() {  # pct <current> <max>
  [ "$2" -gt 0 ] 2>/dev/null && echo $(( $1 * 100 / $2 )) || echo 0
}

case "${1:-}" in
  brightness-up)   brightnessctl set "+$STEP_DISPLAY" >/dev/null ;;
  brightness-down) brightnessctl set "$STEP_DISPLAY-" >/dev/null ;;
  kbd-up)          brightnessctl -d "$KBD" -c leds set "+$STEP_KBD" >/dev/null ;;
  kbd-down)        brightnessctl -d "$KBD" -c leds set "$STEP_KBD-" >/dev/null ;;
  *) echo "usage: $0 {brightness-up|brightness-down|kbd-up|kbd-down}" >&2; exit 2 ;;
esac

case "$1" in
  brightness-*) hud brightness "$(pct "$(brightnessctl g)" "$(brightnessctl m)")" ;;
  kbd-*)        hud kbd "$(pct "$(brightnessctl -d "$KBD" -c leds g)" \
                              "$(brightnessctl -d "$KBD" -c leds m)")" ;;
esac
