# nix-config

A personal [Nix](https://nixos.org/) flake managing user (Home Manager)
configuration on macOS (`aarch64-darwin`) and Omarchy (Arch + Hyprland).

There is no application code here — every change is configuration that gets
evaluated by Nix and activated on a host.

## Contents

- [Overview](#overview)
- [Initial setup](#initial-setup)
- [Installing Nix](#installing-nix)
- [Home Manager (standalone)](#home-manager-standalone)
- [macOS setup](#macos-setup)
- [Omarchy setup](#omarchy-setup)
- [Steam Deck setup](#steam-deck-setup)
- [Everyday commands](#everyday-commands)
- [Services](#services)
- [Application configuration](#application-configuration)
- [License](#license)

## Overview

Each host is a standalone Home Manager configuration in `flake.nix`,
`homeConfigurations."<user>@<host>"`, built from
`home-manager/hosts/home-<host>.nix`.

The repo is expected to live at `~/dev/nix-config`.

## Initial setup

These steps are common to every platform.

### Generate SSH keys

Generate a key on the new system so it can clone this repo from GitHub, then add
the public key to your GitHub account.

```sh
ssh-keygen -t ed25519 -C "abcdef@gmail.com"
cat ~/.ssh/id_ed25519.pub
```

### Clone the repository

`git` may not be available yet, so pull it into a temporary `nix shell` for the
session instead of installing it.

```sh
nix shell --extra-experimental-features nix-command --extra-experimental-features flakes nixpkgs#git
mkdir -p ~/dev && git clone git@github.com:mirhnaz/nix-config.git ~/dev/nix-config
```

## Installing Nix

Install Nix first:

```sh
# Installs upstream Nix (not the Determinate distribution) via the
# Determinate Systems installer.
curl -fsSL https://install.determinate.systems/nix | sh -s -- install
```

## Home Manager (standalone)

Used on every host (macOS, Omarchy). Home Manager builds straight from the
flake, so there's nothing to link into `~/.config/home-manager`. The first
switch runs Home Manager from its flake, since it isn't installed yet;
`-b backup` moves any existing dotfile it would overwrite to `*.backup`:

```sh
nix run home-manager/master -- switch -b backup --flake ~/dev/nix-config/.#<user>@<host>
```

After that, `nh home switch --ask` (see [Everyday commands](#everyday-commands))
does the same.

## macOS setup

macOS (`aarch64-darwin`) follows the shared flow —
[Initial setup](#initial-setup), [Installing Nix](#installing-nix), and
[Home Manager (standalone)](#home-manager-standalone) — with the macOS-specific
notes below.

1. **git** comes from the Xcode Command Line Tools

   ```sh
   xcode-select --install
   ```

2. **Home Manager** uses the Mac's flake target when you reach the
   [Home Manager](#home-manager-standalone) step:

   ```sh
   nix run home-manager/master -- switch -b backup --flake ~/dev/nix-config/.#nazishhussainmir@kfin-mbp-mac
   ```

3. **Set fish as the login shell** — see
   [Fish shell](#fish-shell) under Application configuration.

4. **Ghostty** — the nixpkgs `ghostty` package is Linux-only, so the app itself
   is installed via Homebrew (declared in `macos/Brewfile`, see below), while its
   configuration is managed declaratively by Home Manager in
   `home-manager/hosts/home-mac.nix`.

5. **Non-Nix channels** — on macOS this repo runs *standalone* Home Manager (no
   nix-darwin), so the flake only manages Nix packages. Homebrew, global `uv`
   tools, and hand-downloaded apps are tracked separately under `macos/`. After
   the Home Manager switch, run:

   ```sh
   # Homebrew formulae + casks (and uv tools) — adopts already-installed apps
   brew bundle install --file=~/dev/nix-config/macos/Brewfile

   # Global uv tools, if you skipped brew or want them brew-independent
   # (grep + xargs, so it works from fish as well as bash)
   grep -v -e '^#' -e '^$' ~/dev/nix-config/macos/uv-tools.txt | xargs -n1 uv tool install

   # Hand-downloaded / App Store apps — open the checklist and reinstall each
   open ~/dev/nix-config/macos/apps.md
   ```

   After installing or removing apps, run `macos-apps` (`bin/macos-apps`, on
   `PATH` via Home Manager) to regenerate the inventory in `macos/apps.md`: it
   sorts every app in `/Applications` into Homebrew, App Store, work-managed,
   Apple or manual, and names the Homebrew cask for manual installs that have
   one.

   See [`macos/README.md`](macos/README.md) for the full bootstrap order, how to
   re-snapshot state after installing new things, and when adopting nix-darwin
   becomes worthwhile.

## Omarchy setup

[Omarchy](https://omarchy.org/) (Arch + Hyprland) runs standalone Home Manager
on top of the distro, while Omarchy owns its desktop and terminal dotfiles
(`~/.bashrc`, `~/.config/hypr/`, `~/.config/omarchy/`, Ghostty, Kitty, foot,
alacritty, btop) so all desktop settings can be changed directly through
Omarchy's UI. Home Manager manages fish, git, starship, and CLI packages.

1. **Install Omarchy** and set the hostname to match the flake output (or add a
   new `mir@<host>` entry to `flake.nix` and a `home-manager/hosts/` file):

   ```sh
   sudo hostnamectl set-hostname mir-omarchy-pc
   ```

2. **SSH key and clone** — `git` ships with Omarchy, so no `nix shell` is
   needed. Generate a key and add it to GitHub as in
   [Generate SSH keys](#generate-ssh-keys), then:

   ```sh
   mkdir -p ~/dev && git clone git@github.com:mirhnaz/nix-config.git ~/dev/nix-config
   ```

3. **Install Nix** with the Determinate Systems installer (see
   [Installing Nix](#installing-nix)), then open a new terminal so
   `/etc/profile.d/nix.sh` puts `nix` on `PATH`.

4. **Move Omarchy's starship config aside.** Home Manager owns
   `~/.config/starship.toml` (the shared config in `common.nix` mirrors
   Omarchy's and uses named colours, so Omarchy themes still apply):

   ```sh
   mv ~/.config/starship.toml ~/.config/starship.toml.omarchy
   ```

5. **First Home Manager switch.** `-b backup` moves any file Home Manager
   would overwrite (e.g. Omarchy's `~/.config/git/config`) to `*.backup`:

   ```sh
   nix run home-manager/master -- switch -b backup --flake ~/dev/nix-config/.#mir@mir-omarchy-pc
   ```

   From then on, `nh home switch --ask` works.

6. **Hook Home Manager into bash.** Omarchy's login shell stays bash (Omarchy
   relies on it; don't `chsh` to fish, launch `fish` from bash instead). Add
   this line near the bottom of `~/.bashrc`, after Omarchy's own lines:

   ```sh
   . "$HOME/.config/hm/bashrc.sh"
   ```

   It loads the Home Manager session variables (`NH_FLAKE`, `PATH`), the shared
   aliases and atuin's bash hooks. See
   [Shell shortcuts](#shell-shortcuts-fish--bash).

7. **Apps come from the distro, not Nix** (Nix-built GUI apps need nixGL on a
   foreign distro). Install GUI apps with `omarchy pkg add` / Omarchy's menu.
   Emacs is the exception: it comes from Nix (see [Doom Emacs](#doom-emacs)).

8. **Optional: SSH access from the Mac** for remote edits and rollouts:

   ```sh
   omarchy pkg add openssh
   sudo systemctl enable --now sshd
   # then, on the Mac:
   ssh-copy-id mir@mir-omarchy-pc
   ```

Things to avoid afterwards:

- **Letting Home Manager manage files Omarchy owns** (`~/.bashrc`, hypr,
  omarchy shell, ghostty, kitty, foot, alacritty, btop): Omarchy's UI rewrites
  them, which breaks against read-only store symlinks. That's why
  `home-omarchy.nix` doesn't import `ghostty.nix` or `kitty.nix`, or add GUI
  packages of its own.
- **Over non-interactive SSH** (`ssh host 'cmd'`), Omarchy's `.bashrc` returns
  before the Home Manager line, so aliases and `NH_FLAKE` aren't set. Use
  `ssh host 'bash -lc "nh home switch ~/dev/nix-config"'` with an explicit
  flake path.

## Steam Deck setup

SteamOS keeps `/usr` read-only, and full Determinate Nix fails there because it
writes `/usr/local/bin/determinate-nixd`. Use Lix, which stores everything under
`/home` and `/etc`:

```sh
curl --proto '=https' --tlsv1.2 -sSf -L https://install.lix.systems/lix | sh -s -- install steam-deck
```

If an earlier install failed, first clear the mount it leaves on a deleted
directory (`findmnt /nix` shows `//deleted`):

```sh
sudo systemctl stop nix.mount
sudo mkdir -p /home/.steamos/offload/nix
```

Rex Rune is prebuilt in its own binary cache; without it the Deck compiles it.
Put this in `/etc/nix/nix.custom.conf` (each setting on one line, or Nix stops
working), then run `sudo systemctl restart nix-daemon`:

```text
extra-substituters = https://rex-rune.cachix.org
extra-trusted-public-keys = rex-rune.cachix.org-1:a4YAUumUdnqntmKL5x1x7tg5v6JQ7Th2S8oBIZlO71E=
```

In a new terminal, clone this repo to `~/dev/nix-config` and switch:

```sh
nix run home-manager/master -- switch -b backup --flake ~/dev/nix-config/.#deck@steamdeck
```

SteamOS updates keep this setup: everything is in `/home`, and the few files Nix
needs in `/etc` are on SteamOS's keep list. Ghostty comes from nixpkgs here.

Then add this line at the bottom of `~/.bashrc` (bash stays the login shell), and
log out and back in so Plasma finds the new apps:

```sh
. "$HOME/.config/hm/bashrc.sh"
```

**Rex** (`home-manager/rex-steamdeck.nix`): the server runs as the user service
`rex`, and Rex Rune is the client. From another machine, add the host
`ssh://deck@steamdeck`. A switch never restarts the server, because that ends its
sessions; after an update run `systemctl --user restart rex`. `nix flake update`
updates the server, but Rex Rune is pinned: bump its tag in `flake.nix`.

## Everyday commands

The `nh` helper (installed via Home Manager) is the preferred entrypoint for
rebuilds.

```sh
nh home switch --ask        # Ask for confirmation before applying
```

### Update flake inputs

```sh
nix flake update
```

### Continuous integration

`.github/workflows/check.yml` evaluates every flake output on push and pull
request (`nix eval` of each home config's derivation path — nothing is
built). Run the same checks locally before pushing:

```sh
nix fmt -- --ci          # nixfmt via treefmt; plain `nix fmt` rewrites the files
nix flake show
nix eval --raw '.#homeConfigurations."mir@mir-omarchy-pc".activationPackage.drvPath'
nix eval --raw '.#homeConfigurations."nazishhussainmir@kfin-mbp-mac".activationPackage.drvPath'
```

The repo is `nixfmt`-formatted and CI fails on drift, so run `nix fmt` before
committing.

Flake inputs are bumped automatically: `.github/workflows/update-flake.yml`
runs `nix flake update` every Monday, evaluates every output, and only if
that passes opens a pull request (branch `update-flake-lock`) and merges it
straight away. `check.yml` skips lock-only PRs (a run on a bot-authored PR
would just wait for manual approval), so the in-job checks are the gate. If
they fail, no PR appears and the run shows red in the Actions tab. Afterwards
just `git pull` and `nh home switch` on each host as usual. It can also be run by
hand from the Actions tab. One-time repo setting: Settings → Actions → General
→ "Allow GitHub Actions to create and approve pull requests".

### Garbage collection

`nh clean user --keep 5 --keep-since 14d` runs weekly on macOS via a launchd
agent (`programs.nh.clean` in `home-manager/common.nix`). On Omarchy, Home
Manager's user systemd manager is disabled (`systemd.user.enable = false` in
`home-manager/hosts/home-omarchy.nix`) so switches don't run `sd-switch`
against Arch's `systemd --user`; run garbage collection manually there:

```sh
nh clean user    # Clean user profiles
```

Clean a specific profile:

```sh
nix profile list
nh clean profile -a nixGL   # nixGL is the profile name; -a asks for confirmation
```

## Services

### Tailscale

```sh
sudo tailscale up -authkey tskey-auth-KEY   # Get the key from the Tailscale console
```

## Application configuration

The shell prompt uses [starship](https://starship.rs/), configured once for
every host in `home-manager/common.nix` — no manual setup step is required.
The layout mirrors Omarchy's shipped `starship.toml` and uses named colours, so
Omarchy's themes still restyle it. On a fresh Omarchy install move Omarchy's
copy aside before the first switch:

```sh
mv ~/.config/starship.toml ~/.config/starship.toml.omarchy
```

Over SSH the prompt starts with `⇄ <hostname>` so a remote shell is obvious
(fish and Omarchy's bash alike). Each host file sets its own hostname colour
(`programs.starship.settings.hostname.style`): macOS green (the default),
Omarchy purple.

On macOS, a daily `launchd` agent (`launchd.agents.brew-check`) runs
`brew-sync --check` in the background and caches missing `macos/Brewfile`
items, outdated Homebrew packages, and untracked top-level installs to
`~/.cache/hm/brew-status`; new fish shells display that summary instantly.
Run `brew-sync` to update/upgrade and install missing Brewfile items, or
`brew-sync --status` for the full breakdown.

### Streaming the Mac to Omarchy (Sunshine + Moonlight)

Sunshine on the Mac is installed by hand from its
[GitHub releases](https://github.com/LizardByte/Sunshine/releases) (no Homebrew
cask). Use a build newer than 2026.914: that one pins the pointer to the
top-left corner once the main display's ID changes. If the pointer moves but
clicks and keys do nothing, Sunshine is missing Accessibility permission.

On Wi-Fi, macOS's AWDL radio (AirDrop/AirPlay) stalls the stream twice a second.
`awdl-guard` keeps it off only while a stream is active:

```sh
sudo ~/dev/nix-config/bin/awdl-guard install    # re-run after editing the script
awdl-guard status
sudo ~/dev/nix-config/bin/awdl-guard uninstall
```

It also switches the Dell to the sRGB colour profile while streaming, because
Sunshine sends colours in whatever profile the display uses, and puts the
previous profile back afterwards. BetterDisplay must be running for that.

Stock Moonlight 6.2.0 shows the Mac washed out on Hyprland. On Omarchy, build the
patched one and make it the app-menu default (re-run if an update breaks it):

```sh
~/dev/nix-config/bin/moonlight-patched install
```

In Moonlight on Omarchy, set "Capture system keyboard shortcuts" to "always" so
Cmd shortcuts reach the Mac; Ctrl+Alt+Shift+Z releases them.

### Omarchy family user switching

The working `mir`/`ayaan` setup is tracked in
[`omarchy/system/family-switch`](omarchy/system/family-switch), alongside the
custom bar widget in `omarchy/omarchy/plugins/mir.switch-user`. It uses Omarchy's existing UWSM
desktop command and the upstream
[omarchy-multi-user](https://github.com/drodol/omarchy-multi-user) bar widget,
with a local helper that avoids SDDM's failing second-greeter path.

Boot still automatically enters `mir`. The first Switch user opens tty3's
normal username/password login; signing in as `ayaan` automatically starts his
desktop. Later switches lock the current desktop and resume the other one,
retaining both users' open applications. No passwords are stored. Ayaan's
desktop is not started automatically at boot.

After cloning this repo, or after changing these system-side files, run:

```sh
omarchy-family-setup
# Before the repo's bin directory is on PATH:
bash ~/dev/nix-config/bin/omarchy-family-setup
```

This explicit setup command requests sudo. It installs the shared helper at
`/usr/local/bin/omarchy-family-switch`, merges a tty3-only block into Ayaan's
`.bash_profile`, enables the standard password-based `getty@tty3.service`, and
installs each user's switch widget before their bar's power button. It saves
backups and prints a rollback command. It does not reboot, restart SDDM, log
anyone out, or switch the screen. The setup is intentionally outside Home
Manager activation: HM manages neither system login services nor Ayaan's home.

Prerequisites: `mir` and `ayaan` must already exist with initialized, independent
Omarchy desktops and plain `shell.json` files; Ayaan needs a Bash login shell
and a password. Account creation, administrator permissions, user provisioning,
and SDDM's boot-autologin configuration remain separate. The old custom SDDM
Family theme is not required by this workaround and is not installed here.

The explicit setup command installs `mir.switch-user` and generates Ayaan's
widget from it; do not copy his entire home or manage it through mir's Home
Manager configuration.

Validation without changing live sessions:

```sh
python3 omarchy/system/family-switch/check-switching.py
shellcheck bin/omarchy-family-setup omarchy/system/family-switch/*.sh \
  omarchy/system/family-switch/omarchy-family-switch omarchy/system/family-switch/ayaan-tty3.bash
/usr/local/bin/omarchy-family-switch --check  # from mir's desktop terminal, no sudo
```

UWSM's startup preflight must explicitly allow tty3 (`uwsm check may-start -v
3`); its default permits only tty1. The profile block excludes SSH, graphical
terminals, other consoles, and already-running UWSM desktops.

Keep SSH open for the first live test after deployment. Verify `mir → ayaan →
mir → ayaan` retains both desktops' windows. If the physical seat freezes on
mir's occupied tty1, the recovery that worked on this host is `sudo chvt 3`
followed by `sudo chvt 1`; restarting SDDM would instead terminate desktops.

### Shell shortcuts (fish + bash)

Aliases and abbreviations are defined once in `home-manager/aliases.nix` and
reach fish on every host automatically. For a bash that Home Manager does not
manage (Omarchy), add this single line at the bottom of `~/.bashrc`:

```sh
. "$HOME/.config/hm/bashrc.sh"
```

It loads the Home Manager session variables, the generated
`~/.config/hm/aliases.sh` (so the same shortcuts work in bash), and atuin's
bash hooks (`~/.config/hm/atuin.sh`).

### Doom Emacs

Every host gets GUI Emacs from Nix (`home-manager/doom.nix`), and the Doom
config in `doom/` is linked to `~/.config/doom`. Doom itself is a git checkout
that updates itself, so install it once per machine, after the Home Manager
switch:

```sh
git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs
~/.config/emacs/bin/doom install
```

`e <file>` opens a file in a window, or in the terminal over SSH (starting the
Emacs daemon if needed), and is `$EDITOR`; `sp` opens `~/notes/scratch.md`,
which is local to each machine. Close with `C-x #`. Evil is on, so Doom's
prefix is `SPC` in normal state.

From an app launcher, open "Emacs (Client)" on Omarchy or "Emacs Client" on
macOS: they share the daemon with `e`. Plain Emacs would be a separate instance,
so it is hidden on Omarchy (on macOS the client needs `Emacs.app`, so it stays).

After editing `init.el` or `packages.el`, or pulling changes to them, run
`doom sync` on each machine. Restart the daemon to load any config change:
`emacsclient -e '(kill-emacs)'`.

### Fish shell

Fish is installed and configured for every host via `home-manager/common.nix`.
To make it the **login shell** on macOS, register and switch to the
Home-Manager-provided fish (not on Omarchy, which relies on bash):

```sh
sudo sh -c 'echo $HOME/.nix-profile/bin/fish >> /etc/shells'
chsh -s $HOME/.nix-profile/bin/fish
```

## License

Released under the [MIT License](LICENSE) — free to use, copy, and adapt.
