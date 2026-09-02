#!/usr/bin/env bash
# Suspend/resume fixes for a MacBookPro14,x running Arch.
#
#     sudo bash macbook-suspend-fix.sh
#
# Idempotent: safe to run repeatedly, and it refuses to run on other hardware.
#
# ---------------------------------------------------------------------------
# THE BUG
#
# Closing the lid did not sleep this machine, it wedged it: screen dead, rails
# still up, burning the battery flat until a held power button. Every suspend
# in the journal reached `PM: suspend entry` and stopped there. Not once, in
# the entire life of the install, was there a matching `PM: suspend exit`.
#
# THE CAUSE
#
# The `thunderbolt` driver — the Alpine Ridge NHI at 0000:06:00.0 — has a
# suspend_noirq callback that never returns.
#
# That phase runs with interrupts off, the disk already suspended and the
# console down, so it can leave no evidence anywhere: nothing in the journal,
# nothing for pm_trace to record, and a heartbeat writing to disk stops for the
# same reason whether the kernel died or not. Every theory fits that silence
# equally well, which is what made it hard.
#
# /sys/power/pm_test is what broke it open. It walks the suspend path to a
# chosen depth and turns back after five seconds, so a passing run RESUMES
# ITSELF and can report. Bisecting by unloading modules:
#
#     freezer                                              PASS
#     devices                                              PASS
#     platform                                             HANG
#     platform - {brcmfmac,applespi,applesmc,tb,spi,hci}   PASS
#     platform - {brcmfmac}                                HANG
#     platform - {thunderbolt,applespi,spi_pxa2xx}         PASS
#     platform - {thunderbolt}                             PASS
#
# Note `devices` passing while `platform` hangs does NOT mean ACPI. TEST_DEVICES
# is checked right after dpm_suspend_start(); TEST_PLATFORM only after
# dpm_suspend_late() and dpm_suspend_noirq() have also run. Two device phases
# live in that gap, and that is where this lives.
#
# THE FIX
#
# A systemd-sleep hook that unloads thunderbolt before sleep and loads it after,
# taking the device out of the PM path entirely.
#
# Cost: Thunderbolt tunnelling (docks, eGPU, TB displays) is unavailable across
# a suspend and returns afterwards. USB-C is NOT affected — the port is driven
# by xhci_hcd at 0000:07:00.0, a different driver — and charging is the SMC's.
# ---------------------------------------------------------------------------
set -e

if [ "$(id -u)" -ne 0 ]; then
    echo "error: run with sudo -- sudo bash macbook-suspend-fix.sh" >&2
    exit 1
fi

MODEL=$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)
case "$MODEL" in
    MacBookPro14,*) ;;
    *)
        echo "error: this is written for MacBookPro14,x; found '$MODEL'." >&2
        echo "The thunderbolt hook may still apply, the rest probably does not." >&2
        exit 1
        ;;
esac
echo "detected: $MODEL"
echo

# --------------------------------------------------------------- 1. THE FIX
echo "### thunderbolt suspend hook (the actual fix)"
install -d /usr/lib/systemd/system-sleep
cat > /usr/lib/systemd/system-sleep/mbp-thunderbolt <<'HOOK'
#!/bin/sh
# The Alpine Ridge NHI driver's suspend_noirq callback never returns on
# MacBookPro14,x. Removing the driver takes it out of the PM path; loading it
# again on resume brings Thunderbolt back.
case "$1" in
    pre)  modprobe -r thunderbolt 2>/dev/null || true ;;
    post) modprobe    thunderbolt 2>/dev/null || true ;;
esac
exit 0
HOOK
chmod 755 /usr/lib/systemd/system-sleep/mbp-thunderbolt
echo "    /usr/lib/systemd/system-sleep/mbp-thunderbolt"
echo

# ------------------------------------------------- 1b. keyboard backlight
echo "### keyboard backlight: switch it off while asleep"
# applespi does not power the LED down, and systemd-backlight@leds:... only
# saves and restores across a boot, not across sleep. So the keyboard stays lit
# for the whole suspend. Harmless, but it draws a few hundred mW while the rest
# of the machine is meant to be sipping about a watt, which is a large share of
# the total and quietly inflates any drain measurement.
cat > /usr/lib/systemd/system-sleep/mbp-kbd-backlight <<'HOOK'
#!/bin/sh
# Save the keyboard backlight level, blank it for the suspend, put it back.
LED=/sys/class/leds/spi::kbd_backlight
SAVED=/run/mbp-kbd-backlight
[ -w "$LED/brightness" ] || exit 0
case "$1" in
    pre)
        cat "$LED/brightness" > "$SAVED" 2>/dev/null || echo 0 > "$SAVED"
        echo 0 > "$LED/brightness" 2>/dev/null || true
        ;;
    post)
        # /run is tmpfs, so a missing file just means nothing to restore.
        if [ -r "$SAVED" ]; then
            cat "$SAVED" > "$LED/brightness" 2>/dev/null || true
            rm -f "$SAVED"
        fi
        ;;
