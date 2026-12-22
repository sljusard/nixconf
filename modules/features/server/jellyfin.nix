{ config, pkgs, lib, ... }: {

  flake.nixosModules.jellyfin = { pkgs, lib, ... }: {

    users.groups.media = {};

    services.jellyfin = {
      enable = true;
      group = "media";
    };

  };

}
