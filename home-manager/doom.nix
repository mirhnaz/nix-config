{
  config,
  pkgs,
  ...
}:

# Doom Emacs, terminal only, shared by every host (imported from common.nix).
#
# Nix owns the Emacs binary and the link to this repo's doom/ directory. Doom
# itself is a git checkout in ~/.config/emacs that has to stay writable
# (`doom sync`, `doom upgrade`), so it is cloned once per machine:
#   git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs
#   ~/.config/emacs/bin/doom install
#
# emacs-nox has no GUI, so it is safe on Omarchy (no OpenGL/driver issues).
let
  # A command rather than EDITOR="emacsclient -nw -a ''": callers that expand
  # $EDITOR unquoted (Omarchy's shell functions) would pass the quotes along.
  # The empty alternate editor starts the daemon when none is running.
  #
  # Nix's Emacs has no terminfo for Ghostty or kitty and refuses to open a frame
  # there, so it is told xterm-256color. COLORTERM is always set because the
  # daemon reads it from its own environment, i.e. from whichever terminal
  # started it, and SSH doesn't forward it.
  e = pkgs.writeShellScriptBin "e" ''
    case "$TERM" in
      xterm-ghostty | xterm-kitty) export TERM=xterm-256color ;;
    esac
    export COLORTERM=truecolor
    exec ${pkgs.emacs-nox}/bin/emacsclient -nw --alternate-editor= "$@"
  '';
in
{
  home.packages = [
    pkgs.emacs-nox
    e
  ];

  # Links to the checkout, not the store: edits apply without a switch.
  xdg.configFile."doom".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dev/nix-config/doom";

  home.sessionPath = [ "$HOME/.config/emacs/bin" ];

  home.sessionVariables = {
    EDITOR = "e";
    VISUAL = "e";
  };
}
