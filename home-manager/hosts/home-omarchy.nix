{ ... }:

{
  # Omarchy (Arch) host — Home Manager runs standalone here. GUI apps come
  # from pacman: nix-built GUI apps on a non-NixOS distro have OpenGL/driver
  # issues (would need nixGL). Emacs is the exception, see ../doom.nix.
  imports = [
    ../linux.nix # shared with the Steam Deck; imports common.nix
    ../fastfetch-omarchy.nix # `ff`: Omarchy's layout plus extra rows
  ];

  home.username = "mir";
  home.homeDirectory = "/home/mir";

  # Desktop/terminal app configs (hypr, omarchy shell, ghostty, kitty, foot,
  # alacritty, btop) are deliberately not managed here so Omarchy's UI
  # (theme/font/text-size/monitor settings) edits plain files with no HM
  # symlink conflicts.

  # starship.toml IS Home-Manager-owned here: common.nix mirrors Omarchy's
  # shipped starship.toml and uses named colours, so Omarchy themes (which
  # repaint the terminal palette and never edit starship.toml) still apply.
  # First switch on a machine that has Omarchy's copy in place:
  #   mv ~/.config/starship.toml ~/.config/starship.toml.omarchy
  # Note `omarchy-refresh-config starship.toml` would overwrite the HM symlink
  # with a plain file; the next `nh home switch` then needs `-b backup`.
  #
  # Keep common.nix in step with upstream: the fish greeting flags when the
  # shipped file changes from the version common.nix was copied from.
  programs.fish.functions.fish_greeting = ''
    set -l shipped /usr/share/omarchy/config/starship.toml
    if test -r $shipped
      and test (sha256sum $shipped | string split ' ')[1] != b17c9b5f096fc125e97050e359171c6011d6b3c7d7e9ac28f630e75b4d4bb9db
      set_color yellow
      echo "Omarchy updated $shipped — re-sync programs.starship.settings in common.nix (then bump the hash in home-omarchy.nix)"
      set_color normal
    end
    set shipped /etc/fastfetch/config.jsonc
    if test -r $shipped
      and test (sha256sum $shipped | string split ' ')[1] != ${builtins.hashFile "sha256" ../fastfetch-omarchy.json}
      set_color yellow
      echo "Omarchy updated $shipped — copy it to $NIX_HOME/home-manager/fastfetch-omarchy.json and switch"
      set_color normal
    end
  '';

  # Hostname colour in the SSH prompt marker (see common.nix).
  programs.starship.settings.hostname.style = "purple bold";
}
