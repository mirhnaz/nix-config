{
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    ../common.nix
    ../ghostty.nix # macOS: Homebrew app, HM-managed config
    ../kitty.nix # macOS: font + colours mirrored from ghostty.nix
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

  # Warn at shell start when the Mac has drifted from macos/Brewfile (a missing
  # brew formula silently breaks things like the `ff` abbr, since fastfetch
  # comes from Homebrew here). `brew bundle check` costs ~0.3s, so it runs at
  # most once a day — or every shell while drift is known, so the notice keeps
  # showing until it is fixed.
  programs.fish.functions.fish_greeting = ''
    command -q brew; or return
    set -l brewfile $NIX_HOME/macos/Brewfile
    set -l stamp $HOME/.cache/hm/brewfile-check
    if not test -f $stamp; or test "$(cat $stamp)" = drift; or test -z "$(find $stamp -mmin -1440)"
      mkdir -p (dirname $stamp)
      if HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 brew bundle check --file=$brewfile >/dev/null 2>&1
        echo ok > $stamp
      else
        echo drift > $stamp
      end
    end
    if test "$(cat $stamp)" = drift
      set_color yellow
      echo "Homebrew drift — run: brew bundle install --file=$brewfile"
      set_color normal
    end
  '';

  # GUI apps from home.packages (kitty, see ../kitty.nix) are *copied* to
  # ~/Applications/Home Manager Apps rather than symlinked (the pre-25.11
  # default): Spotlight and Launchpad don't index symlinked apps.
  targets.darwin.linkApps.enable = false;
  targets.darwin.copyApps.enable = true;
}
