# AGENTS.md

This file provides guidance to coding agents working with code in this repository.

## Repository purpose

A personal Nix flake managing user (Home Manager) configuration on macOS (aarch64-darwin), Omarchy (Arch + Hyprland, x86_64-linux) and a Steam Deck (SteamOS, x86_64-linux). There is no application code here; every change is configuration that gets evaluated by Nix and activated on a host.

**Current deployments (as of 2027-01): macOS, Omarchy and the Steam Deck — all standalone Home Manager.** There are no NixOS configurations (the NixOS, Pop!_OS and older MBP hosts were removed 2026-09; recover them from git history if needed). Test changes on the live hosts.

## Apply / rebuild commands

The repo lives at `~/dev/nix-config`. The `nh` helper is installed via Home Manager (see `home-manager/common.nix`) and is the preferred entrypoint:

```sh
# Home Manager (auto-detects from $USER@$(hostname) on every host)
nh home switch --ask

# Update inputs (run from repo root)
nix flake update

# Garbage collection
nh clean user
```

### Always sync and activate all three hosts after changes

Changes can be made on any of the three machines. Whenever `~/dev/nix-config` changes, **always** complete the full rollout across all of them (after getting user confirmation per global preferences):

1. **Validate:** `nix fmt -- --ci` and `nix eval` all three `homeConfigurations` (`activationPackage.drvPath`).
2. **Commit and push** to `origin/main`.
3. **Activate on the machine you are on:** `nh home switch ~/dev/nix-config`.
4. **Pull and activate on the other two** over SSH:

   | Host | SSH address |
   |---|---|
   | macOS | `nazishhussainmir@kfin-mbp-mac` |
   | Omarchy | `mir@mir-omarchy-pc` |
   | Steam Deck | `deck@steamdeck` |

   ```sh
   ssh -o ConnectTimeout=5 <address> 'bash -s' <<'EOS'
   export PATH="$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:$PATH"
   cd ~/dev/nix-config && git pull --ff-only && nh home switch ~/dev/nix-config
   EOS
   ```
5. **Verify:** `git rev-parse --short HEAD` matches on all three and `git status --short` is empty.

Things to know:

- Always send commands through `bash -s` as above: the Mac's login shell is fish, which rejects bash syntax.
- The Deck uses Tailscale SSH in `check` mode, so logging in to it may print a `login.tailscale.com` link and wait. Show the user the link and ask them to approve it; don't treat it as a hang.
- If a host has uncommitted changes or can't fast-forward, stop and ask. Never discard them.
- If a host is asleep or offline, finish the others and say clearly which one still needs syncing.
- Changes to docs only (`README.md`, `AGENTS.md`) need the pull but no switch.

When `nh` is unavailable (fresh install, before first switch), fall back to:

```sh
home-manager switch --flake ~/dev/nix-config/.#mir@mir-omarchy-pc
```

## CI

