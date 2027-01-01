{ ... }: {

  flake.nixosModules.node-exporter = { lib, ... }: {
    services.prometheus.exporters.node = {
      enable = true;
      listenAddress = lib.mkDefault "127.0.0.1";
      port = 9090;

      enabledCollectors = [
        "ethtool"
        "softirqs"
        "systemd"
        "tcpstat"
        "wifi"
      ];
    };
  };

}
