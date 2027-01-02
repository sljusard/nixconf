{ self, mkHost, ... }: {

  flake.nixosConfigurations.archmagos = mkHost [
    self.nixosModules.archmagosConfiguration
  ];

}
