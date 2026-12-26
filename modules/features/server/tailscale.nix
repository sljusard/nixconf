{ ... }: let
  domain = "headscale.sljusard.com";
  url = "https://${domain}";
in {
  flake.nixosModules.headscale = { config, ... }: let
    cfg = config.services.headscale;
    stunPort = 3841; # LiveKit and NetBird use 3478 and 3840
  in {
    services.headscale = {
      enable = true;
      address = "127.0.0.1";
      port = 8082;
      settings = {
        server_url = url;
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

  flake.nixosModules.tailscale = { ... }: {
    services.tailscale = {
      enable = true;
      openFirewall = true;
      extraUpFlags = [ "--login-server=${url}" ];
    };
  };
}
