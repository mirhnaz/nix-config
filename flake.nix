{
  description = "Naz Mir's Home Manager config (macOS, Omarchy, Steam Deck)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Temporary macOS Atuin pin: 18.24.4 fails its Pi session integration tests.
    # Keep its complete dependency set so the existing 18.23.0 build is reused.
    nixpkgs-atuin.url = "github:nixos/nixpkgs/02c087f3fe673c9e317f206a627cb6b910336dbe";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, home-manager, ... }@inputs:
    let
      mkHome =
        system: module:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs = { inherit inputs; };
          modules = [ module ];
        };
    in
    {
      # `nix fmt` formats the whole tree (nixfmt via treefmt); CI runs
      # `nix fmt -- --ci`, which fails on any drift.
      formatter = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-darwin" ] (
        system: nixpkgs.legacyPackages.${system}.nixfmt-tree
      );

      homeConfigurations = {
        "mir@mir-omarchy-pc" = mkHome "x86_64-linux" ./home-manager/hosts/home-omarchy.nix;
        "deck@steamdeck" = mkHome "x86_64-linux" ./home-manager/hosts/home-steamdeck.nix;
        "nazishhussainmir@kfin-mbp-mac" = mkHome "aarch64-darwin" ./home-manager/hosts/home-mac.nix;
      };
    };
}
