{ self, ... }: {

  # Admin UI: https://ftp.sljusard.com/web/admin (LAN only)
  flake.nixosModules.sftpgo = { lib, ... }: let
    domain   = "ftp.sljusard.com";
    httpPort = 8094;
    sftpPort = 2022;
    nasMount = "/mnt/warehouse";
  in {
    imports = [ self.nixosModules.caddy ];

    users.groups.nas.gid = 1000;

    services.sftpgo = {
      enable = true;
      group = "nas";
      extraReadWriteDirs = [ nasMount ];
      settings = {
        httpd.bindings = [{
          address = "127.0.0.1";
          port = httpPort;
          enable_web_admin = true;
          enable_web_client = true;
          proxy_allowed = [ "127.0.0.1" ];
          client_ip_proxy_header = "X-Forwarded-For";
        }];
        sftpd.bindings = [{
          address = "";
          port = sftpPort;
        }];
      };
    };

    systemd.services.sftpgo = {
      # Soft dependency: a NAS unmount/outage must not stop SFTPGo (Requires= would)
      wants = [ "mnt-warehouse.mount" ];
      after = [ "mnt-warehouse.mount" ];
      serviceConfig.UMask = lib.mkForce "0002";
    };

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      @adminOutsideLan {
        path /web/admin* /api/*
        not remote_ip 192.168.88.0/24 127.0.0.1/8
      }
      respond @adminOutsideLan 403
      reverse_proxy 127.0.0.1:${toString httpPort}
    '';

    networking.hosts."192.168.88.63" = [ domain ];

    networking.firewall.allowedTCPPorts = [ sftpPort ];
  };

}
