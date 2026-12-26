{ self, ... }: {
  flake.nixosModules.headscale = { config, pkgs, ... }: let
    cfg = config.services.headscale;
    ui = config.services.headplane.settings.server;
    domain = "headscale.sljusard.com";
    stunPort = 4140;
  in {
    imports = [ self.nixosModules.caddy ];

    services.headscale = {
      enable = true;
      address = "127.0.0.1";
      port = 4000;
      settings = {
        server_url = "https://${domain}";
        dns = {
          base_domain = "tail.sljusard.com";
          override_local_dns = false;
        };
        derp.server = {
          enabled = true;
          automatically_add_embedded_derp_region = true;
          region_id = 999;
          region_code = "self";
          region_name = "Ecoserver";
          stun_listen_addr = "0.0.0.0:${toString stunPort}";
        };
      };
    };

    services.headplane = {
      enable = true;
      settings.server = {
        host = "127.0.0.1";
        port = 4010;
        base_url = cfg.settings.server_url;
        cookie_secret_path = "/var/lib/headplane/cookie-secret";
      };
    };

    systemd.services.headplane.preStart = ''
      if [ ! -e "${ui.cookie_secret_path}" ]; then
        set -o pipefail
        umask 077
        ${pkgs.openssl}/bin/openssl rand -hex 16 | tr -d '\n' > "${ui.cookie_secret_path}.tmp"
        mv "${ui.cookie_secret_path}.tmp" "${ui.cookie_secret_path}"
      fi
    '';

    networking.firewall.allowedUDPPorts = [ stunPort ];

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      @headplane path /admin /admin/*
      reverse_proxy @headplane ${ui.host}:${toString ui.port}
      reverse_proxy ${cfg.address}:${toString cfg.port}
    '';
  };

}
