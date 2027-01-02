{ self, inputs, ... }:

let
  nixpkgsConfig = {
    allowUnfree = true;
  };
in {
  imports = [
    inputs.flake-parts.flakeModules.modules
  ];

  config = {
    systems = [
      "x86_64-linux"
      "x86_64-darwin"
      "aarch64-linux"
      "aarch64-darwin"
    ];

    _module.args.mkHost = modules: inputs.nixpkgs.lib.nixosSystem {
      modules = [
        { nixpkgs.config = nixpkgsConfig; }
        self.nixosModules.defaults
      ] ++ modules;
    };

    perSystem = { system, ... }: {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config = nixpkgsConfig;
      };
    };
  };
}
