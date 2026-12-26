{ ... }: {
  flake.nixosModules.caddy = {
    key = toString ./caddy.nix;
    config = {
      services.caddy = {
        enable = true;
        globalConfig = ''
          auto_https disable_redirects
          cert_issuer acme {
            disable_http_challenge
          }
        '';
      };

      networking.firewall.allowedTCPPorts = [ 443 ];
    };
  };
}
