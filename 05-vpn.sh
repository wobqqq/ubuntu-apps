#!/usr/bin/env bash
#
# 05-vpn.sh — VPN clients: Windscribe + Cloudflare WARP.
#
# Two tools for two jobs:
#   • Windscribe — pick an exit country (geo), GUI + `windscribe-cli`
#   • Cloudflare WARP — encrypt traffic/DNS via the nearest Cloudflare edge,
#     CLI only, no location choice
#
# They can't run at the same time — both claim the default route.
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

# =============================================================================
# Cloudflare WARP (real apt repo — updates come with `apt upgrade`)
# =============================================================================

# The repository is per Ubuntu release (its codename). If an Ubuntu upgrade lands
# before Cloudflare publishes packages for it, `apt update` 404s on this source —
# replace the codename in the file below with the last LTS that works.
codename=$(sed -n 's/^VERSION_CODENAME=//p' /etc/os-release)
curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg \
  | sudo gpg --yes --dearmor --output /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ ${codename} main" \
  | sudo tee /etc/apt/sources.list.d/cloudflare-client.list >/dev/null

sudo apt-get update
sudo apt-get install -y cloudflare-warp

echo
echo "Installed:"
echo "  Windscribe $(deb_version windscribe)"
echo "  Cloudflare WARP $(deb_version cloudflare-warp)"
echo
echo "Windscribe — log in once (GUI: Applications > Windscribe, or terminal):"
echo "  windscribe-cli login"
echo "  windscribe-cli locations          # every location: city / ISO code / nickname"
echo "  windscribe-cli connect de         # by country, city, region or nickname"
echo "  windscribe-cli connect best       # fastest one"
echo "  windscribe-cli status"
echo "  windscribe-cli disconnect"
echo
echo "Cloudflare WARP — register once, then connect:"
echo "  warp-cli registration new"
echo "  warp-cli connect                  # no country choice: nearest Cloudflare edge"
echo "  warp-cli mode doh                 # or: encrypt DNS only, traffic stays direct"
echo "  warp-cli status"
echo "  warp-cli disconnect"
echo
echo "Only one of them at a time. Check where you are coming out:"
echo "  curl -s https://ipinfo.io/json | jq '.ip, .country, .city'"
echo "  curl -s https://www.cloudflare.com/cdn-cgi/trace | grep -E '^(colo|loc|warp)='"
echo
echo "The clients manage their own firewall rules — leave ufw as 00-base.sh set it up."
