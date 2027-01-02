{ ... }: {

  flake.nixosModules.defaults = { lib, ... }: {
    nix.settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = lib.mkDefault true;
    };

    nix.gc = {
      automatic = lib.mkDefault true;
      dates = lib.mkDefault "daily";
      options = lib.mkDefault "--delete-older-than 7d";
    };

    system.autoUpgrade = {
      enable = lib.mkDefault false;
      dates = lib.mkDefault "weekly";
    };
  };

}
