{ lib, pkgs, ... }:

# Ghostty on macOS and the Steam Deck. On macOS the app comes from Homebrew (the
# nixpkgs ghostty package is Linux-only), so `package = null` and HM only writes
# ~/.config/ghostty/config. On the Deck it comes from nixpkgs. Not for Omarchy:
# the app comes from pacman there and Omarchy owns its config, so its
# font/text-size/theme UI works without symlink conflicts.

let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  # Nix's Ghostty can't use SteamOS's graphics drivers, so point it at Nix's Mesa.
  # Home Manager's own way (targets.genericLinux.gpu) needs root and a file in
  # /etc/tmpfiles.d, which SteamOS updates wipe; this lives in the store only.
  # Host apps started from Ghostty must not inherit the variable: `env` below
  # resets it for shells, the xdg-open shim for links.
  eglVendor = "__EGL_VENDOR_LIBRARY_FILENAMES";
  xdgOpen = pkgs.writeShellScriptBin "xdg-open" ''
    unset ${eglVendor}
    exec /usr/bin/xdg-open "$@"
  '';
  ghosttyMesa = pkgs.symlinkJoin {
    name = "ghostty-mesa-${pkgs.ghostty.version}";
    paths = [ pkgs.ghostty ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    # The launcher gets absolute paths, and runs the command itself because the
    # systemd/D-Bus service is off.
    postBuild = ''
      wrapProgram $out/bin/ghostty \
        --set ${eglVendor} ${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json \
        --set-default LOCALE_ARCHIVE_2_27 ${pkgs.glibcLocales}/lib/locale/locale-archive \
        --prefix PATH : ${xdgOpen}/bin
      desktop=share/applications/com.mitchellh.ghostty.desktop
      rm $out/$desktop
      sed -e '/^DBusActivatable=/d' -e "s|^\(Try\)\?Exec=ghostty|\1Exec=$out/bin/ghostty|" \
        ${pkgs.ghostty}/$desktop > $out/$desktop
    '';
    meta.mainProgram = "ghostty";
  };
in
{
  programs.ghostty = {
    enable = true;
    package = if isDarwin then null else ghosttyMesa;
    # linux.nix keeps HM out of the distro's systemd --user manager.
    systemd.enable = false;

    settings = {
      # Font files come from nerd-fonts.blex-mono in common.nix.
      font-family = "BlexMono Nerd Font";
      font-size = 13;
      minimum-contrast = 3;
      background-opacity = 1;

      # Theme — run `ghostty +list-themes` to browse built-ins.
      theme = "Doom One";

      unfocused-split-opacity = 0.6;
      split-divider-color = "#216276";
      # Focus the split under the mouse pointer instead of needing
      # cmd+alt+arrow to move between splits.
      focus-follows-mouse = true;

      macos-icon = "chalkboard";
    }
    // lib.optionalAttrs (!isDarwin) {
      env = "${eglVendor}=/usr/share/glvnd/egl_vendor.d/50_mesa.json";
    };
  };
}
