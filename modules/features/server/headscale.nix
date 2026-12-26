{ ... }: {
  flake.nixosModules.headscale = { config, ... }: let
    cfg = config.services.headscale;
    domain = "headscale.sljusard.com";
    stunPort = 3841;
  in {
    services.headscale = {
      enable = true;
      address = "127.0.0.1";
      port = 8082;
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

    networking.firewall.allowedUDPPorts = [ stunPort ];

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      reverse_proxy ${cfg.address}:${toString cfg.port}
    '';
  };

}
