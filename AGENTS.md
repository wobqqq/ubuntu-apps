# AGENTS.md

Guidance for AI coding agents (Claude Code, Gemini CLI, Codex, Cursor) working in this repository.

## What this repo is

Post-install setup for a fresh **Ubuntu 26.04 LTS Desktop (GNOME)** on a backend
developer's laptop. Not an application — a set of numbered bash scripts meant to
be **read and understood**, or copy-pasted piecemeal, as much as executed. The
checks run in Docker (`make`), the host needs only Docker with Compose and `make`; the images are listed in `docker-compose.yaml`.

## Commands

```bash
chmod +x *.sh
./00-base.sh            # always first — the rest assume universe/multiverse + Flathub
./03-development.sh     # then any group, in any order

make lint               # ShellCheck + bash -n on every script
make test               # Bats tests of lib/common.sh and tools/packages.sh
make packages           # every apt package still exists on Ubuntu 26.04 (universe, multiverse, i386)
make links              # every download the scripts use still resolves, with its checksum
make ready              # lint + test: run before every commit
```

Scripts run as the **normal user** and call `sudo` themselves. The exception
is the hardware scripts in `predator-pt316-51s/`, which require root and exit if
`$EUID -ne 0`.

**Do not run these scripts to verify an edit.** They upgrade the whole system,
remove the Firefox and Thunderbird snaps, enable `ufw`, add apt sources and the i386
architecture, change the default login shell, and write to `/etc/bash.bashrc`,
`/etc/bash.bashrc.d`, `/etc/profile.d` and `/etc/fish/conf.d`. Verify with `make ready` and by reading.

## Structure

`NN-name.sh` at the root, one per app group, executed in ascending order.
`00-base.sh` is the only hard prerequisite — it enables universe/multiverse and the
Flathub remote that every later script installs from. Beyond that, each script is
independent and safe to re-run.

Hardware-specific setup lives in its own subdirectory with its own README
(`predator-pt316-51s/` — NVIDIA driver, predator-sense, Bluetooth fix and a
cheatsheet for one laptop model), so the
root scripts stay machine-agnostic.

Our own GNOME Shell extensions live in `gnome-extensions/<uuid>/`; `00-base.sh`
copies them into `~/.local/share/gnome-shell/extensions` and enables them.
Our WirePlumber hook (Bluetooth output becomes the default on connect) lives in
`wireplumber/`; `00-base.sh` installs it system-wide.

## Script conventions

Every root script follows the same shape — match it when adding one:

1. `#!/usr/bin/env bash`, then a header comment: name + one-line purpose, what it
   installs, which script it depends on, and the invocation (`#   ./05-vpn.sh`).
2. `set -euo pipefail`, then `sudo -v` to collect the password once up front.
3. Body split by `# --- Section name ---` comments.
4. A closing `echo` block: what got installed, the commands the user now has, and
   anything needing a logout/reboot.

**Idempotency is a hard requirement** — everything is re-run regularly to update.
Guard with `command -v`, `deb_version`, `[[ -f ]]`, `grep -qxF`, `--if-not-exists`,
and append `|| true` to best-effort desktop tweaks (`gsettings`, `usermod`) so a
failure on one machine doesn't abort the script.

**Where packages come from**, in order of preference:

- `apt-get install -y` — system and CLI tools (`apt-get`, not `apt`: its CLI is not
  stable for scripts). A package that asks a debconf question gets its answer
  preseeded with `debconf-set-selections`.
- `flatpak install -y --user flathub` — GUI apps (no root, no password prompt)
- GitHub release binary into `/usr/local/bin` — only when Ubuntu has no package,
  ships a different tool under the name, or lags far behind
  (lazygit, lazydocker, starship, yq, yazi). Pattern: `github_latest_tag`, then
  `download_verified` into the script's `$work` dir (a `mktemp -d` removed by an
  `EXIT` trap), then `sudo install`. **Every binary is checked against the SHA-256
  its release publishes** (`checksums.txt`, a `.sha256` file, or the digest GitHub
  records for the asset) and refused on a mismatch or a missing checksum — never
  `curl | sh`, never an unchecked download. A vendor `.deb` from a release
  (Windscribe) follows the same pattern, then `sudo apt-get install -y` on the file.
