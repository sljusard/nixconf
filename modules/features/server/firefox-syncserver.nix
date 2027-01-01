{ self, ... }: {

  flake.nixosModules.firefox-syncserver = { config, ... }: let
    cfg = config.services.firefox-syncserver;
    domain = "ffsync.sljusard.org";
  in {
    imports = with self.nixosModules; [ caddy postgres ];

    systemd.services.firefox-syncserver.serviceConfig.IPAccounting = true;

    services.firefox-syncserver = {
      enable = true;
      secrets = "/var/lib/firefox-syncserver/.env";

      database = {
        type = "postgresql";
        createLocally = true;
      };

      singleNode = {
        enable = true;
        hostname = domain;
        url = "https://${domain}";
        enableNginx = false;
        enableTLS = false;
        capacity = 1;
      };

      settings = {
        host = "127.0.0.1";
        port = 3850;
      };
    };

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      reverse_proxy ${cfg.settings.host}:${toString cfg.settings.port}
    '';
  };

}
