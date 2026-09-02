#!/usr/bin/env bash
# Compare battery against the saved baseline and report the drain rate.
#
#   bash battery-drain-check.sh            # compare against the saved baseline
#   bash battery-drain-check.sh --reset    # take a fresh baseline now
#
# Baseline lives in ~/.mbp-drain-baseline as "<epoch> <charge_now>".
#
# HOW TO GET A MEANINGFUL NUMBER
#   1. bash battery-drain-check.sh --reset
#   2. UNPLUG the charger — on AC it just charges and there is nothing to measure
#   3. close the lid, leave it a few hours
#   4. open it, then: bash battery-drain-check.sh
#
# WHAT IS GOOD
#   under ~0.5 %/hour   healthy suspend on this class of machine
#   1-2 %/hour          high, but survivable overnight
#   over 3 %/hour       something is still awake in there
#
# An old cell has real self-discharge of its own, so some of whatever this
# reports belongs to the battery rather than to the machine.
BASE="$HOME"/.mbp-drain-baseline
BAT=/sys/class/power_supply/BAT0

now_t=$(date +%s)
now_c=$(cat "$BAT/charge_now")

if [ "${1:-}" = "--reset" ] || [ ! -f "$BASE" ]; then
    printf '%s %s\n' "$now_t" "$now_c" > "$BASE"
    echo "baseline set: $(date '+%F %T')  charge_now=$now_c"
    echo
    echo "Now unplug, close the lid, and come back in a few hours."
    exit 0
fi

read -r b_t b_c < "$BASE"

python3 - "$b_t" "$b_c" "$now_t" "$now_c" <<'PY'
import sys
b_t, b_c, n_t, n_c = (int(x) for x in sys.argv[1:5])
full = int(open('/sys/class/power_supply/BAT0/charge_full').read())
status = open('/sys/class/power_supply/BAT0/status').read().strip()
ac = open('/sys/class/power_supply/ADP1/online').read().strip()

dt = n_t - b_t
dc = b_c - n_c                      # positive = lost charge
hours = dt / 3600.0
pct = 100.0 * dc / full

print("elapsed:   %.2f hours" % hours)
print("charge:    %d -> %d  (%+d uAh)" % (b_c, n_c, -dc))
print("that is:   %+.2f%% of charge_full" % -pct)
print()

if ac == "1":
    print("AC is CONNECTED (status: %s)." % status)
    print("A drain figure means nothing while charging — unplug and retry.")
elif hours < 0.25:
    print("Only %.0f minutes elapsed. Too short to resolve: at a healthy" % (hours*60))
    print("0.5%%/hour this would be %.3f%%, below what the gauge can show." % (0.5*hours))
elif dc <= 0:
    print("Charge did not drop. Nothing was drained over this interval.")
else:
    rate = pct / hours
    print("DRAIN RATE: %.2f %%/hour" % rate)
    print()
    if rate < 0.5:
        print("Healthy. This is what working suspend looks like.")
    elif rate < 1.5:
        print("Higher than ideal but usable. Some of it is a tired cell.")
    elif rate < 3.0:
        print("High. Worth re-checking that suspend is actually being entered:")
        print("    journalctl -k -b 0 | grep 'PM: suspend'")
    else:
        print("Very high — that is the signature of a machine that woke up, or")
        print("never suspended. Check:")
        print("    journalctl -k | grep -E 'PM: suspend (entry|exit)' | tail")
PY
