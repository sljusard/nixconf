{ self, mkHost, ... }: {

  flake.nixosConfigurations.praha-dev = mkHost [
    self.nixosModules.prahadevConfiguration
  ];

}
