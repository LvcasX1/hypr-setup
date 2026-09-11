#!/usr/bin/env bash
# Bluetooth controller recovery for a MacBookPro14,1 running Arch.
#
#     sudo bash macbook-bluetooth-fix.sh              # escalating recovery
#          bash macbook-bluetooth-fix.sh --status     # report only, no root
#
# Idempotent: exits early if a controller is already present.
#
# ---------------------------------------------------------------------------
# THE BUG
#
# The Bluetooth widget says no adapter. `bluetoothctl` says "No default
# controller available". But /sys/class/bluetooth/hci0 EXISTS and rfkill shows
# it unblocked, so it looks half-alive rather than absent — and librepods
# reports "Cannot find Bluez 5 adapter", which reads like an AirPods problem
# and is not one.
#
# THE CAUSE
#
# Not BlueZ, not librepods, not the audio driver. The controller never finishes
# HCI setup in the kernel:
#
#     hci_uart_bcm serial0-0: Unexpected ACPI gpio_int_idx: -1
#     hci_uart_bcm serial0-0: Unexpected number of ACPI GPIOs: 0
#     hci_uart_bcm serial0-0: No reset resource, using default baud rate
#     Bluetooth: hci0: command 0xfc18 tx timeout
#     Bluetooth: hci0: BCM: failed to write update baudrate (-110)
#     Bluetooth: hci0: BCM: Reset failed (-110)
#
# This is a BCM4350C0 on a UART (dw-apb-uart.2, ACPI BCM2E7C / APPLE-UART-BLTH),
# not USB — there is no btusb fallback on this machine. WiFi is unaffected
# because brcmfmac drives the other half of the same combo chip over PCIe.
#
# The decisive line is "No reset resource": Apple's ACPI tables expose no reset
# GPIO, so the driver has no way to force the chip to a known state. Compare a
# boot that worked with one that did not:
#
#     2026-09-06  BCM: failed to write update baudrate (-16)   -> then
#                 BCM: chip id 92 / BCM4350C0 UART 37.4 MHz    -> recovered
#     2026-09-10  0xfc18 tx timeout / baudrate (-110)          -> Reset failed
#
# -16 is EBUSY: the chip answered and was busy, and the retry succeeded. -110 is
# ETIMEDOUT: the chip did not answer at all. The usual reason is that it is
# still at the elevated baudrate negotiated in a previous session, so the
# driver's 0xfc18 sent at the default rate reaches nothing, and with no reset
# line it cannot climb back out. A warm reboot preserves that state; only
# actually removing power clears it.
#
# For the record, this is NOT caused by the audio driver work of 2026-09-10.
# That day's pacman log contains exactly one transaction, `installed dkms
# (3.4.3-2)` — no kernel, no firmware, no bluetooth package. The ACPI GPIO
# warnings above are present in the boots that worked too; they are noise.
#
# THE FIX
#
# Software levers first, cheapest to most disruptive, checking for a controller
# after each: restart bluetoothd, rfkill cycle, unbind/rebind the serdev driver
# to re-run chip setup, reload the hci_uart stack. If all four fail the chip
# needs power removed, and the script prints the SMC reset procedure.
#
# CONFIRMED 2026-09-10: step 3 is the one that works. Unbinding and rebinding
# the serdev driver re-probes the chip, and the setup that failed at boot
# succeeds on the retry:
#
#     21:35:49  hci_uart_bcm serial0-0: No reset resource   <- re-probe
#     21:35:50  BCM: failed to write update baudrate (-16)  <- EBUSY, not -110
#     21:35:50  BCM: chip id 92 / BCM4350C0 UART 37.4 MHz
#     21:35:50  BCM (003.001.134) build 1532 / MGMT ver 1.23
#
# The error flipping from -110 back to -16 is the whole story: the chip started
# answering again. Steps 1 and 2 did not help, so if you are in a hurry, step 3
# is the one to reach for. The SMC reset has not actually been needed yet.

set -uo pipefail

SERDEV="serial0-0"
DRV="/sys/bus/serial/drivers/hci_uart_bcm"
STATUS_ONLY=0
[ "${1:-}" = "--status" ] && STATUS_ONLY=1

