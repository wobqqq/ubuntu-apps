#!/usr/bin/env bash
#
# tools/check-packages.sh — fail when an apt package the scripts install no longer exists.
# Runs in an ubuntu:26.04 container (CI): enables universe, multiverse and i386 like
# 00-base.sh and 04-games.sh, then looks every package up. Packages from vendor
# repositories are skipped.
set -euo pipefail
cd "$(dirname "$0")/.."

SKIPPED=(cloudflare-warp)   # 05-vpn.sh adds Cloudflare's own repository first

sed -i 's/^Components:.*/Components: main restricted universe multiverse/' /etc/apt/sources.list.d/ubuntu.sources
dpkg --add-architecture i386
apt-get update -qq >/dev/null

missing=0
while read -r pkg; do
  [[ " ${SKIPPED[*]} " == *" $pkg "* ]] && { echo "skipped  $pkg (vendor repository)"; continue; }
  candidate=$(apt-cache policy "$pkg" | awk '/Candidate:/ { print $2 }')
  if [[ -n "$candidate" && "$candidate" != "(none)" ]]; then
    echo "ok       $pkg ($candidate)"
  else
    echo "MISSING  $pkg"; missing=1
  fi
done < <(tools/packages.sh apt)
exit "$missing"
