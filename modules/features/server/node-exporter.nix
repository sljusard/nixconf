{ self, ... }: {

  flake.nixosModules.node-exporter = { lib, ... }: {
    imports = [ self.nixosModules.network-accounting ];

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

      # Keep container and loopback traffic out of the host bandwidth graph
      extraFlags = [
        "--collector.netdev.device-exclude=^(veth.*|br-.*|docker.*|podman.*|lo)$"
      ];
    };
  };

}