say()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '    \033[1;32mok\033[0m   %s\n' "$*"; }
bad()  { printf '    \033[1;31mfail\033[0m %s\n' "$*"; }
warn() { printf '    \033[1;33mwarn\033[0m %s\n' "$*"; }

have_controller() {
    timeout 5 bluetoothctl list 2>/dev/null | grep -q 'Controller'
}

report() {
    say "Current state"
    if [ -e /sys/class/bluetooth/hci0 ]; then ok "hci0 device node exists"
    else bad "no hci0 device node"; fi
    printf '    rfkill:\n'
    rfkill list bluetooth 2>/dev/null | sed 's/^/      /'
    if have_controller; then
        ok "bluetoothctl sees a controller:"
        timeout 5 bluetoothctl list 2>/dev/null | sed 's/^/      /'
    else
        bad "bluetoothctl: no default controller available"
    fi
    printf '    last BCM kernel messages:\n'
    journalctl -k -b 0 --no-pager 2>/dev/null \
        | grep -iE "hci0|hci_uart|BCM" | grep -v brcmfmac | tail -6 | sed 's/^/      /'
}

MODEL="$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown)"
case "$MODEL" in
    MacBookPro14,*) ;;
    *) printf '\n\033[1;31merror:\033[0m this is for MacBookPro14,x, found %s\n' "$MODEL" >&2; exit 1 ;;
esac

report
[ "$STATUS_ONLY" = 1 ] && exit 0

[ "$(id -u)" = 0 ] || { printf '\n\033[1;31merror:\033[0m run this with sudo\n' >&2; exit 1; }

if have_controller; then
    say "Controller already present — nothing to do"
    exit 0
fi

say "Step 1/4: restart bluetooth.service"
systemctl restart bluetooth
sleep 3
if have_controller; then say "Recovered at step 1"; report; exit 0; fi
bad "still no controller"

say "Step 2/4: rfkill power cycle"
rfkill block bluetooth && ok "blocked"
sleep 3
rfkill unblock bluetooth && ok "unblocked"
sleep 4
if have_controller; then say "Recovered at step 2"; report; exit 0; fi
bad "still no controller"

say "Step 3/4: unbind + rebind the serdev driver (re-runs chip setup)"
if [ -d "$DRV" ]; then
    if [ -e "$DRV/$SERDEV" ]; then
        echo "$SERDEV" > "$DRV/unbind" 2>/dev/null && ok "unbound $SERDEV" || warn "unbind failed"
        sleep 3
    else
        warn "$SERDEV not currently bound to hci_uart_bcm"
    fi
    echo "$SERDEV" > "$DRV/bind" 2>/dev/null && ok "rebound $SERDEV" || warn "bind failed"
    sleep 5
    if have_controller; then say "Recovered at step 3"; report; exit 0; fi
    bad "still no controller"
else
    warn "$DRV not present, skipping"
fi

say "Step 4/4: reload the hci_uart module stack"
systemctl stop bluetooth
modprobe -r hci_uart 2>/dev/null && ok "removed hci_uart" || warn "could not remove hci_uart (in use?)"
sleep 2
modprobe hci_uart && ok "reloaded hci_uart" || bad "reload failed"
sleep 5
systemctl start bluetooth
sleep 4
if have_controller; then say "Recovered at step 4"; report; exit 0; fi

report
cat <<'EOF'

    ============================================================
    Software recovery exhausted.
    ============================================================

    The kernel says "No reset resource" for this controller: Apple's ACPI
    tables expose no reset line, so nothing in software can force the chip out
    of its stuck state. It needs power actually removed.

    A normal shutdown often does NOT cut standby power to the BCM4350, so do a
    full SMC reset. On a MacBookPro14,1 (2017, no T2):

      1. Shut down completely (not reboot).
      2. Hold, all together, for 10 seconds:
             left Shift + left Control + left Option(Alt) + Power
      3. Release everything, wait a few seconds.
      4. Press Power to boot normally.

    Then:

      bash macbook-bluetooth-fix.sh --status

    If Bluetooth works after an SMC reset but dies again on every warm reboot,
    that is this chip with no reset line: prefer a full shutdown over a reboot.

    Note that librepods will keep logging "Cannot find Bluez 5 adapter" and the
    bar's AirPods module will stay empty until a controller exists. That is a
    symptom, not a separate fault.

EOF
exit 1
