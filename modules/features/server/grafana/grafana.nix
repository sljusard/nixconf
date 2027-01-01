{ self, ... }: {

  flake.nixosModules.grafana = { config, lib, pkgs, ... }: let
    cfg = config.services.grafana;
    prometheus = config.services.prometheus;
    secretKey = "${cfg.dataDir}/secret_key";
  in {
    imports = [ self.nixosModules.prometheus ];

    services.grafana = {
      enable = true;

      settings = {
        server = {
          http_addr = "127.0.0.1";
          http_port = 9030;
          enable_gzip = true;
        };

        security.secret_key = "$__file{${secretKey}}";
        users.allow_sign_up = false;
        "auth.anonymous".enabled = false;

        analytics = {
          reporting_enabled = false;
          check_for_updates = false;
          check_for_plugin_updates = false;
        };
      };

      provision = {
        enable = true;

        # Node Exporter Full: https://grafana.com/api/dashboards/1860/revisions/46/download
        dashboards.settings.providers = [{
          name = "NixOS";
          type = "file";
          options.path = "${./dashboards}";
        }];

        datasources.settings.datasources = [{
          name = "Prometheus";
          uid = "prometheus";
          type = "prometheus";
          access = "proxy";
          url = "http://${prometheus.listenAddress}:${toString prometheus.port}";
          isDefault = true;
          editable = false;

          # Match the scrape interval for accurate rate calculations
          jsonData.timeInterval = prometheus.globalConfig.scrape_interval;
        }];
      };
    };

    systemd.services.grafana.serviceConfig.IPAccounting = true;
    systemd.services.grafana.preStart = lib.mkAfter ''
      key=${lib.escapeShellArg secretKey}
      if [ ! -e "$key" ]; then
        umask 077
        ${pkgs.openssl}/bin/openssl rand -hex 32 > "$key.tmp"
        mv "$key.tmp" "$key"
      fi
    '';
  };

}