`.github/workflows/check.yml` runs on push to `main` and on PRs. It does `nix fmt -- --ci` (nixfmt, via the flake's `formatter` output), `nix flake show`, plus a pure `nix eval` of every home config's `activationPackage.drvPath` — nothing is built. `nix flake check` is *not* used: it ignores `homeConfigurations`. When adding a host, add it to the matrix.

Run the same evals locally before pushing (see README, "Continuous integration").

`.github/workflows/update-flake.yml` runs `nix flake update` every Monday (or on manual dispatch), evaluates every output the same way, and only if that passes opens a PR on branch `update-flake-lock` and merges it in the same job (`gh pr merge --merge --delete-branch`). The PR is authored by github-actions[bot], so a `check.yml` run on it would sit in "awaiting approval"; `check.yml` therefore has `paths-ignore: [flake.lock]` on `pull_request` and the in-job checks are the gate. The merge is pushed with `GITHUB_TOKEN`, so `check.yml` does *not* run again on main. Post-merge workflow on each host: `git pull` then `nh home switch --ask`; nothing else is automated. The host lists in that workflow mirror `check.yml`'s matrices; update both when adding a host. Needs the repo setting "Allow GitHub Actions to create and approve pull requests".

## Formatting / linting

The whole repo is `nixfmt`-formatted and CI fails on drift. Run `nix fmt` from the repo root before committing (there is no pre-commit hook). `nixfmt` is also installed via `home-manager/common.nix` for editor use.

## Architecture

### Flake outputs (`flake.nix`)

- `homeConfigurations."<user>@<host>"` — standalone Home Manager. Modules: `./home-manager/hosts/home-<host>.nix`. Three entries: `mir@mir-omarchy-pc`, `deck@steamdeck` (`home-steamdeck.nix`, SteamOS with Lix) and `nazishhussainmir@kfin-mbp-mac` (`home-mac.nix`).

Each passes `inputs` via `extraSpecialArgs` so modules can reference flake inputs.

When adding a new host, both an entry in `flake.nix` *and* the corresponding host file under `home-manager/hosts/` are required.

### Home Manager layout (`home-manager/`)

Layered imports — each host file picks its layers:

- `common.nix` — the **universal super-import**, shared by *every* home config (macOS and Linux): packages, shell (fish), git, starship (single shared prompt config, see the Omarchy section), nh (with weekly `nh clean user` via `programs.nh.clean` on macOS; disabled on Omarchy where `systemd.user.enable = false` keeps HM out of Arch's user systemd), and fonts. Anything meant for all machines lives here or is imported from here.
- `linux.nix` — shared by the Linux hosts (Omarchy, Steam Deck); imports `common.nix` and adds the CLI packages, the `gh` git credential helper and `systemd.user.enable = false`. Put Linux-wide settings here, not in the host files.
- `aliases.nix` — **all shell shortcuts.** `home.shellAliases` (plain aliases, HM fans them out to fish and to bash/zsh if ever enabled) + `programs.fish.shellAbbrs`, and on Linux a generated POSIX copy at `~/.config/hm/aliases.sh` for shells HM doesn't manage (Omarchy's bash). Edit shortcuts here, nowhere else.
- `hosts/home-<host>.nix` — **every** host file sets `home.username` and `home.homeDirectory` (`home.stateVersion` is shared in `common.nix`), picks which layers to import, adds host-specific packages and program configs (e.g. `home-mac.nix` imports `common.nix`, `ghostty.nix`, `kitty.nix`, and `fastfetch.nix`, and adds btop, `launchd.agents.brew-check`, and the `brew-status` `fish_greeting`; `home-omarchy.nix` imports only `linux.nix` and `fastfetch-omarchy.nix` and leaves desktop/terminal configs to Omarchy; `home-steamdeck.nix` imports `linux.nix`, `ghostty.nix` and `rex-steamdeck.nix`, and turns `systemd.user.enable` back on for the Rex server).

When adding a new program: prefer `home-manager/common.nix` if it should run everywhere (guard platform-specific bits with `isDarwin`/`isLinux`), or the host file if it's truly per-machine. macOS-specific bits go in `home-manager/hosts/home-mac.nix`.

### Ghostty (`home-manager/ghostty.nix`)

macOS and the Steam Deck: theme (`"Doom One"`), font (`BlexMono Nerd Font`, i.e. IBM Plex Mono, from `nerd-fonts.blex-mono` in `common.nix`), split settings, and macOS icon. On macOS the app comes from Homebrew (`package = null`), so HM only writes `~/.config/ghostty/config`. On the Deck it is nixpkgs' Ghostty, wrapped to use Nix's Mesa because Nix apps can't load SteamOS's drivers. On Omarchy, Omarchy owns `~/.config/ghostty/config` directly so its UI (font, text-size, theme) works without symlink conflicts.

### Kitty (`home-manager/kitty.nix`)

macOS only (imported by `home-mac.nix`). Font family, size, `minimum-contrast` and colours are read from `programs.ghostty.settings`, so kitty follows the Ghostty theme and font automatically — don't set them in `kitty.nix`. Colours are converted at build time from Ghostty's own theme file (the `ghostty-themes` tarball pinned there, matching nixpkgs' ghostty `deps.nix`); kitty-themes' same-named themes have different palettes. The app itself comes from nixpkgs (not Homebrew, unlike Ghostty) and is copied to `~/Applications/Home Manager Apps` by `targets.darwin.copyApps` in `home-mac.nix` (copies, not `linkApps` symlinks, so Spotlight finds it). On Omarchy, Omarchy owns `~/.config/kitty/kitty.conf` directly.

### Fastfetch (`home-manager/fastfetch.nix`, `fastfetch-omarchy.nix`)

`fastfetch.nix` is macOS only (imported by `home-mac.nix`): `ff` in Omarchy's Hardware / Software / Age box layout, plus everything macOS' default fastfetch output shows (battery, power adapter, swap, Wi-Fi, …). The binary comes from Homebrew (`package = null`). Don't add the `bluetooth` module: it hangs. On Omarchy, `ff` runs `fastfetch -c ff`, a preset that `fastfetch-omarchy.nix` builds from `fastfetch-omarchy.json` (a verbatim copy of Omarchy's `/etc/fastfetch/config.jsonc`; the fish greeting warns when it changes) plus extra hardware rows. Never write `~/.config/fastfetch/config.jsonc` there: it disables the About window's sizing and animation and leaks the Wi-Fi name and local IP into `omarchy-upload-log`.

### Rex (`home-manager/rex.nix`, `rex-steamdeck.nix`)

`rex.nix` is the shared keymap for every host. `rex-steamdeck.nix` is Deck only: the Rex server from its official flake and the Rex Rune client, wrapped to use Nix's Mesa like Ghostty. macOS uses the Rex app and Omarchy the pacman packages. Keep the `rex-rune` input on a release tag with its own nixpkgs (no `follows`), or its binary cache misses and it builds from source.

### Doom Emacs (`home-manager/doom.nix`, `doom/`)

GUI Emacs from nixpkgs on every host (`emacs` on macOS, `emacs-pgtk` on Omarchy), and `$EDITOR` through the `e` wrapper, which falls back to a terminal frame over SSH. Launchers go to the client too: plain `emacs.desktop` is hidden on Omarchy, and macOS gets an "Emacs Client" app. `~/.config/doom` is an out-of-store symlink to this repo's `doom/`, so edits apply without a switch, but `init.el`/`packages.el` changes need `doom sync` on each host. Doom itself is a mutable git checkout in `~/.config/emacs` (setup in README); keep it out of HM activation. `evil` is on with Doom's stock bindings (the user wants the `SPC` menus). On Omarchy the theme is `omarchy` (`doom/themes/omarchy-theme.el`), built from the current Omarchy theme's `colors.toml` via the `omarchy theme` command; the `theme-set.d/20-emacs` hook reloads it when the theme changes. Other hosts use Doom One. On Omarchy, Omarchy's own Neovim config is left alone.

### Helper scripts (`bin/`)

- `ai-reset [--execute] [--force]` — cross-platform (macOS + Omarchy) reset script that wipes Claude long-term tokens (including Mantle's `*.token` files only), HM-generated `claude.nix` `.envrc` files, Claude/ChatGPT/Codex/Antigravity/Gemini/Copilot/Grok/Hermes/T3/Herdr/Muse/Ollama state, macOS Keychain AI entries, and installed AI desktop apps. Dry-run by default.
- `brew-sync [--status | --check [--no-update]]` — macOS Homebrew helper: checks missing `macos/Brewfile` entries, outdated formulae/casks, and untracked top-level installs (`brew leaves --installed-on-request` + `brew list --cask`), caching a short greeting summary (with the names of outdated packages) in `~/.cache/hm/brew-status`. With no flags, runs `brew update`, `brew bundle install`, `brew upgrade`, and `uv tool upgrade --all`, then prints any untracked items without uninstalling or editing `macos/Brewfile`.
- `awdl-guard <status|install|uninstall>` — macOS root LaunchDaemon (`local.awdl-guard`) that keeps AWDL off only while Sunshine is streaming (its UDP 47998 is bound), because AWDL stalls the Wi-Fi every 0.5 s and makes Moonlight stutter; AirDrop/AirPlay come back when the stream ends. It also gives the Dell the sRGB profile for the length of the stream and then restores the previous one (Sunshine captures SDR in the display's own colour space but labels it Rec. 709); that goes through `betterdisplaycli`, run as the logged-in user, never as root. `sudo awdl-guard install` copies the script to `/Library/PrivilegedHelperTools`, so re-run it after editing. Keep it out of HM activation.
- `macos-apps` — regenerates the inventory block of `macos/apps.md` from `/Applications` (Homebrew cask / App Store / work MDM / Apple / manual, with matching casks from Homebrew's index). Python, so it runs from fish; only the text between the GENERATED markers is rewritten, and the work-MDM list is read from the `managed:start/end` markers.
- `omarchy-snapshot` / `omarchy-restore [--execute]` — keep Omarchy-owned customisations as **copies** (never symlinks, so Omarchy's settings UI can still rewrite them). `omarchy-snapshot` copies the paths in `omarchy/snapshot.list` from `~/.config` into `omarchy/` (mirroring `~/.config`, e.g. `omarchy/hypr/bindings.lua`) and writes the current theme, font, git-installed themes and git-installed third-party plugins (e.g. OmaProton VPN) to `omarchy/state.txt`; review with `git diff` and commit. `omarchy-restore` (dry-run by default) copies them back after a reinstall, backing up overwritten files to `~/.config/omarchy-restore-backup-<ts>/`, reinstalls the recorded git themes and plugins (`omarchy plugin add`) and re-applies theme/font. To track another file, add it to `snapshot.list` and re-run the snapshot.
- `moonlight-patched <install|uninstall|status>` — Omarchy: builds Moonlight with `omarchy/moonlight/*.patch` (honours the Mac's limited-range video and presents SDR as sRGB; stock 6.2.0 looks washed out on Hyprland) into `~/.local/lib/moonlight-patched` and overrides the app-menu entry. No sudo; the packaged `moonlight-qt` stays as dependency source and fallback. Bump `TAG` with new Moonlight releases, and drop all of this once upstream fixes it. Keep it out of HM activation.
- `omarchy-family-setup` — explicit sudo installer for `omarchy/system/family-switch/`: on-demand authenticated tty3 login for ayaan, the shared switching helper, and both users' bar widgets (installed from `omarchy/omarchy/plugins/mir.switch-user`). Keep it out of HM activation. It does not restart SDDM or log anyone out.

## Foreign-distro hosts (Omarchy, Steam Deck)

Home Manager runs standalone on top of a non-NixOS distro here. Rules that keep them conflict-free:

- **Omarchy is Arch + Hyprland and heavily bash-based.** Its UI and theme/update system own and rewrite its dotfiles: `~/.bashrc`, `~/.config/hypr/`, `~/.config/omarchy/`, `~/.config/ghostty/`, `~/.config/kitty/`, `~/.config/foot/`, `~/.config/alacritty/`, `~/.config/btop/`. Home Manager must **never** manage those files — HM's read-only store symlinks break Omarchy's theme/font/text-size settings. Hence Ghostty, Kitty, and btop are imported only by the hosts that want them, never by `common.nix` or `linux.nix`. `~/.config/starship.toml` is the exception and **is** HM-owned: the shared starship settings in `common.nix` mirror Omarchy's shipped `/usr/share/omarchy/config/starship.toml` and use named ANSI colours, and Omarchy themes only repaint the terminal palette (no theme touches `starship.toml`), so theming keeps working. `home-omarchy.nix`'s fish greeting warns when Omarchy's shipped file changes (sha256 pinned there) so `common.nix` can be re-synced. On a fresh Omarchy install move Omarchy's copy aside (`mv ~/.config/starship.toml ~/.config/starship.toml.omarchy`) before the first switch. Fish is safe to manage (Omarchy doesn't touch `~/.config/fish`); git config is HM-owned (Omarchy's original was moved to `~/.config/git/config.backup` by the first `-b backup` switch).
- **Don't switch Omarchy's login shell to fish** — Omarchy relies on bash. Fish is used as a working shell launched from bash instead.
- **GUI apps come from the distro, not nix.** Nix-built GUI apps on a foreign distro hit OpenGL/driver issues (they'd need nixGL). The Deck uses Flatpak for these. Exceptions, at the user's request: Emacs (`emacs-pgtk`), which draws with Cairo and needs no nixGL, and Ghostty and Rex Rune on the Steam Deck (wrapped in `ghostty.nix` and `rex-steamdeck.nix`).
- **SteamOS updates replace `/usr` and drop any `/etc` file not on a keep list** (`/usr/lib/rauc/atomic-update-keep.conf`, `/etc/atomic-update.conf.d/*.conf`). On the Deck, keep everything in the Nix store or `$HOME`; don't use pacman or `targets.genericLinux.gpu` (it writes `/etc/tmpfiles.d`).
- **Shell bootstrap on Omarchy:** HM reaches bash via exactly one line at the *bottom* of `~/.bashrc`: `. "$HOME/.config/hm/bashrc.sh"`. That HM-generated file (from `aliases.nix`) sources `hm-session-vars.sh` (`NH_FLAKE`, `NIX_HOME`, PATH), then `~/.config/hm/aliases.sh`, then `~/.config/hm/atuin.sh` (written by `common.nix`; atuin's bash hooks — it deliberately does *not* source nixpkgs' bash-preexec 0.6.0, which drops the first command of every session when PROMPT_COMMAND is an array as on Arch; atuin's embedded hooks are used instead). The SSH host marker needs no bash hook: starship's left `format` in `common.nix` leads with `⇄ <hostname>` over SSH in bash and fish alike, coloured per host via `programs.starship.settings.hostname.style` in the host files. It runs after Omarchy's own `default/bash/rc`, so our aliases override Omarchy's on clashes (`c` = clear, not opencode) — intentional. Caveat: the Arch/Omarchy `.bashrc` returns early for non-interactive shells, so `ssh host 'cmd'` won't see these vars or aliases. A login shell (`ssh host 'bash -lc "…"'`) gets `nh` on PATH via `/etc/profile.d/nix.sh` but still no `NH_FLAKE` (`.bash_profile` only sources `.bashrc`, which returns first), so pass the flake explicitly: `nh home switch ~/dev/nix-config`. Interactive sessions have everything.
- **First activation on a fresh foreign-distro machine:** install Nix (Determinate installer; on SteamOS use Lix, see README "Steam Deck setup", because Determinate writes to the read-only `/usr`), clone this repo to `~/dev/nix-config`, then `nix run home-manager/master -- switch -b backup --flake ~/dev/nix-config/.#<user>@<host>`. From then on plain `nh home switch --ask` works.
- All three machines can SSH to each other over Tailscale for remote edits when asked (addresses in the rollout section). The Mac and Omarchy use SSH keys; the Deck uses Tailscale SSH. The tailnet policy allows the Deck only port 22 and game streaming on the other two.
- **Omarchy extras kept in `omarchy/`:** `omarchy/system/family-switch/` (installed via `bin/omarchy-family-setup`), custom bar plugins `omarchy/omarchy/plugins/{mir.switch-user,mir.protonvpn}`, and snapshot copies of the user's `~/.config` overrides listed in `omarchy/snapshot.list` (Hyprland `.lua` files incl. the MX Master thumb-wheel volume binds in `bindings.lua`, `shell.json`, menu extension, hooks, Chrome flags incl. the NVIDIA/Wayland Netflix fix). The live files stay in `~/.config`, owned and edited by Omarchy's UI; the repo copies are only refreshed by `bin/omarchy-snapshot` and put back by `bin/omarchy-restore`. Don't edit the copies expecting them to apply.

## Conventions worth knowing

- Hostnames in `flake.nix` (e.g. `mir-omarchy-pc`) must match the machine's `$USER@$(hostname)` (Home Manager auto-detect) or be passed explicitly to `nh`/`home-manager`. The Mac's entry is named after its hostname `kfin-mbp-mac` (renamed 2026-10 from `K-H-2005735-M`); if the Mac's hostname changes again, rename the flake entry and the CI host lists to match.
- `home.stateVersion` is pinned to `"23.05"` once, in `common.nix` — do not bump it casually; it encodes migration state, not "current version."
- `nixpkgs.config.allowUnfree` is set in `home-manager/common.nix`.
- Platform-specific env in `home-manager/common.nix` (Homebrew vars/paths for macOS) is guarded with `lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin` / `isLinux` — keep new platform-specific vars behind the same guards.
- Commented-out blocks are common throughout (alternative DEs, disabled services, zsh config preserved alongside the active fish config). Treat them as the user's "off switches" — don't delete them when making unrelated edits.
