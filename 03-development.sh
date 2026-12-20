#!/usr/bin/env bash
#
# 03-development.sh — backend / web development tools.
#
# Docker Engine with Compose and Buildx, CLI tools (httpie, gh, net-tools), the
# git/docker terminal UIs (lazygit, lazydocker), GUI clients (DBeaver, Bruno),
# and PhpStorm.
#
# Needs universe + Flathub — run ./00-base.sh first. yq comes from ./02-terminal.sh.
#
#   ./03-development.sh

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"
sudo -v

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# --- CLI development tools from the Ubuntu repos ---
sudo apt-get install -y \
  jq httpie gh \
  net-tools

# --- Docker Engine, Compose v2 and Buildx from the Ubuntu repos ---
# Ubuntu's docker.io, not Docker's own apt repository: no third-party source and
# key to maintain, and its version is recent enough for compose files. Buildx is
# what `docker compose build` builds with.
sudo apt-get install -y \
  docker.io docker-compose-v2 docker-buildx
sudo systemctl enable --now docker.service docker.socket

# The docker group lets you run `docker` without sudo (it is root-equivalent, so
# only on your own machine). It takes effect at the next login.
docker_group_added=false
if [[ " $(id -nG "$USER") " != *" docker "* ]]; then
  sudo usermod -aG docker "$USER"
  docker_group_added=true
fi

# --- GUI development apps from Flathub ---
flatpak install -y --user flathub \
  io.dbeaver.DBeaverCommunity \
  com.usebruno.Bruno

# --- lazygit and lazydocker: terminal UIs for git and Docker (from their releases) ---
# lazydocker is not in the Ubuntu repos, and Ubuntu's lazygit lags months behind upstream.
# Each release publishes checksums.txt; the archive is installed only if it matches.
install_release_binary() {  # repo, binary, asset name with {version}
  local repo=$1 binary=$2 pattern=$3 tag asset base
  command -v "$binary" >/dev/null 2>&1 && return 0
  tag=$(github_latest_tag "$repo")
  asset=${pattern//\{version\}/${tag#v}}
  base="https://github.com/${repo}/releases/download/${tag}"
  download_verified "$base/$asset" "$work/$asset" "$(curl -fsSL "$base/checksums.txt" | checksum_for "$asset")"
  sudo tar -xzf "$work/$asset" -C /usr/local/bin "$binary"
}
install_release_binary jesseduffield/lazygit lazygit 'lazygit_{version}_linux_x86_64.tar.gz'
# NOTE the capital "Linux" in lazydocker's asset name (lazygit uses lowercase).
install_release_binary jesseduffield/lazydocker lazydocker 'lazydocker_{version}_Linux_x86_64.tar.gz'

# --- PhpStorm (extracted into /opt) ---
if ! compgen -G '/opt/PhpStorm-*' >/dev/null; then
  echo "Fetching the latest PhpStorm download link..."
  release=$(curl -fsSL "https://data.services.jetbrains.com/products/releases?code=PS&latest=true&type=release")
  PHPSTORM_URL=$(jq -er '.PS[0].downloads.linux.link' <<<"$release")
  PHPSTORM_SHA256=$(curl -fsSL "$(jq -er '.PS[0].downloads.linux.checksumLink' <<<"$release")" | cut -d' ' -f1)
  curl -fL --progress-bar -o "$work/phpstorm.tar.gz" "$PHPSTORM_URL"
  verify_sha256 "$work/phpstorm.tar.gz" "$PHPSTORM_SHA256"
  sudo tar -xzf "$work/phpstorm.tar.gz" -C /opt
fi

# --- PhpStorm launcher: app menu entry, `phpstorm` command, pinned to the dock ---
# The tarball ships no .desktop file, so GNOME has nothing to show or pin. /opt/phpstorm
# points at the newest extracted version, so the entry survives a version change.
# StartupWMClass ties the open window to the pinned icon instead of a second one.
phpstorm_dir=$(compgen -G '/opt/PhpStorm-*' | sort -V | tail -1)
sudo ln -sfn "$phpstorm_dir" /opt/phpstorm
# Newer releases launch through the native bin/phpstorm; older ones only have phpstorm.sh.
phpstorm_bin=/opt/phpstorm/bin/phpstorm
[[ -x "$phpstorm_bin" ]] || phpstorm_bin=/opt/phpstorm/bin/phpstorm.sh
sudo ln -sfn "$phpstorm_bin" /usr/local/bin/phpstorm
sudo tee /usr/share/applications/jetbrains-phpstorm.desktop >/dev/null <<DESKTOP
[Desktop Entry]
Type=Application
Name=PhpStorm
Comment=PHP IDE
Icon=/opt/phpstorm/bin/phpstorm.svg
Exec=$phpstorm_bin %f
Terminal=false
Categories=Development;IDE;
StartupWMClass=jetbrains-phpstorm
StartupNotify=true
DESKTOP
favorites=$(gsettings get org.gnome.shell favorite-apps 2>/dev/null || echo "[]")
gsettings set org.gnome.shell favorite-apps "$(gvariant_list_append "$favorites" jetbrains-phpstorm.desktop)" 2>/dev/null || true

# --- Xdebug 3 firewall rule ---
# PhpStorm listens on port 9003; Xdebug (running inside Docker) connects back to
# it. Allow 9003 only from Docker networks, not the whole internet. Delete this
# line if you don't run PHP in Docker.
sudo ufw allow from 172.16.0.0/12 to any port 9003 proto tcp || true

echo "Development tools installed."
echo "GitHub CLI: gh auth login (once), then gh pr create, gh pr checks"
echo "Docker: docker run --rm hello-world   |   docker compose up -d   |   lazydocker"
echo "PhpStorm: in the app menu and the dock, or run: phpstorm"
if $docker_group_added; then
  echo "Log out and back in to run docker without sudo (or run: newgrp docker)."
fi
