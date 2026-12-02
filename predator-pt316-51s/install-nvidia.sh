#!/usr/bin/env bash
#
# install-nvidia.sh — install the proprietary NVIDIA driver on Ubuntu
# For an Acer Predator Triton 300 SE (PT316-51s): Intel Iris Xe + discrete NVIDIA
# GPU (hybrid / Optimus).
#
# What it does:
#   1. Installs ubuntu-drivers (Ubuntu's driver picker)
#   2. Installs the driver it recommends for this GPU (CUDA support included)
#   3. Checks the nouveau blacklist the driver package ships
#   4. Rebuilds the initramfs
#   5. Offers to reboot
#
# Usage:   sudo ./install-nvidia.sh
# Safe to re-run (it checks what has already been done).

set -euo pipefail

# ---- output colors ----
RED=$'\e[31m'; GRN=$'\e[32m'; YLW=$'\e[33m'; BLU=$'\e[34m'; RST=$'\e[0m'
info()  { echo "${BLU}==>${RST} $*"; }
ok()    { echo "${GRN}  ✓${RST} $*"; }
warn()  { echo "${YLW}  !${RST} $*"; }
err()   { echo "${RED}  ✗${RST} $*" >&2; }

# ---- require root ----
if [[ $EUID -ne 0 ]]; then
    err "Run with sudo:  sudo $0"
    exit 1
fi

# ---- make sure this is Ubuntu ----
if ! grep -qi '^ID=ubuntu' /etc/os-release; then
    err "This script targets Ubuntu. Aborting."
    exit 1
fi
info "Detected $(sed -n 's/^PRETTY_NAME=//p' /etc/os-release | tr -d '"')"

# ---- make sure an NVIDIA card is present ----
if ! lspci | grep -i nvidia >/dev/null; then
    err "No NVIDIA GPU found (lspci). Aborting."
    exit 1
fi
ok "NVIDIA GPU found: $(lspci | grep -iE 'nvidia' | grep -iE 'vga|3d' | sed 's/.*: //' | head -1)"

# ---- check Secure Boot ----
# Unlike Fedora's akmod, Ubuntu ships the NVIDIA modules prebuilt and signed by
# Canonical (linux-modules-nvidia-*), so they load with Secure Boot on. Only when
# no prebuilt module matches the kernel does DKMS build one, and that one needs a
# MOK enrolled on the next boot.
if command -v mokutil &>/dev/null && [[ $(mokutil --sb-state 2>/dev/null || true) == *enabled* ]]; then
    warn "Secure Boot is enabled — fine for Ubuntu's signed modules; if apt asks"
    warn "for a MOK password, set one and enroll it on the blue screen after reboot."
else
    ok "Secure Boot disabled — no module signing required"
fi

# ---- 1. ubuntu-drivers ----
info "Step 1/4: ubuntu-drivers"
apt-get update -qq
apt-get install -y ubuntu-drivers-common
ok "ubuntu-drivers ready"

# ---- 2. install the driver ----
# ubuntu-drivers picks the recommended nvidia-driver-NNN for this GPU and the
# matching signed kernel modules; it does nothing when that driver is installed.
# The driver includes nvidia-smi and the CUDA driver library (libcuda); the CUDA
# toolkit for building CUDA code is a separate package (nvidia-cuda-toolkit).
info "Step 2/4: install the recommended NVIDIA driver"
ubuntu-drivers list 2>/dev/null | sed 's/^/    /' || true
ubuntu-drivers install
ok "Driver installed"

# ---- 3. nouveau ----
# The nvidia-kernel-common package ships its own nouveau blacklist; add one only
# if it is missing, as a safety net.
info "Step 3/4: disable the open-source nouveau driver"
if grep -rqs '^blacklist nouveau' /etc/modprobe.d /lib/modprobe.d /usr/lib/modprobe.d; then
    ok "nouveau already blacklisted"
else
    printf "blacklist nouveau\noptions nouveau modeset=0\n" > /etc/modprobe.d/blacklist-nouveau.conf
    ok "Created /etc/modprobe.d/blacklist-nouveau.conf"
fi

# ---- 4. rebuild initramfs ----
info "Step 4/4: rebuild the initramfs"
update-initramfs -u
ok "initramfs rebuilt"

# ---- done ----
echo
echo "${GRN}════════════════════════════════════════════════${RST}"
echo "${GRN} Installation complete. A reboot is required.${RST}"
echo "${GRN}════════════════════════════════════════════════${RST}"
echo
echo "After rebooting, verify with:"
echo "  ${BLU}nvidia-smi${RST}                    # driver should list the GPU"
echo "  ${BLU}lsmod | grep nouveau${RST}          # should be EMPTY"
echo
read -rp "Reboot now? [y/N] " a
if [[ ${a,,} == y ]]; then
    info "Rebooting..."
    reboot
else
    warn "Remember to reboot manually: sudo reboot"
fi
