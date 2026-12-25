{ self, inputs, config, ... }: {
  
  flake.nixosConfigurations.praha-dev = inputs.nixpkgs.lib.nixosSystem {
    modules = [ 
      self.nixosModules.prahadevConfiguration
    ];
  };

}
