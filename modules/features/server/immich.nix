{ self, ... }: {

  flake.nixosModules.immich = { config, ... }: let
    cfg = config.services.immich;
    domain = "immich.sljusard.com";
  in {
    imports = with self.nixosModules; [ caddy postgres ];

    services.immich = {
      enable = true;
      host = "127.0.0.1";
      mediaLocation = "/mnt/warehouse/immich";
    };

    users.groups.nas.gid = 1000;
    systemd.services.immich-server = {
      environment.TZ = "UTC";
      unitConfig.RequiresMountsFor = cfg.mediaLocation;
      serviceConfig.SupplementaryGroups = [ "nas" ];
      serviceConfig.ReadOnlyPaths = [ "/mnt/warehouse/temp/Photography" ];
    };

    services.postgresqlBackup.databases = [ cfg.database.name ];

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      # @outsideLan not remote_ip 192.168.88.0/24 127.0.0.1/8 ::1
      # respond @outsideLan 403
      reverse_proxy ${cfg.host}:${toString cfg.port}
    '';
  };

}
