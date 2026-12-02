#!/usr/bin/env bash
#
# 04-games.sh — gaming on Ubuntu.
#
# Installs Steam (from multiverse) and GameMode, which applies on-demand
# performance tuning (CPU governor, etc.) while a game runs.
#
# Needs multiverse — run ./00-base.sh first.
#
#   ./04-games.sh

set -euo pipefail
sudo -v

# Steam is still a 32-bit program: it needs the i386 architecture enabled
# (a no-op when it already is).
sudo dpkg --add-architecture i386
sudo apt-get update
# steam-installer only shows debconf notes (e.g. about 32-bit NVIDIA libraries);
# noninteractive logs them instead of stopping on them.
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y steam-installer gamemode

echo "Steam installed."
echo
echo "Tips for a game's Steam launch options:"
echo "  • Better performance while playing:   gamemoderun %command%"
echo "  • Run on the NVIDIA GPU (hybrid laptop):"
echo "      __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia %command%"
echo "  • Both at once:"
echo "      gamemoderun __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia %command%"
echo
echo "For non-Steam games, enable Steam Play (Proton) in Steam > Settings > Compatibility."
