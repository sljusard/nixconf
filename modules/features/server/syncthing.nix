{ config, pkgs, lib, ... }: {

  flake.nixosModules.syncthing = { pkgs, lib, ... }: {

    services.syncthing = {
      enable = true;
      openDefaultPorts = true;
    };

  };

}
