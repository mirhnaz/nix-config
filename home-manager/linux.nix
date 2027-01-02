{ lib, pkgs, ... }:

# Shared by the Linux hosts (Omarchy, Steam Deck), where Home Manager runs
# standalone on top of an Arch-based distro. Things every host wants, macOS
# included, belong in common.nix.
{
  imports = [ ./common.nix ];

  # Keep Home Manager out of the distro's systemd --user manager (which owns the
  # desktop session: UWSM/Hyprland on Omarchy, Plasma and Gaming Mode on the
  # Deck): otherwise every `nh home switch` runs Nixpkgs' sd-switch / systemctl
  # --user daemon-reload against the host's systemd. Run
  # `nh clean user --keep 5 --keep-since 14d` manually on these hosts instead.
  # The Deck turns it back on for the Rex server.
  systemd.user.enable = lib.mkDefault false;

  # git over https to GitHub uses gh's existing login. The cos repos on Omarchy
  # are https clones of private repos, so plain `git fetch` needs it.
  # `gh auth setup-git` can't do this: ~/.config/git/config is an HM store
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
