{ self, ... }: {
  flake.nixosModules.caddy = { config, options, lib, pkgs, ... }:
  let
    caddy = config.services.caddy;
    ingress = "/run/caddy-ingress";
    names = lib.concatMap (host: [ host.hostName ] ++ host.serverAliases)
      (builtins.attrValues caddy.virtualHosts);
    hostnames = lib.unique (map (name:
      lib.toLower (lib.removeSuffix ":443" (lib.removePrefix "https://" name))
    ) names);
    allowedSni = pkgs.writeText "caddy-sni.acl" (lib.concatLines hostnames);
    # https://www.cloudflare.com/ips-v4/ and https://www.cloudflare.com/ips-v6/
    cloudflareIPs = lib.splitString "\n" (lib.trim (builtins.readFile ./cloudflare-ips.txt));
    ignoreip = lib.concatStringsSep " " (
      [ config.services.fail2ban.jails.DEFAULT.settings.ignoreip ] ++ cloudflareIPs
    );
  in {
    key = toString ./caddy.nix;
    imports = [ self.nixosModules.fail2ban ];

    config = {
      # The socket inherits HAProxy's group from the setgid directory
      systemd.tmpfiles.rules = [
        "d ${ingress} 2750 ${caddy.user} ${config.services.haproxy.group} -"
      ];

      systemd.services.caddy.serviceConfig.IPAccounting = true;

      systemd.services.haproxy = {
        after = [ "caddy.service" ];
        reloadTriggers = [ config.environment.etc."haproxy.cfg".source ];
      };

      services.fail2ban.jails.recidive.settings.ignoreip = ignoreip;
      services.fail2ban.jails.haproxy-sni = {
        settings = {
          inherit ignoreip;
          port = "443";
          protocol = "tcp";
          maxretry = 1;
          findtime = "10m";
          usedns = "no";
        };
        filter.Definition = {
          journalmatch = "_SYSTEMD_UNIT=haproxy.service";
          failregex = ''^\s*(?:(?:\S+\s+)?haproxy(?:\[\d+\])?:\s+)?src=<ADDR> reason=(?:missing_sni|unknown_sni|plaintext_http) sni='';
        };
      };

      services.haproxy = {
        enable = true;
        config = builtins.replaceStrings
          [ "@ingress@" "@allowedSni@" ]
          [ ingress (toString allowedSni) ]
          (builtins.readFile ./haproxy.cfg);
      };

      services.caddy = {
        enable = true;
        # Caddyfile copies default_bind into ACME's TCP-only challenge listener.
        adapter = null;
        configFile = pkgs.runCommand "caddy.json" {} ''
          ${caddy.package}/bin/caddy adapt --adapter caddyfile \
            --config ${options.services.caddy.configFile.default} |
            ${pkgs.jq}/bin/jq -e '
              (.apps.tls.automation.policies[].issuers[] | select(.module == "acme")
                | .challenges) |= (.bind_host = "127.0.0.1" | .["tls-alpn"].alternate_port = 9443)
            ' > "$out"
        '';
        globalConfig = ''
          auto_https disable_redirects
          default_bind unix/${ingress}/https.sock|0660
          servers {
            protocols h1 h2
            strict_sni_host
            listener_wrappers {
              proxy_protocol
              tls
            }
          }
          cert_issuer acme {
            disable_http_challenge
          }
        '';
      };

      networking.firewall.allowedTCPPorts = [ 443 ];
    };
  };
}
