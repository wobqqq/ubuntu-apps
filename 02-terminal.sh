#!/usr/bin/env bash
#
# 02-terminal.sh — a nicer, more powerful terminal.
#
# Installs fish, the Ptyxis terminal, the Starship prompt, a set of modern CLI
# tools (ripgrep, fzf, bat, fd, eza, zoxide, direnv, btop, tmux, yq, ...) and the
# yazi file manager. Wires everything into bash and fish so it works in every shell.
#
# Needs universe — run ./00-base.sh first.
#
#   ./02-terminal.sh

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"
sudo -v

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# --- Shell, terminal and modern CLI tools from the Ubuntu repos ---
sudo apt-get install -y \
  fish ptyxis \
  btop tmux ncdu \
  ripgrep fzf bat fd-find glow \
  eza zoxide direnv \
  jq \
  poppler-utils imagemagick 7zip chafa
# jq/yq + the poppler/imagemagick/7zip/chafa group are also yazi's preview and
# extract dependencies (JSON/YAML, PDF, images, archives).

# Debian renames two binaries to dodge older packages that took the names
# (bat -> batcat, fd -> fdfind); link the usual names, which /usr/local/bin puts first.
sudo ln -sf /usr/bin/batcat /usr/local/bin/bat
sudo ln -sf /usr/bin/fdfind /usr/local/bin/fd

# --- yq (the Go one, from its release) ---
# Ubuntu's `yq` package is a different program — a Python jq wrapper with another
# syntax — so take mikefarah/yq's binary, checked against the digest GitHub records.
if ! command -v yq >/dev/null 2>&1 || [[ "$(yq --version 2>/dev/null)" != *mikefarah* ]]; then
  YQ_VER=$(github_latest_tag mikefarah/yq)
  download_verified "https://github.com/mikefarah/yq/releases/download/${YQ_VER}/yq_linux_amd64" \
    "$work/yq" "$(github_asset_sha256 mikefarah/yq "$YQ_VER" yq_linux_amd64)"
  sudo install -m755 "$work/yq" /usr/local/bin/yq
fi

# --- Make fish your default login shell ---
FISH_BIN=$(command -v fish)
grep -qxF "$FISH_BIN" /etc/shells || echo "$FISH_BIN" | sudo tee -a /etc/shells >/dev/null
sudo chsh -s "$FISH_BIN" "$USER"

# --- Make Ptyxis the default terminal, bound to Ctrl+Alt+T ---
gsettings set org.gnome.desktop.default-applications.terminal exec 'ptyxis'  2>/dev/null || true
gsettings set org.gnome.desktop.default-applications.terminal exec-arg '-x'  2>/dev/null || true
sudo update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator /usr/bin/ptyxis 50 2>/dev/null || true
sudo update-alternatives --set x-terminal-emulator /usr/bin/ptyxis 2>/dev/null || true
# Ubuntu binds Ctrl+Alt+T to GNOME's built-in "launch terminal", which can still
# open gnome-terminal on a system upgraded from an older release. Free the key,
# then add a custom shortcut, keeping the ones you already have.
gsettings set org.gnome.settings-daemon.plugins.media-keys terminal "[]" 2>/dev/null || true
add_custom_keybinding ptyxis 'Ptyxis' 'ptyxis --new-window' '<Control><Alt>t'

# --- Starship prompt (the official release binary, newer than Ubuntu's) ---
# The same binary starship.rs/install.sh fetches, checked against the .sha256 the release publishes.
if ! command -v starship >/dev/null 2>&1; then
  asset="starship-x86_64-unknown-linux-musl.tar.gz"
  base="https://github.com/starship/starship/releases/latest/download"
  download_verified "$base/$asset" "$work/$asset" "$(curl -fsSL "$base/$asset.sha256" | tr -d '[:space:]')"
  tar -xzf "$work/$asset" -C "$work" starship
  sudo install -m755 "$work/starship" /usr/local/bin/starship
fi

# --- yazi file manager (not in the Ubuntu repos: the release binary) ---
# yazi publishes no checksum file; GitHub records a SHA-256 for every release asset.
if ! command -v yazi >/dev/null 2>&1; then
  YAZI_VER=$(github_latest_tag sxyazi/yazi)
  asset="yazi-x86_64-unknown-linux-gnu"
  download_verified "https://github.com/sxyazi/yazi/releases/download/${YAZI_VER}/${asset}.zip" \
    "$work/yazi.zip" "$(github_asset_sha256 sxyazi/yazi "$YAZI_VER" "${asset}.zip")"
  unzip -q "$work/yazi.zip" -d "$work"
  sudo install -m755 "$work/${asset}/yazi" "$work/${asset}/ya" /usr/local/bin/
fi

# --- yazi rich text previews: Markdown -> glow, JSON -> jq, YAML -> yq ---
# (images and PDF pages already preview via chafa). Uses the `piper` plugin.
if command -v ya >/dev/null 2>&1; then
  ya pkg add yazi-rs/plugins:piper 2>/dev/null || true
  mkdir -p "$HOME/.config/yazi"
  [[ -f "$HOME/.config/yazi/yazi.toml" ]] && cp -f "$HOME/.config/yazi/yazi.toml" "$HOME/.config/yazi/yazi.toml.bak"
  cat > "$HOME/.config/yazi/yazi.toml" <<'EOF'
