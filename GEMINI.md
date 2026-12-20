# Ubuntu Apps Post-Install Setup Instructions

> The canonical guide for AI agents is [AGENTS.md](AGENTS.md) (conventions, checks, supply-chain and Git rules); this file summarises it for Gemini CLI.

Welcome to the `ubuntu-apps` repository context. This file provides instructional guidelines, architectural understanding, and run instructions for the post-installation setup scripts designed for Ubuntu 26.04 LTS Desktop (GNOME), optimized for backend development on hybrid-GPU laptops (specifically the Acer Predator Triton 300 SE PT316-51s).

---

## 📂 Directory Overview

This is a **Script-Based Automation & System Configuration Project**. Rather than using a single monolithic install script, it is split into specialized, modular shell scripts. This design allows users to run or copy-paste specific components safely and iteratively.

### Core Philosophy:
1. **Idempotency**: Every script is designed to be safe to run multiple times.
2. **Normal User Execution**: Scripts should be executed as a normal user; they will prompt for `sudo` internally as required.
3. **Fail-Fast**: Scripts utilize `set -euo pipefail` to ensure any error stops execution immediately, avoiding broken half-states.

---

## 🛠️ Key Files & Architecture

The repository contains modular setup scripts and hardware-specific configurations:

| Script / Directory | Group | Description |
|---|---|---|
| [`00-base.sh`](00-base.sh) | **Base** | Enablers (universe/multiverse, Flathub), system upgrade, removes the Firefox and Thunderbird snaps, codecs (ffmpeg + `ubuntu-restricted-addons`), enables ufw, SSH key creation, HiDPI desktop tweaks, desktop settings (one workspace, us+ru layouts, dock, power), and core GNOME Shell extensions. |
| [`01-everyday.sh`](01-everyday.sh) | **Everyday** | Installs standard GUI apps (VLC, Chrome, Thunderbird, LibreOffice with Russian language packs, Telegram, KeePassXC, GIMP, Xournal++, etc.), configures default MIME types, and binds **Flameshot** to the PrintScreen key. |
| [`02-terminal.sh`](02-terminal.sh) | **Terminal** | Customizes terminal with **fish** as default, **Ptyxis** terminal (Ctrl+Alt+T), **Starship** prompt, modern CLI utilities (`ripgrep`, `fd`, `bat`, `eza`, `zoxide`, `direnv`, `btop`, `ncdu`, `tmux`, `jq`, mikefarah's `yq`), and **yazi** file manager (with rich media and file previews). |
| [`03-development.sh`](03-development.sh) | **Development** | Installs backend dev tools: Docker Engine with Compose v2 and Buildx (user added to the `docker` group), `httpie`, GitHub CLI (`gh`), `lazygit`, `lazydocker`, DBeaver (Flatpak), Bruno (Flatpak), PhpStorm (installed to `/opt`), and opens firewall port `9003` for Docker-to-host Xdebug connection. |
| [`04-games.sh`](04-games.sh) | **Games** | Installs Steam (multiverse, i386 enabled) and GameMode. Provides hybrid-GPU launch configurations. |
| [`05-vpn.sh`](05-vpn.sh) | **VPN** | Installs Windscribe (GUI + CLI, verified `.deb` from its GitHub release). It manages its own firewall rules. |
| [`06-gemini-cli.sh`](06-gemini-cli.sh) | **AI CLI** | Node.js + Gemini CLI, with npm's global prefix in `~/.local`. |
| [`07-claude-code.sh`](07-claude-code.sh) | **Claude Code** | Native Claude Code binary in `~/.local/bin`, verified against the release manifest's SHA-256; updates itself. |
| [`predator-pt316-51s/`](predator-pt316-51s/) | **Hardware** | Custom configuration for the Acer Predator Triton 300 SE laptop, including `install-nvidia.sh` (the driver `ubuntu-drivers` recommends), `install-predator-sense.sh` (fans, thermal profiles, Turbo button, RGB keyboard), `fix-bluetooth.sh` (Intel AX211 dropouts) and `nvidia-cheatsheet.md` for GPU monitoring and troubleshooting. |

---

## 🚀 Usage & Workflows

### Execution Order:
To set up a fresh system, clone this repository and run scripts sequentially:

```bash
chmod +x *.sh

./00-base.sh          # Always run first (universe/multiverse / Flathub prerequisite)
./01-everyday.sh      # Everyday desktop apps
./02-terminal.sh      # Shell, Ptyxis, custom prompt, and CLI tools
./03-development.sh   # Developer utilities
./04-games.sh         # Steam & GameMode
./05-vpn.sh           # Windscribe
./06-gemini-cli.sh    # Node.js + Gemini CLI
./07-claude-code.sh   # Claude Code
```

*Note: Log out and back in after running `00-base.sh` and `02-terminal.sh` for shells, default terminals, GNOME extensions, and Flatpak icons to load properly.*

### Hardware Setup (NVIDIA / Acer Predator):
To configure the dual-GPU hybrid architecture (Intel Iris Xe + discrete NVIDIA GPU):

```bash
cd predator-pt316-51s
sudo ./install-nvidia.sh
sudo ./install-predator-sense.sh   # optional: fans, profiles, Turbo button, RGB keyboard
sudo ./fix-bluetooth.sh            # Bluetooth mouse/keyboard dropouts
```
*Note: Ubuntu's prebuilt NVIDIA modules are signed and load with Secure Boot on; a DKMS-built one needs a MOK enrolled.*

---

## 📝 Coding Standards & Guidelines for AI Assistants

When assisting in maintaining or updating this project, adhere strictly to these principles:

1. **Keep Scripts Idempotent**: Always check if a library, application, or repo is already present before installing or editing files.
2. **Error Handling**: Use `set -euo pipefail` on all new or updated shell scripts.
3. **No Redundant Prompts**: Avoid prompting the user inside scripts where possible. Use logical defaults or non-interactive flags (e.g., `apt-get install -y`, `flatpak install -y`, preseeded debconf answers).
4. **Environment Integrity**: Maintain system configuration files cleanly. When adding configurations to shells, write to modular locations (e.g., `/etc/bash.bashrc.d/` for bash, `/etc/fish/conf.d/` for fish) rather than appending to user-specific `.bashrc` or `config.fish` files unless absolutely necessary.
5. **No System Overreach**: Respect existing system services. Do not disable preinstalled firewall rules or systemd units without explicit logging or comments (e.g., enabling `ufw`).
6. **Verified Downloads**: A release binary is installed only after its SHA-256 matches the checksum its release publishes (`lib/common.sh`: `download_verified`). Never pipe a download into a shell.
7. **Checks, Not Runs**: Never run the scripts to verify an edit; run `make ready` (ShellCheck, `bash -n`, Bats).
8. **Git**: Never push to `main`; open a pull request from a branch. Everything in English.
