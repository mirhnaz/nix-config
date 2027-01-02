{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

# Rex server and the Rex Rune client on the Steam Deck. macOS gets Rex from its
# own app and Omarchy gets both from pacman. The keymap is shared: see rex.nix.
let
  system = pkgs.stdenv.hostPlatform.system;
  rexRune = inputs.rex-rune.packages.${system}.default;

  # As in ghostty.nix: Nix apps can't load SteamOS's graphics drivers, so use
  # Nix's Mesa. It comes from Rex Rune's own nixpkgs so both use the same glibc.
  # Apps opened from links must not inherit the variables.
  inherit (inputs.rex-rune.inputs.nixpkgs.legacyPackages.${system}) mesa;
  xdgOpen = pkgs.writeShellScriptBin "xdg-open" ''
    unset VK_DRIVER_FILES __EGL_VENDOR_LIBRARY_FILENAMES
    exec /usr/bin/xdg-open "$@"
  '';
  rexRuneMesa = pkgs.symlinkJoin {
    name = "rex-rune-mesa-${rexRune.version}";
    paths = [ rexRune ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/rex-rune \
        --set VK_DRIVER_FILES ${mesa}/share/vulkan/icd.d/radeon_icd.x86_64.json \
        --set __EGL_VENDOR_LIBRARY_FILENAMES ${mesa}/share/glvnd/egl_vendor.d/50_mesa.json \
        --prefix PATH : ${xdgOpen}/bin
      desktop=share/applications/dev.shuv.rex-rune.desktop
      rm $out/$desktop
      substitute ${rexRune}/$desktop $out/$desktop \
        --replace-fail ${rexRune}/bin/rex-rune $out/bin/rex-rune
    '';
    meta.mainProgram = "rex-rune";
  };
in
{
  imports = [ inputs.rex.homeManagerModules.default ];

  # Personal server, as a systemd user service. It listens only on its Unix
  # socket; other machines connect over SSH (ssh://deck@steamdeck).
  services.rex.enable = true;

  programs.rex = {
    # Needs programs.ssh, which would make ~/.ssh/config read-only. Without the
    # terminfo entry Rex uses xterm-256color, so ssh needs no guard.
    sshGuard = false;
    terminfo = false;
  };

  # Rex looks here when a client connects over SSH, where the Nix profile isn't
  # on PATH.
  home.file.".local/bin/rex".source = lib.getExe' config.programs.rex.package "rex";

  home.packages = [ rexRuneMesa ];
}