# Rich text previews. $w = pane width, $1 = the file being previewed.
[plugin]
prepend_previewers = [
  { url = "*.md",       run = 'piper -- CLICOLOR_FORCE=1 glow -w=$w -s dark "$1"' },
  { url = "*.markdown", run = 'piper -- CLICOLOR_FORCE=1 glow -w=$w -s dark "$1"' },
  { url = "*.json",     run = 'piper -- jq -C . "$1"' },
  { url = "*.yaml",     run = 'piper -- yq -C -P eval . "$1"' },
  { url = "*.yml",      run = 'piper -- yq -C -P eval . "$1"' },
]
EOF
fi

# --- Wire everything into bash and fish, system-wide ---
# fish auto-sources /etc/fish/conf.d/*.fish. Ubuntu's bash reads /etc/profile.d
# only in login shells, and a GNOME terminal starts a non-login one, so the bash
# side goes to /etc/bash.bashrc.d, sourced from /etc/bash.bashrc — which every
# interactive bash reads, login shells included (via /etc/profile).
sudo mkdir -p /etc/fish/conf.d /etc/bash.bashrc.d
# shellcheck disable=SC2016 # expanded by bash.bashrc, not here
sudo_append_once /etc/bash.bashrc \
  'for f in /etc/bash.bashrc.d/*.sh; do [ -r "$f" ] && . "$f"; done; unset f'

# Starship prompt
sudo tee /etc/bash.bashrc.d/starship-prompt.sh >/dev/null <<'EOF'
case $- in *i*) command -v starship >/dev/null 2>&1 && eval "$(starship init bash)" ;; esac
EOF
sudo tee /etc/fish/conf.d/starship.fish >/dev/null <<'EOF'
status is-interactive; and command -q starship; and starship init fish | source
EOF

# zoxide — a smarter `cd` (adds `z <dir>` and `zi`; plain cd still works)
sudo tee /etc/bash.bashrc.d/zoxide.sh >/dev/null <<'EOF'
case $- in *i*) command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)" ;; esac
EOF
sudo tee /etc/fish/conf.d/zoxide.fish >/dev/null <<'EOF'
status is-interactive; and command -q zoxide; and zoxide init fish | source
EOF

# eza — a modern `ls` (aliased to ls/ll/la/lt). In bash, Ubuntu's default
# ~/.bashrc runs later and redefines ls/ll/la; delete those lines there to keep eza.
sudo tee /etc/bash.bashrc.d/eza-aliases.sh >/dev/null <<'EOF'
case $- in *i*)
  if command -v eza >/dev/null 2>&1; then
    alias ls='eza --group-directories-first'
    alias ll='eza -l  --group-directories-first --git'
    alias la='eza -la --group-directories-first --git'
    alias lt='eza --tree --level=2'
  fi ;;
esac
EOF
sudo tee /etc/fish/conf.d/eza-aliases.fish >/dev/null <<'EOF'
if status is-interactive; and command -q eza
    alias ls 'eza --group-directories-first'
    alias ll 'eza -l  --group-directories-first --git'
    alias la 'eza -la --group-directories-first --git'
    alias lt 'eza --tree --level=2'
end
EOF

# direnv — auto-loads a project's .envrc on cd in (run `direnv allow` once per project)
sudo tee /etc/bash.bashrc.d/direnv.sh >/dev/null <<'EOF'
case $- in *i*) command -v direnv >/dev/null 2>&1 && eval "$(direnv hook bash)" ;; esac
EOF
sudo tee /etc/fish/conf.d/direnv.fish >/dev/null <<'EOF'
status is-interactive; and command -q direnv; and direnv hook fish | source
EOF

# yazi `y` wrapper — cd into the last dir you browsed on exit (plain `yazi` still works)
sudo tee /etc/bash.bashrc.d/yazi-wrapper.sh >/dev/null <<'EOF'
case $- in *i*)
  if command -v yazi >/dev/null 2>&1; then
    y() {
      local tmp cwd; tmp=$(mktemp -t "yazi-cwd.XXXXXX")
      yazi "$@" --cwd-file="$tmp"
      cwd=$(command cat -- "$tmp") && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
      rm -f -- "$tmp"
    }
  fi ;;
esac
EOF
sudo tee /etc/fish/conf.d/yazi-wrapper.fish >/dev/null <<'EOF'
if status is-interactive; and command -q yazi
    function y
        set tmp (mktemp -t "yazi-cwd.XXXXXX")
        yazi $argv --cwd-file="$tmp"
        if set cwd (command cat -- "$tmp"); and test -n "$cwd"; and test "$cwd" != "$PWD"
            builtin cd -- "$cwd"
        end
        rm -f -- "$tmp"
    end
end
EOF

echo "Terminal setup done. Open a new terminal (Ctrl+Alt+T) to see it. Default shell is now fish (next login)."
