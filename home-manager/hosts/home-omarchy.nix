{
  pkgs,
  ...
}:

{
  # Omarchy (Arch) host — Home Manager runs standalone here. GUI apps come
  # from pacman: nix-built GUI apps on a non-NixOS distro have OpenGL/driver
  # issues (would need nixGL).
  imports = [
    ../common.nix
  ];

  home.username = "mir";
  home.homeDirectory = "/home/mir";

  # Keep Home Manager out of Arch/Omarchy's systemd --user manager (which owns
  # the UWSM/Hyprland session): otherwise every `nh home switch` runs Nixpkgs'
  # sd-switch / systemctl --user daemon-reload against the host's systemd. Run
  # `nh clean user --keep 5 --keep-since 14d` manually on Omarchy instead.
  systemd.user.enable = false;

  # btop is deliberately not configured here (it's in home-mac.nix only):
  # Omarchy's theme system owns ~/.config/btop, and an HM store symlink would
  # break its theme switching.

  # starship.toml IS Home-Manager-owned here, unlike btop: common.nix mirrors
  # Omarchy's shipped starship.toml and uses named colours, so Omarchy themes
  # (which repaint the terminal palette and never edit starship.toml) still
  # apply. First switch on a machine that has Omarchy's copy in place:
  #   mv ~/.config/starship.toml ~/.config/starship.toml.omarchy
  # Note `omarchy-refresh-config starship.toml` would overwrite the HM symlink
  # with a plain file; the next `nh home switch` then needs `-b backup`.
  #
  # Keep common.nix in step with upstream: the fish greeting flags when the
  # shipped file changes from the version common.nix was copied from.
  #
  # It also flags when the live Omarchy config (~/.config/hypr, ~/.config/omarchy)
  # has drifted from the copies tracked in $NIX_HOME/omarchy — see
  # bin/omarchy-sync (on PATH via home.sessionPath in common.nix). Those files
  # are plain copies, never HM-managed: Omarchy rewrites them in place.
  programs.fish.functions.fish_greeting = ''
    set -l shipped /usr/share/omarchy/config/starship.toml
    if test -r $shipped
      and test (sha256sum $shipped | string split ' ')[1] != b17c9b5f096fc125e97050e359171c6011d6b3c7d7e9ac28f630e75b4d4bb9db
      set_color yellow
      echo "Omarchy updated $shipped — re-sync programs.starship.settings in common.nix (then bump the hash in home-omarchy.nix)"
      set_color normal
    end
    if type -q omarchy-sync; and not omarchy-sync status
      set_color yellow
      echo "Omarchy config differs from $NIX_HOME/omarchy — run `omarchy-sync diff`, then `omarchy-sync pull` and commit (or `omarchy-sync push` to apply the repo's copy)"
      set_color normal
    end
  '';

  # Hostname colour in the SSH prompt marker (see common.nix).
  programs.starship.settings.hostname.style = "purple bold";

  # Ghostty config comes from ../ghostty.nix (`package = null` there; install
  # the app with `sudo pacman -S ghostty`).
  # Two points below Ghostty's Linux default (12), for this machine's
  # 32" 4K monitor.
  # Don't use Omarchy's text-size slider: it `sed -i`s this file (as
  # px * 9/12 pt), replacing the HM symlink so the next switch fails.
  programs.ghostty.settings.font-size = 10;
  # Follow Omarchy's theme (as its shipped ghostty config does) instead of
  # ghostty.nix's default theme: Omarchy's theme switcher rewrites this file
  # and reloads Ghostty. An empty `theme =` resets it to Ghostty's default, so
  # no default theme colours leak through (null would print `theme = null`).
  programs.ghostty.settings.theme = "";
  programs.ghostty.settings.config-file = ''?"~/.local/state/omarchy/current/theme/ghostty.conf"'';

  # git over https to GitHub uses gh's existing login (gh is from pacman). The
  # cos repos here are https clones of private repos, so plain `git fetch` needs
  # it. `gh auth setup-git` can't do this: ~/.config/git/config is an HM store
  # symlink. Not on the Mac, whose remotes are ssh.
  programs.git.settings.credential."https://github.com".helper = "!gh auth git-credential";

  home.packages = with pkgs; [
    # CLI-only tools are safe on a foreign distro
    nvd
    killall
    ethtool
    android-tools # adb and fastboot

    # lang utils
    nixd
    nil
  ];
}
