{ self, mkHost, ... }: {

  flake.nixosConfigurations.lexmechanic = mkHost [
    self.nixosModules.lexmechanicConfiguration
  ];

}
