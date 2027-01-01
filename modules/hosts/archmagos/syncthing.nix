{ ... }: {

  flake.nixosModules.archmagosSyncthing = { config, ... }: let
    user = "sljusard";
    account = config.users.users.${user};
  in {
    services.syncthing = {
      enable = true;
      openDefaultPorts = true; # TCP/22000, UDP/22000, UDP/21027

      inherit user;
      group = account.group;
      dataDir = account.home;

      overrideDevices = false;
      overrideFolders = false;

      settings.folders.passwords = {
        path = "${account.home}/.passwords";
        devices = [];
      };
    };
  };

}
