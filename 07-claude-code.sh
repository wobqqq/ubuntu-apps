#!/usr/bin/env bash
#
# 07-claude-code.sh — Claude Code: Anthropic's AI coding agent for the terminal.
#
# Installs the native Claude Code binary for the current user (~/.local/bin,
# no sudo). It keeps itself up to date in the background afterwards.
#
# Authentication is deliberately NOT scripted — you log in on first run. How:
# see the README.
#
# Needs no other script; only curl and jq (installed by ./00-base.sh).
#
#   ./07-claude-code.sh

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# --- Claude Code (native build, checked against the release manifest) ---
# The same steps as claude.ai/install.sh, without piping it into bash: resolve
# the "stable" channel, read the SHA-256 the release manifest lists for
# linux-x64, refuse the binary unless it matches, then let `claude install`
# place the launcher in ~/.local/bin. Skipped when it is already installed —
# the binary updates itself (`claude update` forces a check).
if ! command -v claude >/dev/null 2>&1 && [[ ! -x "$HOME/.local/bin/claude" ]]; then
  base="https://downloads.claude.ai/claude-code-releases"
  version=$(curl -fsSL "$base/stable")
  if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]]; then
    echo "downloads.claude.ai did not answer with a version — is it reachable from your country?" >&2
    exit 1
  fi
  sha256=$(curl -fsSL "$base/$version/manifest.json" | jq -er '.platforms["linux-x64"].checksum')
  download_verified "$base/$version/linux-x64/claude" "$work/claude" "$sha256"
  chmod +x "$work/claude"
  (cd "$work" && ./claude install stable)
fi

# --- fish: make sure ~/.local/bin is on the PATH ---
# bash gets it from Ubuntu's default ~/.profile at login; fish does not read that.
# Idempotent — fish_add_path skips a path that's already there.
if command -v fish >/dev/null 2>&1; then
  # shellcheck disable=SC2016 # expanded by fish, not bash
  fish -c 'contains "$HOME/.local/bin" $PATH; or fish_add_path "$HOME/.local/bin"' || true
fi

echo
echo "Installed: Claude Code $("$HOME/.local/bin/claude" --version 2>/dev/null || echo '?')"
echo
echo "From inside a project directory:"
echo "  claude             # start a session; the first run asks you to log in"
echo "  /login             # Claude Pro/Max subscription or an Anthropic Console API key"
echo "  /init              # write a CLAUDE.md describing the project"
echo
echo "Open a new terminal (or log out and back in) if \`claude\` is not found."
