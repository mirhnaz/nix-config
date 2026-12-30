{
  config,
  pkgs,
  ...
}:

# Doom Emacs (GUI, with a terminal fallback over SSH), shared by every host
# (imported from common.nix).
#
# Nix owns the Emacs binary and the link to this repo's doom/ directory. Doom
# itself is a git checkout in ~/.config/emacs that has to stay writable
# (`doom sync`, `doom upgrade`), so it is cloned once per machine:
#   git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs
#   ~/.config/emacs/bin/doom install
let
  # The pure-GTK build on Omarchy is a deliberate exception to "GUI apps come
  # from the distro": it draws with Cairo, so it doesn't need nixGL, and both
  # hosts get the same Emacs version from flake.lock.
  emacs = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.emacs else pkgs.emacs-pgtk;

  # `e` opens a window, or a terminal frame when there is no local display (SSH,
  # Linux console). The empty alternate editor starts the daemon when none is
  # running. A command rather than EDITOR="emacsclient -c -a ''": callers that
  # expand $EDITOR unquoted (Omarchy's shell functions) would pass the quotes on.
  #
  # Terminal frames: Nix's Emacs has no terminfo for Ghostty or kitty and refuses
  # to open there, so it is told xterm-256color. COLORTERM is always set because
  # the daemon reads it from its own environment, i.e. from whichever terminal
  # started it, and SSH doesn't forward it.
  e = pkgs.writeShellScriptBin "e" ''
    frame=-c
    if [ -n "''${SSH_CONNECTION:-}" ]; then
      frame=-nw
    elif [ "$(uname)" != Darwin ] && [ -z "''${WAYLAND_DISPLAY:-}" ]; then
      frame=-nw
    fi
    if [ "$frame" = -nw ]; then
      case "$TERM" in
        xterm-ghostty | xterm-kitty) export TERM=xterm-256color ;;
      esac
    fi
    export COLORTERM=truecolor
    exec ${emacs}/bin/emacsclient "$frame" --alternate-editor= "$@"
  '';
in
{
  home.packages = [
    emacs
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
