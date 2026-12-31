{ self, ... }: {

  flake.nixosModules.immich = { config, ... }: let
    cfg = config.services.immich;
    domain = "immich.sljusard.com";
  in {
    imports = with self.nixosModules; [ caddy postgres ];

    services.immich = {
      enable = true;
      host = "0.0.0.0";
      mediaLocation = "/var/lib/immich";
    };

    fileSystems."${cfg.mediaLocation}/library" = {
      device = "/mnt/warehouse/temp/Photography/000-PERSONAL";
      fsType = "none";
      options = [ "bind" "noauto" "_netdev" "x-systemd.requires-mounts-for=/mnt/warehouse" ];
    };

    networking.firewall.extraCommands = ''
      iptables -A nixos-fw -s 192.168.88.0/24 -p tcp --dport 2283 -j nixos-fw-accept
      iptables -A nixos-fw -s 10.77.0.0/24 -p tcp --dport 2283 -j nixos-fw-accept
    '';

    users.groups.nas.gid = 1000;
    systemd.services.immich-server = {
      environment.TZ = "UTC";
      unitConfig.RequiresMountsFor = "${cfg.mediaLocation}/library";
      serviceConfig.SupplementaryGroups = [ "nas" ];
      serviceConfig.ReadOnlyPaths = [ "/mnt/warehouse/temp/Photography" ];
    };

    services.postgresqlBackup.databases = [ cfg.database.name ];

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      @outsidePrivate not remote_ip 192.168.88.0/24 10.77.0.0/24 127.0.0.1/8 ::1
      respond @outsidePrivate 403
      reverse_proxy ${cfg.host}:${toString cfg.port}
    '';
  };

}
