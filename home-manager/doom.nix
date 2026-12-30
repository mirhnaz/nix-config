{
  config,
  lib,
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

  # Launching plain Emacs next to a running daemon gives a second, separate
  # Emacs, so the app launchers should lead to the client instead.

  # Omarchy: nixpkgs already ships "Emacs (Client)"; hide plain "Emacs".
  hidePlainEmacs = lib.hiPrio (
    pkgs.writeTextDir "share/applications/emacs.desktop" ''
      [Desktop Entry]
      Type=Application
      Name=Emacs
      Exec=e %F
      NoDisplay=true
    ''
  );

  # macOS: an "Emacs Client" app for Spotlight. It goes through a login fish
  # because apps don't get the shell's PATH, which the daemon would inherit.
  # Plain Emacs.app stays: the client's windows belong to it.
  clientApp =
    let
      launcher = pkgs.writeScript "emacs-client" ''
        #!/bin/sh
        exec ${lib.getExe config.programs.fish.package} -lc 'exec ${lib.getExe e} -n'
      '';
      plist = pkgs.writeText "Info.plist" (
        lib.generators.toPlist { escape = true; } {
          CFBundleName = "Emacs Client";
          CFBundleIdentifier = "local.emacs-client";
          CFBundleExecutable = "emacs-client";
          CFBundleIconFile = "Emacs";
          CFBundlePackageType = "APPL";
          CFBundleVersion = emacs.version;
          CFBundleShortVersionString = emacs.version;
          LSUIElement = true; # it exits at once; don't flash a Dock icon
        }
      );
    in
    pkgs.runCommand "emacs-client-app" { } ''
      app="$out/Applications/Emacs Client.app/Contents"
      mkdir -p "$app/MacOS" "$app/Resources"
      cp ${launcher} "$app/MacOS/emacs-client"
      cp ${plist} "$app/Info.plist"
      cp ${emacs}/Applications/Emacs.app/Contents/Resources/Emacs.icns "$app/Resources/"
    '';
in
{
  home.packages = [
    emacs
    e
    (if pkgs.stdenv.hostPlatform.isDarwin then clientApp else hidePlainEmacs)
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
