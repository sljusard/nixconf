{ ... }: {

  flake.nixosModules.ecoserverSyncthing = { ... }: {
    systemd.services.syncthing.serviceConfig.IPAccounting = true;

    services.syncthing = {
      enable = true;
      openDefaultPorts = false; # Defaults: TCP/22000, UDP/22000, UDP/21027

      overrideDevices = false;
      overrideFolders = false;
    };

    networking.firewall.interfaces.wg0 = {
      allowedTCPPorts = [ 22000 ];
      allowedUDPPorts = [ 22000 ];
    };
  };

}
