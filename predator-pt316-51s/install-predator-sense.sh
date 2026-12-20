#!/usr/bin/env bash
#
# install-predator-sense.sh — install predator-sense on the Acer Predator PT316-51s.
# predator-sense (https://github.com/wobqqq/predator-sense) is the PredatorSense-style
# control suite: the patched Linuwu-Sense driver (DKMS), thermal profiles, the Turbo
# button toggle, fan curve, RGB keyboard, battery limit and the Fn+F4 fix.
#
# What it does:
#   1. Clones the repo into /usr/local/src/predator-sense (or updates the clone)
#   2. Runs its own installer, which builds the driver with DKMS and installs the tools
#
# Usage:   sudo ./install-predator-sense.sh
# Safe to re-run: it pulls the latest main and re-runs the idempotent installer.

set -euo pipefail

RED=$'\e[31m'; GRN=$'\e[32m'; YLW=$'\e[33m'; BLU=$'\e[34m'; RST=$'\e[0m'
info()  { echo "${BLU}==>${RST} $*"; }
ok()    { echo "${GRN}  ✓${RST} $*"; }
warn()  { echo "${YLW}  !${RST} $*"; }
err()   { echo "${RED}  ✗${RST} $*" >&2; }

if [[ $EUID -ne 0 ]]; then
    err "Run with sudo:  sudo $0"
    exit 1
fi
# predator-sense adds this user to the linuwu_sense group; it reads SUDO_USER.
if [[ -z "${SUDO_USER:-}" || "$SUDO_USER" == root ]]; then
    err "Run it from your own account with sudo, not from a root login."
    exit 1
fi

if [[ "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" != *PT316-51s* ]]; then
    warn "This is not a Predator PT316-51s — predator-sense is only verified on that model."
fi

# The driver is unsigned: with Secure Boot on it does not load unless DKMS signs it
# with a MOK that is enrolled at the next boot.
if command -v mokutil >/dev/null 2>&1 && [[ $(mokutil --sb-state 2>/dev/null) == *"SecureBoot enabled"* ]]; then
    warn "Secure Boot is on: enrol the DKMS MOK when the next boot asks, or turn Secure Boot off."
fi

# main, not the v1.0.0 release: the release predates the fan curve and its fixes.
src=/usr/local/src/predator-sense
apt-get install -y git
if [[ -d "$src/.git" ]]; then
    info "Updating $src"
    git -C "$src" pull --ff-only
else
    info "Cloning predator-sense into $src"
    git clone https://github.com/wobqqq/predator-sense.git "$src"
fi
ok "predator-sense $(git -C "$src" rev-parse --short HEAD)"

info "Running the predator-sense installer"
"$src/install.sh"

echo
ok "predator-sense installed. Log out and back in once (linuwu_sense group), then try:"
echo "    profile   turbo   fan   temps   kb   battery   usbcharge"
echo "  Uninstall: sudo $src/uninstall.sh"
