{ self, ... }: {

  flake.nixosModules.ecoserverNetworking = { ... }: {
    imports = with self.nixosModules; [
      caddy
      wireguard
    ];

    networking.wireguard.interfaces.wg0 = {
      ips = [ "10.77.0.1/24" ];
      listenPort = 43950;

      peers = [
        {
          name = "archmagos";
          publicKey = "IOm5SG97Mlq+NArJbz5DVMLhGkiHX0XPsVyXpO/OMhY=";
          allowedIPs = [ "10.77.0.2/32" ];
        }
      ];
    };

    services.caddy.virtualHosts = {
      "budibase.econadzor.org".extraConfig = ''
        reverse_proxy 127.0.0.1:10000
      '';

      "stream.econadzor.com".extraConfig = ''
        reverse_proxy 127.0.0.1:8085
      '';

      "mail.econadzor.org".extraConfig = ''
        @outsideLAN not remote_ip 192.168.88.0/24
        respond @outsideLAN 403

        reverse_proxy https://127.0.0.1:8443 {
          transport http {
            tls_insecure_skip_verify
          }
          header_up Host {host}
          header_up X-Forwarded-Proto https
          header_up X-Forwarded-For {remote_host}
        }
      '';

      "inbox.econadzor.org".extraConfig = ''
        reverse_proxy 127.0.0.1:8340
      '';

      "rw.sljusard.org".extraConfig = ''
        reverse_proxy 127.0.0.1:3500
      '';

      "webmail.econadzor.org".extraConfig = ''
        reverse_proxy 127.0.0.1:7151
      '';

      "auth.econadzor.org".extraConfig = ''
        reverse_proxy 127.0.0.1:9091
      '';

      "wfr.econadzor.org".extraConfig = ''
        forward_auth 127.0.0.1:9091 {
          uri /api/authz/forward-auth
          copy_headers Remote-User Remote-Groups Remote-Email Remote-Name
        }
        reverse_proxy 127.0.0.1:7120
      '';

      "pt.econadzor.org".extraConfig = ''
        forward_auth 127.0.0.1:9091 {
          uri /api/authz/forward-auth
          copy_headers Remote-User Remote-Groups Remote-Email Remote-Name
        }
        reverse_proxy 127.0.0.1:4440
      '';
    };

    networking.hosts = {
      "192.168.88.63" = [
        "econadzor.org"
        "matrix.econadzor.org"
        "livekit.econadzor.org"
        "chat.econadzor.org"
        "grafana.sljusard.com"
        "mail.econadzor.org"
        "git.sljusard.com" # Forgejo
        "auth.econadzor.org"
        "wfr.econadzor.org"
      ];
    };

    networking.firewall.enable = true;
    networking.firewall.allowedTCPPorts = [
      25 465 587 # SMTP
      143 993 # IMAP
      110 995 # POP3
      4190 # Sieve
      4440 3389 # Other
      4544 # Navidrome (LAN access only)
    ];
    networking.firewall.allowedUDPPorts = [ 3389 8189 ];
  };

}
