{ self, mkHost, ... }: {

  flake.nixosConfigurations.ecoserver = mkHost [
    self.nixosModules.ecoserverConfiguration
  ];

}
