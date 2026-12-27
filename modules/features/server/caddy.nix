{ self, ... }: {
  flake.nixosModules.caddy = { config, lib, pkgs, ... }:
  let
    caddy = config.services.caddy;
    ingress = "/run/caddy-ingress";
    names = lib.concatMap (host: [ host.hostName ] ++ host.serverAliases)
      (builtins.attrValues caddy.virtualHosts);
    hostnames = lib.unique (map (name:
      lib.toLower (lib.removeSuffix ":443" (lib.removePrefix "https://" name))
    ) names);
    allowedSni = pkgs.writeText "caddy-sni.acl" (lib.concatLines hostnames);
  in {
    key = toString ./caddy.nix;
    imports = [ self.nixosModules.fail2ban ];

    config = {
      # The socket inherits HAProxy's group from the setgid directory
      systemd.tmpfiles.rules = [
        "d ${ingress} 2750 ${caddy.user} ${config.services.haproxy.group} -"
      ];

      services.fail2ban.jails.haproxy-sni = {
        settings = {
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
        config = ''
          global
            chroot ${ingress}
            log stdout format raw local0

          defaults
            mode tcp
            log global
            timeout connect 5s
            timeout client 1h
            timeout server 1h

          frontend https
            bind :443
            bind :::443 v6only
            log-format "src=%ci reason=%[var(sess.reason)] sni=%[var(sess.sni)]"

            tcp-request inspect-delay 5s
            acl hello req.ssl_hello_type 1
            acl allowed req.ssl_sni -i -f ${allowedSni}
            acl plaintext req.payload(0,0) -m reg ^(GET|HEAD|POST|PUT|DELETE|OPTIONS|PATCH|CONNECT|TRACE|PRI)[[:space:]]
            tcp-request content set-log-level silent if hello allowed
            tcp-request content accept if hello allowed
            tcp-request content set-var(sess.sni) req.ssl_sni if hello
            tcp-request content set-var(sess.reason) str(missing_sni) if hello
            tcp-request content set-var(sess.reason) str(unknown_sni) if hello { var(sess.sni) -m found }
            tcp-request content set-var(sess.reason) str(plaintext_http) if plaintext
            acl invalid var(sess.reason) -m found
            tcp-request content reject if invalid
            tcp-request content set-var(sess.reason) str(incomplete_or_unsupported) if WAIT_END
            tcp-request content reject
            default_backend caddy

          backend caddy
            server local /https.sock send-proxy-v2
        '';
      };

      services.caddy = {
        enable = true;
        globalConfig = ''
          auto_https disable_redirects
          default_bind unix/${ingress}/https.sock|0660
          servers {
            protocols h1 h2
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
