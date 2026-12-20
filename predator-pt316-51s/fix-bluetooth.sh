#!/usr/bin/env bash
#
# fix-bluetooth.sh — stop Bluetooth dropouts on the Acer Predator PT316-51s.
# Its Intel AX211 Bluetooth is a USB device (8087:0033). USB autosuspend puts it to
# sleep between mouse/keyboard reports and USB2 LPM causes HCI timeouts, so input
# devices lag 1-3 s, disconnect, or Bluetooth stays down after resume.
#
# What it does:
#   1. btusb: enable_autosuspend=0             (/etc/modprobe.d/btusb.conf)
#   2. udev: AX211 always on, USB2 LPM off     (/etc/udev/rules.d/50-bluetooth-no-autosuspend.rules)
#   3. bluez: FastConnectable = true           (/etc/bluetooth/main.conf)
#
# Usage:   sudo ./fix-bluetooth.sh
# Safe to re-run. A reboot applies it.

set -euo pipefail

RED=$'\e[31m'; GRN=$'\e[32m'; BLU=$'\e[34m'; RST=$'\e[0m'
info()  { echo "${BLU}==>${RST} $*"; }
ok()    { echo "${GRN}  ✓${RST} $*"; }
err()   { echo "${RED}  ✗${RST} $*" >&2; }

if [[ $EUID -ne 0 ]]; then
    err "Run with sudo:  sudo $0"
    exit 1
fi

info "btusb: no autosuspend"
echo 'options btusb enable_autosuspend=0' > /etc/modprobe.d/btusb.conf
ok /etc/modprobe.d/btusb.conf

# The module option alone is not enough on every kernel; the rule also turns off
# LPM, which the module has no option for. Another adapter: its ID from `lsusb`.
info "udev: AX211 (8087:0033) never sleeps, no USB2 LPM"
cat > /etc/udev/rules.d/50-bluetooth-no-autosuspend.rules <<'RULES'
# Intel AX211 Bluetooth (8087:0033): no USB autosuspend, no USB2 hardware LPM
ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="8087", ATTR{idProduct}=="0033", TEST=="power/control", ATTR{power/control}="on"
ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="8087", ATTR{idProduct}=="0033", ATTR{power/usb2_hardware_lpm}="0"
RULES
udevadm control --reload-rules
ok /etc/udev/rules.d/50-bluetooth-no-autosuspend.rules

# Devices reconnect faster after suspend, for slightly more power.
info "bluez: FastConnectable"
conf=/etc/bluetooth/main.conf
if [[ ! -f $conf ]]; then
    apt-get install -y bluez
fi
if grep -Eq '^#?[[:space:]]*FastConnectable[[:space:]]*=' "$conf"; then
    sed -i -E 's/^#?[[:space:]]*FastConnectable[[:space:]]*=.*/FastConnectable = true/' "$conf"
elif grep -q '^\[General\]' "$conf"; then
    sed -i '/^\[General\]/a FastConnectable = true' "$conf"
else
    printf '[General]\nFastConnectable = true\n' >> "$conf"
fi
ok "$conf: $(grep -m1 '^FastConnectable' "$conf")"

echo
ok "Bluetooth fix in place. Reboot to apply it."
echo "  Check after the reboot (see README.md, section 3):"
echo "    cat /sys/module/btusb/parameters/enable_autosuspend   # N"