- `npm install -g` with the prefix moved to `~/.local` (`06-gemini-cli.sh`), so
  global installs never need sudo and never leave root-owned files in `~/.npm`.
- A per-user vendor binary with a checksummed manifest (`07-claude-code.sh`:
  `manifest.json` from downloads.claude.ai, then `claude install`) — the vendor's
  `install.sh` is read and its steps reproduced, never piped into bash. A script
  that needs no root (like this one) skips `sudo -v`.

Pinned URLs that will go stale get a `NOTE:` comment saying where to refresh them
(see the PhpStorm block in `03-development.sh`).

## Shared helpers (`lib/common.sh`)

Scripts `source "$(dirname "$0")/lib/common.sh"` after `set -euo pipefail`:

- `add_custom_keybinding ID NAME COMMAND BINDING` — a GNOME shortcut appended to
  `custom-keybindings` without clobbering the user's (`gvariant_list_append`
  handles the `@as []` / `[]` / non-empty forms). GNOME's built-in bindings must
  be cleared first (`show-screenshot-ui`, `screenshot`) because they win.
- `github_latest_tag`, `github_asset_sha256`, `checksum_for`, `verify_sha256`,
  `download_verified` — the checked-download pattern above. A `GITHUB_TOKEN` in
  the environment lifts the API's 60 requests an hour.
- `deb_version PKG` — the installed version of a package, empty when it isn't.
- `sudo_append_once FILE LINE` — append a line to a root-owned file once.

Every helper is covered in `tests/common.bats`; a new one comes with its tests.

**Shell integration** (`02-terminal.sh`): bash and fish are always wired up as a
pair — `/etc/bash.bashrc.d/<tool>.sh` guarded by `case $- in *i*)` and
`/etc/fish/conf.d/<tool>.fish` guarded by `status is-interactive; and command -q`.
Not `/etc/profile.d`: Ubuntu's bash reads it only in login shells, and a GNOME
terminal starts a non-login one; `02-terminal.sh` makes `/etc/bash.bashrc` source
`/etc/bash.bashrc.d`. Environment variables every process needs belong in
`/etc/profile.d`. Adding a shell tool means
writing both files, system-wide, not touching dotfiles.

## Comments and docs

Comments explain **why**, not what: why `ubuntu-restricted-extras` is skipped,
why Windscribe comes from GitHub and not windscribe.com, why 125% scaling plus 1.2
font scaling instead of 150%, why Ubuntu's `yq` package is skipped. Keep them in **English** regardless of the language of the conversation, and few:
the code says what, a comment says why.

`README.md` (and `GEMINI.md`'s table) is the user-facing documentation and must stay in sync with the
scripts. Adding a script means three edits: a row in the table at the top, a line
in the Quick start block, and a `## Group (\`NN-name.sh\`)` section in script
order, before `## Requirements`. Sections document *usage* — the commands the
installed tool gives you — not a restatement of what the script installs.

## Pipelines

Never `cmd | grep -q` under `pipefail`: `grep -q` exits at the first match, the
writer gets SIGPIPE and the pipeline fails as if nothing matched. Capture first
(`[[ $(cmd) == *x* ]]`) or `grep … >/dev/null`.

## Git workflow

- `main` is protected: **never push to it and never force-push.** Every change goes
  through a pull request: a branch off the latest `main` (`fix/…`, `feat/…`,
  `chore/…`, `docs/…`), `git push -u origin <branch>`, a pull request with the
  template filled in, merged once CI is green.
- Code, comments, commit messages, pull requests and documentation are written in
  **English**.
