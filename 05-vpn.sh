#!/usr/bin/env bash
#
# 05-vpn.sh — VPN client: Windscribe.
#
# Pick an exit country (geo), GUI + `windscribe-cli`; WireGuard and OpenVPN are
# bundled.
#
# Needs no other script; only curl and jq (installed by ./00-base.sh).
#
#   ./05-vpn.sh

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"
sudo -v

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# =============================================================================
# Windscribe (the .deb from its GitHub release, no apt repo)
# =============================================================================

# --- Download the current release, checked against the digest GitHub records ---
# windscribe.com's "latest" download links now answer with a web page, not the
# package; the GitHub releases of Windscribe/Desktop-App carry the same build.
tag=$(github_latest_tag Windscribe/Desktop-App)
deb="windscribe_${tag#v}_amd64.deb"
if [[ "$(deb_version windscribe)" != "${tag#v}" ]]; then
  download_verified "https://github.com/Windscribe/Desktop-App/releases/download/${tag}/${deb}" \
    "$work/$deb" "$(github_asset_sha256 Windscribe/Desktop-App "$tag" "$deb")"
  # --- Install (apt pulls in the Qt / network dependencies) ---
  # apt runs as the _apt user, which cannot read a file in a mode-700 mktemp dir.
  chmod 755 "$work" && chmod 644 "$work/$deb"
  sudo apt-get install -y "$work/$deb"
fi

echo
echo "Installed: Windscribe $(deb_version windscribe)"
echo
echo "Windscribe — log in once (GUI: Applications > Windscribe, or terminal):"
echo "  windscribe-cli login"
echo "  windscribe-cli locations          # every location: city / ISO code / nickname"
echo "  windscribe-cli connect de         # by country, city, region or nickname"
echo "  windscribe-cli connect best       # fastest one"
echo "  windscribe-cli status"
echo "  windscribe-cli disconnect"
echo
echo "Check where you are coming out:"
echo "  curl -s https://ipinfo.io/json | jq '.ip, .country, .city'"
echo
echo "The client manages its own firewall rules — leave ufw as 00-base.sh set it up."