esac
exit 0
HOOK
chmod 755 /usr/lib/systemd/system-sleep/mbp-kbd-backlight
if [ -e /sys/class/leds/spi::kbd_backlight/brightness ]; then
    echo "    /usr/lib/systemd/system-sleep/mbp-kbd-backlight"
    echo "    (LED present, currently $(cat /sys/class/leds/spi::kbd_backlight/brightness)/$(cat /sys/class/leds/spi::kbd_backlight/max_brightness))"
else
    echo "    installed, but no spi::kbd_backlight LED found — hook will no-op"
fi
echo

# ------------------------------------------------- 2. supporting Apple quirks
# From omarchy's install/hardware/apple/. Neither of these fixed suspend on
# their own, but both are correct for this hardware and worth keeping.

echo "### Apple NVMe: keep the controller out of D3cold"
# omarchy fix-suspend-nvme.sh. Apple's S3X NVMe controller does not return from
# D3cold, and root lives on it.
if [ -f /sys/bus/pci/devices/0000:01:00.0/d3cold_allowed ]; then
    cat > /etc/systemd/system/mbp-nvme-suspend-fix.service <<'UNIT'
[Unit]
Description=Keep the Apple NVMe controller out of D3cold so it survives suspend

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/bash -c 'echo 0 > /sys/bus/pci/devices/0000:01:00.0/d3cold_allowed'

[Install]
WantedBy=multi-user.target
UNIT
    chmod 644 /etc/systemd/system/mbp-nvme-suspend-fix.service
    systemctl daemon-reload
    systemctl enable --now mbp-nvme-suspend-fix.service >/dev/null 2>&1
    echo "    enabled; d3cold_allowed = $(cat /sys/bus/pci/devices/0000:01:00.0/d3cold_allowed)"
else
    echo "    no NVMe at 0000:01:00.0, skipped"
fi
echo

echo "### Broadcom Wi-Fi: run the WPA handshake in software"
# omarchy fix-brcmfmac-supplicant.sh. The firmware supplicant fails the four-way
# handshake against a WPA2/WPA3 transition-mode AP, surfacing as a bad password.
if lspci -nn | grep -Eq "14e4:(43ba|43bb|43bc|43a3|43dc|4464|4488|4425|4433)"; then
    install -d /etc/modprobe.d
    cat > /etc/modprobe.d/brcmfmac.conf <<'CONF'
# Disable the firmware supplicant (FWSUP 0x2000) and authenticator
# (FWAUTH 0x80000) so wpa_supplicant performs the handshake instead.
options brcmfmac feature_disable=0x82000
CONF
    chmod 644 /etc/modprobe.d/brcmfmac.conf
    echo "    /etc/modprobe.d/brcmfmac.conf"
else
    echo "    no matching Broadcom device, skipped"
fi
echo

echo "### SDDM: do not leave an X server holding the GPU"
# SDDM's packaged default is DisplayServer=x11, which starts an Xorg greeter and
# — with -noreset — keeps that server alive on vt2 for the entire session,
# holding the i915 device alongside Hyprland. Omarchy ships the equivalent of
# this file. It did NOT fix suspend, but a stray X server on the GPU is wrong to
# have, and the Solitude theme renders the same either way (pure QML, no X11).
if command -v weston >/dev/null 2>&1; then
    cat > /etc/sddm.conf.d/10-wayland.conf <<'CONF'
[General]
DisplayServer=wayland

[Wayland]
CompositorCommand=weston --shell=kiosk
EnableHiDPI=true
CONF
    chmod 644 /etc/sddm.conf.d/10-wayland.conf
    echo "    /etc/sddm.conf.d/10-wayland.conf (theme config untouched)"
else
    echo "    weston not installed; skipped."
    echo "    install it and re-run:  pacman -S weston"
fi
echo

echo "### sleep mode"
# s2idle is what the working configuration was validated on. `deep` (S3) draws
# considerably less and is worth trying — swap the value and suspend. If it
# resumes, keep it; if not, s2idle beats a machine that never wakes.
install -d /etc/systemd/sleep.conf.d
cat > /etc/systemd/sleep.conf.d/10-macbook.conf <<'CONF'
[Sleep]
SuspendState=mem
MemorySleepMode=s2idle
CONF
chmod 644 /etc/systemd/sleep.conf.d/10-macbook.conf
systemctl daemon-reload
echo "    MemorySleepMode=s2idle  (try 'deep' for better battery)"
echo

echo "### lid"
install -d /etc/systemd/logind.conf.d
cat > /etc/systemd/logind.conf.d/10-lid.conf <<'CONF'
[Login]
HandleLidSwitch=suspend
HandleLidSwitchExternalPower=suspend
HandleLidSwitchDocked=ignore
CONF
chmod 644 /etc/systemd/logind.conf.d/10-lid.conf
systemctl reload systemd-logind
echo "    HandleLidSwitch=suspend"
echo

echo "=========================================================="
echo " done. Test it:"
echo "     systemctl suspend"
echo " then confirm it truly resumed:"
echo "     journalctl -k -b 0 | grep 'PM: suspend exit'"
echo "=========================================================="
