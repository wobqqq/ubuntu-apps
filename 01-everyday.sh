#!/usr/bin/env bash
#
# 01-everyday.sh — everyday desktop apps.
# Browser, mail, chat, office suite, media players, image tools, files, password
# manager, screenshots.
# Also sets sensible default apps and puts Flameshot on the PrintScreen key.
#
# Needs universe/multiverse + Flathub — run ./00-base.sh first.
#
#   ./01-everyday.sh

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"
sudo -v

# --- Apps from the Ubuntu repos ---
# pipewire-alsa is what VLC's ALSA output (set below) plays through.
sudo apt-get install -y \
  vlc audacious pipewire-alsa \
  gthumb gimp xournalpp \
  keepassxc filezilla transmission-gtk \
  flameshot

# --- LibreOffice: the whole suite, in Russian, with Russian spell checking ---
# From the Ubuntu repos, not Flathub: Ubuntu 26.04 tracks the current LibreOffice
# release, and the native build uses the system's dictionaries and fonts.
# `libreoffice` pulls in every component (Writer, Calc, Impress, Draw, Math, Base);
# libreoffice-gnome gives it the GTK look and GNOME file dialogs. Carlito and
# Caladea are metric-compatible with Calibri and Cambria, so .docx files from
# Microsoft Office keep their layout.
sudo apt-get install -y \
  libreoffice libreoffice-gnome \
  libreoffice-l10n-ru libreoffice-help-ru \
  hunspell-ru hyphen-ru mythes-ru \
  fonts-crosextra-carlito fonts-crosextra-caladea

# --- Apps from Flathub (per-user, no password prompts) ---
# Thunderbird is org.mozilla.thunderbird_esr: Flathub ended org.mozilla.Thunderbird
# and rebases it to the ESR app, whose .desktop file is the one mailto: needs.
flatpak install -y --user flathub \
  com.google.Chrome \
  org.mozilla.thunderbird_esr \
  org.telegram.desktop \
  org.gnome.gitlab.somas.Apostrophe

# --- Default applications (browser, mail, media players) ---
xdg-settings set default-web-browser com.google.Chrome.desktop 2>/dev/null || true
xdg-mime default com.google.Chrome.desktop x-scheme-handler/http x-scheme-handler/https 2>/dev/null || true
xdg-mime default org.mozilla.thunderbird_esr.desktop x-scheme-handler/mailto 2>/dev/null || true
xdg-mime default vlc.desktop \
  video/mp4 video/x-matroska video/webm video/quicktime \
  video/x-msvideo video/mpeg video/x-flv video/3gpp video/x-ms-wmv 2>/dev/null || true
xdg-mime default audacious.desktop \
  audio/mpeg audio/flac audio/x-flac audio/x-wav audio/wav \
  audio/ogg audio/x-vorbis+ogg audio/mp4 audio/aac audio/x-aac audio/opus 2>/dev/null || true

# --- VLC: keep the sound when seeking ---
# Through PipeWire's PulseAudio layer VLC 3 often goes silent after seeking with
# the arrow keys; the ALSA output (pipewire-alsa) and no time-stretch keep it.
# Software video decoding and a larger file cache keep audio and video in step after a jump.
vlcrc="$HOME/.config/vlc/vlcrc"
set_config_line "$vlcrc" aout alsa
set_config_line "$vlcrc" audio-time-stretch 0
set_config_line "$vlcrc" avcodec-hw none
set_config_line "$vlcrc" file-caching 1500

# --- Put Flameshot on the PrintScreen key ---
# First free the key from GNOME's built-in screenshot tool (it otherwise wins).
gsettings set org.gnome.shell.keybindings show-screenshot-ui "[]"          2>/dev/null || true
gsettings set org.gnome.shell.keybindings screenshot "[]"                   2>/dev/null || true
gsettings set org.gnome.settings-daemon.plugins.media-keys screenshot "[]"  2>/dev/null || true

# Then add a custom shortcut Print -> `flameshot gui`, keeping the shortcuts you already have.
add_custom_keybinding flameshot 'Flameshot' 'flameshot gui' 'Print'

echo "Everyday apps installed. Press PrintScreen to test Flameshot."
