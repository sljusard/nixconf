{ self, ... }: {

  flake.nixosModules.netbird = { config, pkgs, lib, ... }: let
    domain = "netbird.sljusard.com";
    url = "https://${domain}";
    backend = "127.0.0.1:8011";
    stunPort = 3840; # LiveKit uses 3478
    dashboard = config.services.netbird.server.dashboard;
    serverConfig = (pkgs.formats.yaml {}).generate "netbird.yaml" {
      server = {
        listenAddress = backend;
        exposedAddress = "${url}:443";
        stunPorts = [ stunPort ];
        healthcheckAddress = "127.0.0.1:8012";
        dataDir = "/var/lib/netbird-server";
        store.engine = "sqlite";
        reverseProxy.trustedHTTPProxies = [ "127.0.0.1/32" ];
        auth = {
          issuer = "${url}/oauth2";
          signKeyRefreshEnabled = true;
          dashboardRedirectURIs = [ "${url}/nb-auth" "${url}/nb-silent-auth" ];
          cliRedirectURIs = [ "http://localhost:53000/" ];
        };
      };
    };
  in {
    imports = [ self.nixosModules.caddy ];

    services.netbird.server.dashboard = {
      enable = true;
      inherit domain;
      managementServer = url;
      settings = {
        AUTH_AUTHORITY = "${url}/oauth2";
        AUTH_AUDIENCE = "netbird-dashboard";
        AUTH_CLIENT_ID = "netbird-dashboard";
        AUTH_SUPPORTED_SCOPES = "openid profile email groups";
        AUTH_REDIRECT_URI = "/nb-auth";
        AUTH_SILENT_REDIRECT_URI = "/nb-silent-auth";
      };
    };

    systemd.services.netbird-server = {
      description = "NetBird combined server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      path = [ pkgs.openssl ];
      serviceConfig = {
        DynamicUser = true;
        StateDirectory = "netbird-server";
        StateDirectoryMode = "0700";
        WorkingDirectory = "/var/lib/netbird-server";
        UMask = "0077";
        Restart = "on-failure";
        RestartSec = 5;
      };
      script = ''
        if [ ! -e keys ]; then
          for i in 1 2 3; do
            openssl rand -base64 32
          done > keys.tmp
          mv keys.tmp keys
        fi
        {
          read -r NB_AUTH_SECRET
          read -r NB_STORE_ENCRYPTION_KEY
          read -r NB_IDP_SESSION_COOKIE_ENCRYPTION_KEY
        } < keys
        export NB_AUTH_SECRET NB_STORE_ENCRYPTION_KEY NB_IDP_SESSION_COOKIE_ENCRYPTION_KEY
        exec ${lib.getExe pkgs.netbird-combined} --config ${serverConfig}
      '';
    };

    networking.firewall.allowedUDPPorts = [ stunPort ];

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      @grpc header Content-Type application/grpc*
      @backend path /relay* /ws-proxy/* /api/* /oauth2/*
      route {
        reverse_proxy @grpc h2c://${backend}
        reverse_proxy @backend ${backend}
        root * ${dashboard.finalDrv}
        try_files {path} {path}.html {path}/
        file_server
      }
    '';
  };

}
