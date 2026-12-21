# ubuntu-apps

[![CI](https://github.com/wobqqq/ubuntu-apps/actions/workflows/ci.yml/badge.svg)](https://github.com/wobqqq/ubuntu-apps/actions/workflows/ci.yml)
[![Download links](https://github.com/wobqqq/ubuntu-apps/actions/workflows/links.yml/badge.svg)](https://github.com/wobqqq/ubuntu-apps/actions/workflows/links.yml)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-26.04%20LTS-E95420?logo=ubuntu&logoColor=white)](https://ubuntu.com/desktop)
[![ShellCheck](https://img.shields.io/badge/ShellCheck-clean-brightgreen)](Makefile)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Post-install app setup for a fresh **Ubuntu 26.04 LTS Desktop (GNOME)**, tuned
for a backend developer's machine. The Ubuntu port of
[fedora-apps](https://github.com/wobqqq/fedora-apps): the same groups, apps and
conventions, with apt in place of dnf.

Instead of one giant script, the setup is split into small, **readable scripts you
can run — or just copy-paste from — one group at a time**:

| Script | Group | What it installs |
|---|---|---|
| [`00-base.sh`](00-base.sh) | **Base** (run first) | universe/multiverse, Flathub, system upgrade, codecs, core utils, firewall, SSH key, desktop tweaks |
| [`01-everyday.sh`](01-everyday.sh) | **Everyday** | Browser, mail, chat, LibreOffice, media players, image tools, files, password manager, screenshots |
| [`02-terminal.sh`](02-terminal.sh) | **Terminal** | fish, Ptyxis, Starship, modern CLI tools, yq, yazi file manager |
| [`03-development.sh`](03-development.sh) | **Development** | Docker + Compose, httpie, GitHub CLI, lazygit/lazydocker, DBeaver, Bruno, PhpStorm |
| [`04-games.sh`](04-games.sh) | **Games** | Steam + GameMode |
| [`05-vpn.sh`](05-vpn.sh) | **VPN** | Windscribe client (GUI + CLI) |
| [`06-gemini-cli.sh`](06-gemini-cli.sh) | **AI CLI** | Node.js + Gemini CLI (AI coding agent in the terminal) |
| [`07-claude-code.sh`](07-claude-code.sh) | **Claude Code** | Claude Code, Anthropic's AI coding agent in the terminal (native build) |

## Quick start

Clone the repo on a fresh system and run the groups you want. **Run `00-base.sh`
first** — the rest assume universe/multiverse and Flathub are enabled.

```bash
chmod +x *.sh

./00-base.sh          # always first
./01-everyday.sh      # desktop apps
./02-terminal.sh      # terminal power-up
./03-development.sh   # dev tools
./04-games.sh         # Steam
./05-vpn.sh           # Windscribe
./06-gemini-cli.sh    # Node.js + Gemini CLI
./07-claude-code.sh   # Claude Code
```

Run them as your **normal user** (not with sudo) — each script calls `sudo`
itself when it needs to. Every script is independent and safe to re-run.

> **Note:** `02-terminal.sh` makes **fish** your default login shell and sets
> **Ptyxis** as the default terminal (Ctrl+Alt+T). Log out and back in for those
> — and for Flatpak apps to appear in the menu — to take effect.

---

## Base (`00-base.sh`)

Foundation for everything else. Not apps, but the setup they depend on:

- **universe + multiverse** — needed for VLC, Steam, unrar and most CLI tools
- **Full system upgrade** and removal of the preinstalled Firefox and Thunderbird snaps
  (Chrome replaces Firefox; Thunderbird is reinstalled from Flathub by `01-everyday.sh`)
- **Codecs** — `ffmpeg` (already the full build on Ubuntu) + `ubuntu-restricted-addons`
  (GStreamer codecs; `ubuntu-restricted-extras` is skipped — it stops on the MS fonts EULA)
- **Core utilities** — `wget curl git make jq`, `zip unzip unrar`, `openssh-client`
- **Flathub** remote for Flatpak apps (Ubuntu ships none; App Center does not show
  Flatpaks — update them with `flatpak update`)
- **Firewall** — Ubuntu ships **ufw** turned off; the script enables it
- **SSH key** — generates an ed25519 key (never overwrites an existing one)
- **HiDPI scaling** — fractional scaling + 1.2 font scaling for the laptop panel
- **Desktop settings** — what you would otherwise click through in Settings:
  - one fixed workspace (no empty spare one in the overview)
  - English + Russian keyboard layouts, switched with <kbd>Super</kbd>+<kbd>Space</kbd>
  - Dock auto-hidden at the bottom of every display, 64 px icons, Trash shown, drives hidden;
    desktop icons top left, no Home folder; Enhanced Tiling off
  - Power: balanced mode, power saver on low battery, screen off after 5 minutes,
    suspend after 2 idle hours (battery and AC), the power button suspends,
    battery percentage in the top bar
- **GNOME Shell extensions** — installed from extensions.gnome.org (active after the next login):
  - **Clipboard Indicator** — clipboard history in the top bar (Wayland-friendly)
  - **Wallpaper Slideshow** — rotate the desktop wallpaper on a timer
  - **Lock Screen Extension** — customize the lock screen
  - **Unblank** — keep the screen on / readable while locked
  - **Astra Monitor** — CPU, memory, disk, network and sensors in the top bar; click a monitor
    for details and its top processes, right-click → Preferences to choose what is shown
  - **IP Finder** — public IP and its country in the top bar; click it for details and a map (handy to check the VPN is up)
  - **WeatherPanel** — current weather in the top bar; click it for hourly and multi-day forecasts,
    location and units in its settings (Extensions app → WeatherPanel)

  AppIndicator Support is not installed: Ubuntu builds it in.
- **Lock Screen Clock Style** — our own extension ([`gnome-extensions/`](gnome-extensions/)):
  dims the whole lock screen wallpaper and shadows the clock, so the white text
  stays readable on any picture. How dark: the `rgba(0, 0, 0, 0.35)` line in its
  `stylesheet.css`; edit it in the repo and re-run `./00-base.sh`, then log out and in.
  It only runs while the screen is locked, so Extensions shows it as off otherwise.
- **Sound output follows Bluetooth** — a WirePlumber hook of ours ([`wireplumber/`](wireplumber/)):
  Bluetooth headphones or a speaker become the output as soon as they connect;
  when they disconnect, sound goes back to the laptop speakers, not to an HDMI port.
  Picking an output by hand in Settings → Sound still works until the next connect.
  Check what is the default now: `wpctl status` (the `*` under Sinks).

---

## Everyday (`01-everyday.sh`)

| App | What it is |
|---|---|
| **Google Chrome** *(Flatpak)* | Web browser — set as the default |
| **Thunderbird** *(Flatpak, ESR)* | Mail client — set as the default for `mailto:` links |
| **Telegram** *(Flatpak)* | Messenger |
| **LibreOffice** | Office suite — Writer, Calc, Impress, Draw, Math, Base; Russian interface, help and spell checking, Calibri/Cambria-compatible fonts for .docx |
| **VLC** | Universal video player — set as the default for video |
| **Audacious** | Lightweight audio player — set as the default for audio |
| **GThumb** | Image viewer with light editing |
| **GIMP** | Full image editor (Photoshop alternative) |
| **Xournal++** | Handwritten notes and PDF annotation |
| **KeePassXC** | Password manager (local vault) |
| **FileZilla** | FTP / SFTP client |
| **Transmission** | Torrent client — a clicked `.torrent` opens in the running window too |
| **Flameshot** | Screenshot tool — **bound to the PrintScreen key**, allowed to capture the screen on Wayland |
| **wl-clipboard** | `wl-copy` / `wl-paste` — lets terminal apps (Claude Code) paste a copied screenshot |
| **Apostrophe** *(Flatpak)* | Markdown editor with live preview |

**Flameshot:** press <kbd>PrintScreen</kbd> to start a region capture (annotate,
arrow, blur, then copy or save). If it says *Unable to capture screen*, the
screenshot permission was denied once: re-run `./01-everyday.sh`, and answer
**Allow** if GNOME asks again. Paste a copied screenshot into Claude Code with
<kbd>Ctrl</kbd>+<kbd>V</kbd>.

**Transmission:** Ubuntu's AppArmor profile for it blocks D-Bus between two copies
of the app, so a `.torrent` clicked while Transmission is open went nowhere, and
*Open Folder* did nothing. The script adds two rules in
`/etc/apparmor.d/local/transmission-gtk` (kept across package upgrades) and reloads
the profile; no reboot needed. Denials still show up in `journalctl | grep transmission-gtk`.

**VLC:** the script sets the ALSA audio output, turns off audio time-stretch and
hardware video decoding, and raises the file cache to 1500 ms, so the sound no
longer disappears after seeking with the arrow keys. Change them back in
**Tools → Preferences** (<kbd>Ctrl</kbd>+<kbd>P</kbd>): *Audio → Output module*,
*Input / Codecs → Hardware-accelerated decoding*; time-stretch and the cache are
under *Show settings: All*. Close VLC before running the script — it rewrites
its settings file on exit.

---

## Terminal (`02-terminal.sh`)

The biggest group — turns the terminal into a comfortable place to work.

### Shell & prompt
| Tool | What it is |
|---|---|
| **fish** | Friendly shell with smart autocompletion (set as default login shell) |
| **Ptyxis** | Modern GNOME terminal (default terminal, <kbd>Ctrl</kbd>+<kbd>Alt</kbd>+<kbd>T</kbd>) |
| **Starship** | Fast, informative prompt (git branch, language versions, exit status) |

### Modern CLI tools
| Tool | Replaces | Example |
|---|---|---|
| **ripgrep** (`rg`) | grep | `rg "TODO" --type php` |
| **fd** (`fd-find`) | find | `fd -e log` — find all `.log` files (Ubuntu names it `fdfind`; the script links `fd`) |
| **bat** | cat | `bat app.py` — syntax highlighting + line numbers (Ubuntu names it `batcat`; the script links `bat`) |
| **eza** | ls | aliased to `ls` / `ll` / `la` / `lt` (tree) |
| **zoxide** | cd | `z proj` jumps to your most-used "proj" dir; `zi` picks interactively |
| **fzf** | — | fuzzy finder: `vim $(fzf)`, or <kbd>Ctrl</kbd>+<kbd>R</kbd> for history |
| **glow** | — | `glow README.md` — render Markdown in the terminal |
| **btop** | top/htop | `btop` — interactive CPU/RAM/net/disk monitor |
| **ncdu** | du | `ncdu /` — find what's eating disk space |
| **tmux** | — | terminal multiplexer; sessions survive SSH drops |
| **jq** | — | `curl … | jq .` — pretty-print & query JSON |
| **yq** | — | `yq . docker-compose.yml` — same, for YAML (mikefarah's Go `yq` from its release: Ubuntu's `yq` package is a different tool) |
| **direnv** | — | auto-loads a project's `.envrc` on `cd` in (run `direnv allow` once) |

### Shell integration

fish reads `/etc/fish/conf.d`. Ubuntu's bash reads `/etc/profile.d` only in login
shells, so the bash side lives in `/etc/bash.bashrc.d/*.sh`, sourced by one line the
script appends to `/etc/bash.bashrc`. Ubuntu's default `~/.bashrc` runs after it and
redefines `ls` / `ll` / `la` — delete those aliases there to get eza's in bash.

### yazi — terminal file manager
`yazi` is a fast three-pane file manager with live previews and vim keys.

```bash
yazi          # open the file manager
y             # open it, then cd the shell into the last dir you browsed
```

Previews are wired up out of the box: **images & PDFs** via chafa, **Markdown →
glow**, **JSON → jq**, **YAML → yq**.

**Example — jump around and inspect:**
```bash
z myproject          # zoxide jumps to the project
ll                    # eza long listing with git status
rg "createUser" -A3   # ripgrep the call sites
bat src/User.php      # read a file with highlighting
y                     # browse files, cd on exit
```

---

## Development (`03-development.sh`)

| Tool | What it is |
|---|---|
| **Docker** | Docker Engine with Compose v2 and Buildx — `docker compose up -d`. You are added to the `docker` group, so no `sudo`: log out and back in once after the first run |
| **httpie** | Human-friendly HTTP client — `http GET :8000/api name==bob` |
| **gh** | GitHub CLI — pull requests, CI runs and issues from the terminal. Sign in once with `gh auth login` |
| **net-tools** | Classic network utilities (`ifconfig`, `netstat`, …) |
| **lazygit** | Terminal UI for git — stage/commit/branch/rebase/stash by keyboard. Run `lazygit` |
| **lazydocker** | Terminal UI for Docker/compose — browse containers, tail logs, exec. Run `lazydocker` |
| **DBeaver** *(Flatpak)* | Universal database GUI client |
| **Bruno** *(Flatpak)* | Offline, git-friendly API client (REST/GraphQL) |
| **PhpStorm** | PHP IDE, extracted to `/opt` — in the app menu and pinned to the dock; `phpstorm .` opens the current directory |

**Examples:**
```bash
docker run --rm hello-world                               # check Docker works without sudo
docker compose up -d                                       # start the stack in the current dir
http POST :8000/login email==me@x.com password==secret   # HTTPie request
gh pr create --fill                                        # open a pull request for the current branch
lazygit                                                    # git UI in the current repo
lazydocker                                                 # inspect running containers
```

> The script also opens firewall port **9003** for Xdebug from Docker containers.
> Delete that line in the script if you don't run PHP in Docker.

---

## Games (`04-games.sh`)

Installs **Steam** (`steam-installer` from multiverse, with the i386 architecture
it needs) and **GameMode**. Useful Steam launch options (per game →
Properties → Launch Options):

```bash
gamemoderun %command%                                              # perf tuning while playing
__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia %command%   # run on the NVIDIA GPU
```

Enable **Steam Play (Proton)** in Steam → Settings → Compatibility to run Windows
games.

---

## VPN (`05-vpn.sh`)

**Windscribe** — change your exit country (60+ countries), kill switch,
ad/tracker blocking. Official desktop client, GUI plus the `windscribe-cli`
command; WireGuard and OpenVPN are bundled, nothing else to install. Log in once
(GUI: Applications → Windscribe → *Login*), after that the CLI is usually faster:

```bash
windscribe-cli login
windscribe-cli locations           # all locations: city / ISO code / nickname
windscribe-cli connect de          # by country, city, region or nickname
windscribe-cli connect "Frankfurt"
windscribe-cli connect best        # fastest server
windscribe-cli status
windscribe-cli disconnect
```

No need to disconnect before switching countries — a new `connect` just moves the
tunnel. Extras: `windscribe-cli ip rotate` (new IP in the same country, Pro),
`windscribe-cli connect de wireguard` (location + protocol), `windscribe-cli
firewall on|off` (kill switch).

The client keeps its own firewall rules, so **ufw stays exactly as `00-base.sh`
configured it** — no ports to open.

> **Updates:** Windscribe publishes no apt repo — the script downloads the `.deb`
> from the latest [GitHub release](https://github.com/Windscribe/Desktop-App/releases)
> (checked against the SHA-256 GitHub records), and `apt upgrade` won't touch it.
> Re-run `./05-vpn.sh` when a new version comes out; it only downloads when the
> release is newer than what is installed.

Troubleshooting: if the app says it can't reach its background service, check
`systemctl status windscribe-helper`.

### Where am I coming out?

```bash
curl -s https://ipinfo.io/json | jq '.ip, .country, .city'
```

(`jq` comes from [`00-base.sh`](00-base.sh).)

### Prefer no proprietary client?

Generate a WireGuard config in your Windscribe account (Config Generator) and
hand it to NetworkManager, which speaks WireGuard natively — no extra package
needed:

```bash
nmcli connection import type wireguard file ~/Downloads/Windscribe-XXX.conf
nmcli connection up Windscribe-XXX
```

Lighter and wired into the GNOME VPN toggle (Settings → Network can't *edit* a
WireGuard profile, only switch it on/off), but you lose the client's features
(auto-connect per network, kill switch, R.O.B.E.R.T. blocking).

---

## AI CLI (`06-gemini-cli.sh`)

**Gemini CLI** is an AI coding agent that runs in the terminal: it reads and
edits files in the current directory, runs shell commands, and asks you to
confirm each step. Installs Node.js 20+ and the CLI from npm.

Global npm packages land in `~/.local` (the script sets `npm config set prefix`),
so `npm i -g` never needs sudo and updates are just a re-run of the script.

### Get an API key

Authentication is **not** scripted — you paste a key on first run.

1. Open **<https://aistudio.google.com/apikey>** (Google account, no card).
2. **Create API key** → copy it (`AIza…`).
3. Run `gemini` in a project directory → `/auth` → **Use Gemini API Key** → paste.

> **Do not enable billing** on that Google Cloud project. Attaching a card
> converts it to the paid tier and the free quota disappears for good.

Free-tier quota is per model, so pick the right one with `/model`:

| Model | Free requests/day | Good for |
|---|---|---|
| **Flash** | ~1500 | everything routine — reading code, boilerplate, logs, docs |
| **Pro** | ~50 | hard problems only; an agent burns 5–15 requests per task |

> **"Sign in with Google" is dead.** The free Gemini Code Assist tier for
> individuals was shut down on **2026-06-18** — picking that option fails with
> *"This client is no longer supported for Gemini Code Assist for individuals"*.
> The API key path above goes to a different backend and is still free.
> If AI Studio is blocked in your country, connect a VPN first
> ([`05-vpn.sh`](05-vpn.sh)).

### Using it

```bash
cd ~/Projects/ubuntu-apps
gemini                      # start a session in this directory
gemini -p "list every package these scripts install"   # one-shot, no UI
```

Then just describe the task in plain language — *"explain what 05-vpn.sh does"*,
*"add a Node.js install to 03-development.sh"*. Every file edit and command needs
your confirmation.

| Input | What it does |
|---|---|
| `@README.md` | pull a specific file into context (Tab completes paths) |
| `!apt list --installed` | run a shell command directly; bare `!` toggles shell mode |
| `/help` | list all commands |
| `/auth` | switch authentication method |
| `/model` | switch model (use this to stay on Flash) |
| `/clear` | wipe the context when the agent goes off the rails |
| `/compress` | summarize history when the context window fills up |
| `/stats` | tokens and requests used this session |
| <kbd>Esc</kbd> | interrupt the current answer |
| <kbd>Ctrl</kbd>+<kbd>C</kbd> ×2 | quit |

### Project context

Drop a `GEMINI.md` in the repo root and it's loaded automatically on every run in
that directory — the cheapest way to stop the agent guessing your conventions:

```markdown
# ubuntu-apps

Numbered bash scripts that set up a fresh Ubuntu Desktop, run in order.

Rules:
- bash with `set -euo pipefail`, comments in English
- everything idempotent: re-running must not break the system
- apt for CLI tools, `flatpak --user` for GUI apps
```

The CLI also asks whether to **trust the folder** on first run in a new
directory. Trust the specific repo, not the parent `Projects` dir — trust lets it
load that folder's config, custom commands and MCP servers.

### Qwen Code

The script has a commented-out line for **Qwen Code** (a fork of Gemini CLI with
prompts tuned for Qwen3-Coder). It's left off on purpose: the free Qwen OAuth
login was shut down on **2026-04-15**, so it now needs a paid Alibaba *Coding
Plan* or a third-party provider key. The free fallback is OpenRouter with a
`:free` model — 50 requests/day, and not Qwen3-Coder. Uncomment the line only if
you actually have a key.

---

## Claude Code (`07-claude-code.sh`)

**Claude Code** is Anthropic's AI coding agent for the terminal: it reads and
edits the files of the current directory, runs commands, and asks before it
changes anything. The script installs the native build for your user
(`~/.local/bin/claude`, no sudo, no Node.js needed) — the same binary
`claude.ai/install.sh` fetches, checked against the SHA-256 in the release
manifest instead of piping the installer into bash. It then updates itself in
the background; `claude update` checks right away.

### Log in

Authentication is **not** scripted. Run `claude` in a project directory and pick
one of:

- a **Claude Pro / Max** subscription (opens the browser to log in), or
- an **Anthropic Console** API key (pay per use).

`/login` switches account later, `/logout` signs out.

### Using it

```bash
cd ~/Projects/ubuntu-apps
claude                                   # interactive session in this directory
claude -p "list every package these scripts install"   # one-shot, prints and exits
claude -c                                # continue the last conversation here
claude doctor                            # check the installation and updates
```

| Input | What it does |
|---|---|
| `@README.md` | pull a specific file into context |
| `!apt list --installed` | run a shell command directly |
| `/init` | write a `CLAUDE.md` describing the project (loaded on every run) |
| `/model` | switch model |
| `/clear` | start over with an empty context |
| `/compact` | summarize the history when the context fills up |
| `/help` | list all commands |
| <kbd>Shift</kbd>+<kbd>Tab</kbd> | cycle permission modes (ask before edits / accept edits / plan) |
| <kbd>Esc</kbd> | interrupt the current answer |

Like `GEMINI.md` for Gemini CLI, a `CLAUDE.md` in the repo root is loaded on every
run — this repo ships one that points at `AGENTS.md`.

---

## What gets installed from where

Nothing is downloaded and run blindly. In order of preference:

| Source | Used for | Trust |
|---|---|---|
| **Ubuntu archive** (main, universe, multiverse) | most CLI tools and system packages, VLC, Steam, the NVIDIA driver | signed by Ubuntu, checked by apt |
| **Flathub** (per-user) | GUI apps | signed Flatpak remote |
| **Upstream releases** | starship, yq, yazi, lazygit, lazydocker, Windscribe, PhpStorm | the archive is installed only if its SHA-256 matches the checksum the release publishes (`checksums.txt`, a `.sha256` file, or the digest GitHub records) |
| **extensions.gnome.org** | GNOME Shell extensions | downloaded over HTTPS from the official site; it publishes no checksums |
| **npm** | Gemini CLI | the npm registry, into `~/.local` (no sudo) |
| **downloads.claude.ai** | Claude Code | the binary is installed only if its SHA-256 matches the one in the release's `manifest.json`; into `~/.local` (no sudo) |

The GitHub API allows 60 anonymous requests an hour; if a script hits the limit, export a `GITHUB_TOKEN` and run it again.

## Checks

The scripts are checked on every change, in Docker (the host needs only Docker with Compose and `make`; the images are listed in `docker-compose.yaml`):

```bash
make lint       # ShellCheck + bash -n on every script
make test       # Bats tests of the shared helpers and the package lists
make packages   # every apt package still exists on Ubuntu 26.04 (universe, multiverse, i386)
make links      # every download, and the checksum it is verified against, still resolves
```

`make links` also runs on GitHub Actions for every pull request that touches the scripts, and by hand from the Actions tab.

## Requirements

- Ubuntu 26.04 LTS Desktop (GNOME) — a fresh install
- Internet access and sudo privileges

## License

[MIT](LICENSE)
