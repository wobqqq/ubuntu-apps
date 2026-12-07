#!/usr/bin/env bash
#
# 00-base.sh — base system setup. Run this FIRST, before any other script.
#
# Enables the universe/multiverse components and the Flathub remote that every
# later script installs from, upgrades the system, installs codecs and core
# utilities, turns on ufw, creates an SSH key, and applies GNOME tweaks
# (HiDPI scaling, Shell extensions).
#
#   ./00-base.sh

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"
sudo -v   # ask for the sudo password once, up front

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# --- universe + multiverse (needed later for VLC, Steam, unrar, most CLI tools) ---
# A desktop install usually has both already; add-apt-repository is a no-op then.
sudo apt-get install -y software-properties-common
sudo add-apt-repository -y universe
sudo add-apt-repository -y multiverse

# --- Full system upgrade ---
sudo apt-get update
sudo apt-get full-upgrade -y

# --- Remove preinstalled apps you don't use ---
# Ubuntu ships Firefox and Thunderbird as snaps, so apt cannot remove them.
# Chrome is the browser (01-everyday.sh) and Thunderbird comes back from Flathub
# there. The `firefox` deb is only a stub that installs the snap: purge it too,
# or an update of the stub would bring the snap back.
for snap in firefox thunderbird; do
  if snap list "$snap" >/dev/null 2>&1; then
    sudo snap remove "$snap" || true
  fi
done
if [[ -n $(deb_version firefox) ]]; then
  sudo apt-get purge -y firefox
fi
sudo apt-get autoremove -y || true

# --- Codecs ---
# Ubuntu's ffmpeg is already the full build (no ffmpeg-free to swap, as on Fedora).
# ubuntu-restricted-addons adds the GStreamer codecs GNOME apps play media with;
# ubuntu-restricted-extras is left out on purpose — it stops on the Microsoft
# fonts EULA prompt.
sudo apt-get install -y ffmpeg ubuntu-restricted-addons

# --- Core utilities ---
sudo apt-get install -y \
  wget curl git make jq \
  zip unzip unrar \
  openssh-client \
  ufw flatpak gnome-shell-extension-prefs xdg-utils

# --- Flathub (the source for every Flatpak app in the other scripts) ---
# Ubuntu prefers snaps and ships no Flathub remote; App Center does not list
# Flatpaks either, so install and update them from the terminal (`flatpak update`).
flatpak remote-add --if-not-exists --user flathub https://flathub.org/repo/flathub.flatpakrepo

# --- Firewall: Ubuntu ships ufw, but turned off ---
sudo ufw --force enable
sudo ufw status verbose

# --- SSH key (ed25519; never overwrites an existing key) ---
mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
if [[ -f "$HOME/.ssh/id_ed25519" ]]; then
  echo "SSH key already exists at ~/.ssh/id_ed25519 — keeping it."
else
  ssh-keygen -t ed25519 -f "$HOME/.ssh/id_ed25519" -N "" -C "${USER}@$(hostname)"
fi

# --- HiDPI scaling (for the built-in 2560x1600 laptop panel) ---
# GNOME won't offer a true 150% scale (2560 isn't divisible by 1.5), so the trick
# is: display scale 125% + font scaling 1.2 == effective ~150%, native resolution
# stays crisp. Fractional scaling must be on for the 125% option to appear.
# NOTE: the 125% display scale itself is set by hand in Settings -> Displays.
gsettings set org.gnome.mutter experimental-features "['scale-monitor-framebuffer']" 2>/dev/null || true
gsettings set org.gnome.desktop.interface text-scaling-factor 1.2 2>/dev/null || true

# --- GNOME Shell extensions ---
# Installed from extensions.gnome.org by their numeric ID (the number in the URL,
# e.g. .../extension/779/clipboard-indicator/ -> 779). For each one we ask the
# site for the build matching the running shell version, install it per-user, and
# enable it (a freshly installed extension activates on the next login on Wayland).
# AppIndicator Support is not in the list: Ubuntu builds it in (ubuntu-appindicators).
GNOME_EXTENSIONS=(
  779    # Clipboard Indicator      — clipboard history in the top bar (Wayland-friendly)
  6281   # Wallpaper Slideshow      — rotate the desktop wallpaper on a timer
  7472   # Lock Screen Extension    — customize the lock screen
  1414   # Unblank                  — keep the screen on / readable while locked
)
if command -v gnome-extensions >/dev/null 2>&1; then
  SHELL_VER=$(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true)
  for id in "${GNOME_EXTENSIONS[@]}"; do
    info=$(curl -fsSL "https://extensions.gnome.org/extension-info/?pk=${id}&shell_version=${SHELL_VER}" 2>/dev/null || true)
    uuid=$(echo "$info" | grep -oP '"uuid":\s*"\K[^"]+' || true)
    url=$(echo "$info"  | grep -oP '"download_url":\s*"\K[^"]+' || true)
    if [[ -z "$uuid" || -z "$url" ]]; then
      echo "GNOME extension $id not available for shell $SHELL_VER — skipping."
      continue
    fi
    curl -fsSL "https://extensions.gnome.org${url}" -o "$work/ext-${id}.zip"
    gnome-extensions install --force "$work/ext-${id}.zip" || true
    # Try to enable live; on Wayland a just-installed extension can't be, so queue
    # it in gsettings and GNOME enables it on the next login.
    if ! gnome-extensions enable "$uuid" 2>/dev/null; then
      cur=$(gsettings get org.gnome.shell enabled-extensions 2>/dev/null || echo "[]")
      gsettings set org.gnome.shell enabled-extensions "$(gvariant_list_append "$cur" "$uuid")"
    fi
    echo "GNOME extension installed: $uuid"
  done
  echo "GNOME extensions ready (active after the next login)."
fi

echo
echo "Your public SSH key (add it to GitHub / GitLab / your servers):"
cat "$HOME/.ssh/id_ed25519.pub"
echo
echo "Base setup done. Next run any of: 01-everyday.sh  02-terminal.sh  03-development.sh  04-games.sh"
echo "Log out and back in so all changes take effect."
