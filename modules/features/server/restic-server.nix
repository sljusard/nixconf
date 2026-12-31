{ self, ... }: {
  flake.nixosModules.restic-server = { pkgs, ... }: let
    port = 3040;
  in {
    imports = [ self.nixosModules.wireguard ];

    services.restic.server = {
      enable = true;
      listenAddress = "10.77.0.1:${toString port}";
      appendOnly = true;
      privateRepos = false;
      htpasswd-file = "/var/lib/rest-server/htpasswd";
      dataDir = "/mnt/warehouse/backups/restic";
    };

    networking.firewall.interfaces.wg0.allowedTCPPorts = [ port ];
    environment.systemPackages = [ pkgs.apacheHttpd ];
    systemd.tmpfiles.rules = [ "d /var/lib/rest-server 0750 root restic -" ];
  };
}
