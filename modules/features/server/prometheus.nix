{ ... }: {

  flake.nixosModules.prometheus = { config, lib, ... }: let
    cfg = config.services.prometheus;
    node = cfg.exporters.node;
  in {
    services.prometheus = {
      enable = true;
      listenAddress = "127.0.0.1";
      port = 9060;
      retentionTime = "30d";

      globalConfig = {
        scrape_interval = "15s";
        evaluation_interval = "15s";
      };

      scrapeConfigs = [
        # Prometheus self-monitoring (storage, queries, scrape performance)
        {
          job_name = "prometheus";
          static_configs = [{
            targets = [ "${cfg.listenAddress}:${toString cfg.port}" ];
          }];
        }
      ] ++ lib.optional node.enable {
        # Collect local host metrics only when Node Exporter is enabled
        job_name = "node";
        static_configs = [{
          targets = [ "${node.listenAddress}:${toString node.port}" ];
          # Use hostname instead of address:port in Grafana dashboards
          labels.instance = config.networking.hostName;
        }];
      };
    };
  };

}
