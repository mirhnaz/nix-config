{
  config,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    ../common.nix
    ../ghostty.nix # macOS: Homebrew app, HM-managed config
    ../kitty.nix # macOS: font + colours mirrored from ghostty.nix
    ../fastfetch.nix # macOS: Homebrew binary, Omarchy-style boxes for `ff`
  ];

  home.username = "nazishhussainmir";
  home.homeDirectory = "/Users/nazishhussainmir";

  # Remove this pin once the newer Atuin passes its macOS integration tests.
  programs.atuin.package =
    inputs.nixpkgs-atuin.legacyPackages.${pkgs.stdenv.hostPlatform.system}.atuin;

  # Mac only: on Omarchy, Omarchy's theme system owns ~/.config/btop.
  programs.btop = {
    enable = true;
    settings = {
      shown_boxes = "cpu gpu0 proc";
    };
  };

  # Daily background Homebrew check: runs `brew-sync --check` (brew update +
  # missing Brewfile items + outdated packages + untracked top-level installs)
  # and caches a one-line summary in ~/.cache/hm/brew-status so fish_greeting
  # stays instant and never stalls shell startup on the network.
  launchd.agents.brew-check = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/python3"
        "${config.home.homeDirectory}/dev/nix-config/bin/brew-sync"
        "--check"
      ];
      EnvironmentVariables = {
        HOME = config.home.homeDirectory;
        PATH = "/opt/homebrew/bin:/opt/homebrew/sbin:${config.home.homeDirectory}/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
      };
      StartInterval = 86400;
      RunAtLoad = true;
      StandardErrorPath = "${config.home.homeDirectory}/.cache/hm/brew-check.err.log";
    };
  };

  # Show cached Homebrew status at shell start (missing Brewfile items,
  # outdated packages, or untracked top-level installs). Re-checks locally
  # (offline) when Brewfile, Cellar, or Caskroom changed since the last check;
  # daily network updates happen in the background via launchd.agents.brew-check.
  programs.fish.functions.fish_greeting = ''
    command -q brew; and command -q brew-sync; or return
    set -l brewfile $NIX_HOME/macos/Brewfile
    set -l status_file $HOME/.cache/hm/brew-status
    if not test -f $status_file; or test $brewfile -nt $status_file; or test /opt/homebrew/Cellar -nt $status_file; or test /opt/homebrew/Caskroom -nt $status_file
      brew-sync --check --no-update >/dev/null 2>&1
    end
    if test -s $status_file
      set_color yellow
      cat $status_file
      set_color normal
    end
  '';

  # GUI apps from home.packages (kitty, see ../kitty.nix) are *copied* to
  # ~/Applications/Home Manager Apps rather than symlinked (the pre-25.11
  # default): Spotlight and Launchpad don't index symlinked apps.
  targets.darwin.linkApps.enable = false;
  targets.darwin.copyApps.enable = true;
}
