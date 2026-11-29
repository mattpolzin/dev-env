{
  description = "Nixos/Darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixpkgs-edge.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin.url = "github:LnL7/nix-darwin"; # /nix-darwin-26.11";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager"; # /release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    agenix.url = "github:ryantm/agenix";
    agenix.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-database.url = "github:Mic92/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    # don't follow anything for idris2-packages so we can take
    # advantage of the Cachix cache.
    idris2-packageset.url = "github:mattpolzin/nix-idris2-packages";

    harmony.url = "github:mattpolzin/harmony";
    harmony.inputs.nixpkgs.follows = "nixpkgs";
    harmony.inputs.packageset.follows = "idris2-packageset";

    neorg-overlay.url = "github:nvim-neorg/nixpkgs-neorg-overlay";
    neorg-overlay.inputs.nixpkgs.follows = "nixpkgs-edge";
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      home-manager,
      agenix,
      nix-index-database,
      nixpkgs,
      nixpkgs-edge,
      neorg-overlay,
      ...
    }:
    let
      lib = nixpkgs.lib;
      extraModuleInputs = [
        home-manager
        agenix
        nix-index-database
      ];
      defaultOrHead =
        dig: modules: modules.${dig}.default or (builtins.head (lib.attrValues modules.${dig}));
      commonConfiguration = {
        darwin = import ./nix/modules/shared/darwin-system.nix;
        linux = import ./nix/modules/shared/linux-system.nix;
      };
      opalConfiguration = {
        darwin = import ./nix/modules/opal/darwin-system.nix;
        linux = throw "no linux work machines to configure";
      };
      ziConfiguration = {
        darwin = import ./nix/modules/zi/darwin-system.nix;
        linux = throw "no linux work machines to configure";
      };
      personalConfiguration = {
        darwin = import ./nix/modules/home/darwin-system.nix;
        linux = import ./nix/modules/home/linux-system.nix;
      };
      buildConfig =
        hostName: system: configs:
        let
          overlays = [ neorg-overlay.overlays.default ];
          pkgs-edge = import ./nix/modules/shared/nixpkgs-edge.nix { inherit system nixpkgs-edge; inherit overlays; };
        in
        {
          modules = configs ++ [ pkgs-edge {nixpkgs.overlays = overlays;} ];
          specialArgs = {
            inherit hostName system inputs;
          };
        };
      darwinConfig =
        hostName: system: config: extraModules:
        nix-darwin.lib.darwinSystem (
          buildConfig hostName system (
            (map (c: c.darwin) [
              commonConfiguration
              config
            ])
            ++ (map (defaultOrHead "darwinModules") extraModuleInputs)
            ++ [ extraModules ]
          )
        );
      nixosConfig =
        hostName: system: config: extraModules:
        nixpkgs.lib.nixosSystem (
          buildConfig hostName system (
            (map (c: c.linux) [
              commonConfiguration
              config
            ])
            ++ (map (defaultOrHead "nixosModules") extraModuleInputs)
            ++ [ extraModules ]
          )
        );

      eachSystem = lib.genAttrs lib.systems.flakeExposed;
    in
    {
      darwinConfigurations = {
        "MattPolzin-Home" =
          darwinConfig "MattPolzin-Home" "x86_64-darwin" personalConfiguration
            { };

        "MattPolzin-Work-Laptop-Old" =
          darwinConfig "MattPolzin-Work-Laptop-Old" "x86_64-darwin" opalConfiguration
            { };
        "MattPolzin-Work-Laptop" =
          darwinConfig "MattPolzin-Work-Laptop" "aarch64-darwin" opalConfiguration
            { };
        "MattPolzin-ZI" =
          darwinConfig "MattPolzin-ZI" "aarch64-darwin" ziConfiguration
            { };
        "FYCNWXWJ31" =
          darwinConfig "FYCNWXWJ31" "aarch64-darwin" ziConfiguration
            { };
        # ^ MattPolzin-ZI really wants to rename itself FYCNWXWJ31 :shrug:.
      };

      nixosConfigurations."MattPolzin-Scrappy" =
        nixosConfig "MattPolzin-Scrappy" "x86_64-linux" personalConfiguration
          {
            customize = {
              avahi.enable = false; # printer discovery
              googleChrome.enable = false;
              kubernetes.enable = false;
              spotify.gui.enable = false;
              ifuse.enable = true; # iOS device browsing
            };
          };

      # Expose the package set, including overlays, for convenience.
      darwinOpalPackages = self.darwinConfigurations."MattPolzin-Work-Laptop".pkgs;
      darwinZIPackages = self.darwinConfigurations."MattPolzin-ZI".pkgs;
      darwinHomePackages = self.darwinConfigurations."MattPolzin-Home-Laptop".pkgs;
      nixosHomePackages = self.nixosConfigurations."MattPolzin-Scrappy".pkgs;

      # Expose neovim
      packages = lib.genAttrs lib.platforms.darwin (system: 
        { neovim = (import ./nix/apps/neovim.nix { pkgs = nixpkgs-edge.legacyPackages.${system}; }).neovim; }
      );

      formatter = eachSystem (system: nixpkgs.legacyPackages.${system}.nixfmt-rfc-style);
    };
}
