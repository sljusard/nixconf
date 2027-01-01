{ ... }: {

  flake.nixosModules.grafana = { config, ... }: let
    cfg = config.services.grafana;
    prometheus = config.services.prometheus;
  in {
    services.grafana = {
      enable = true;

      settings = {
        server = {
          http_addr = "127.0.0.1";
          http_port = 9030;
          enable_gzip = true;
        };

        security.secret_key = "$__file{${cfg.dataDir}/secret_key}";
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
  };

}
