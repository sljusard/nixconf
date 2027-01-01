{ self, ... }: {

  flake.nixosModules.continuwuity = { config, lib, ... }: {
    imports = with self.nixosModules; [ caddy restic-backup ];

    systemd.services.continuwuity.serviceConfig.IPAccounting = true;

    services.matrix-continuwuity.enable = true;
    services.matrix-continuwuity.settings = {
      global = {
	      server_name = "econadzor.org";
        allow_registration = false;
        allow_encryption = true;
        allow_federation = true;
	      trusted_servers = [ "matrix.org" ];
	      new_user_displayname_suffix = "";
	      matrix_rtc = {
          foci = [
            { 
              type = "livekit"; 
              livekit_service_url = "https://livekit.econadzor.org"; 
            } 
          ];
	      };
        max_request_size = 200000000;
        well_known = {
          client = "https://matrix.econadzor.org";
          server = "matrix.econadzor.org:443";
          support_email = "sljusarde@gmail.com";
        };
      };
    };

    services.caddy.virtualHosts = {
      "matrix.econadzor.org".extraConfig = ''
        reverse_proxy 127.0.0.1:6167
      '';

     "matrix.econadzor.org:443".extraConfig = ''
        reverse_proxy 127.0.0.1:6167
      '';

      "econadzor.org:443".extraConfig = ''
        reverse_proxy /.well-known/matrix* 127.0.0.1:6167
      '';
    };

    networking.firewall.allowedTCPPorts = [ 7881 ];
    networking.firewall.allowedUDPPortRanges = [ 
      { from = 50100; to = 50200; } 
      { from = 50300; to = 50400; }
    ];
    networking.firewall.allowedUDPPorts = [ 3478 ];

    # ===============
    # === BACKUPS ===
    # ===============

    backups.restic.continuwuity = {
      # DynamicUser makes /var/lib/continuwuity a symlink, which Restic won't follow.
      paths = [ "/var/lib/private/continuwuity" ];
      schedule = "02:00";
    };

    # Stop Continuwuity before backup and restore after
    systemd.services.restic-backups-continuwuity = let
      systemctl = "${config.systemd.package}/bin/systemctl";
      marker = "$RUNTIME_DIRECTORY/resume-continuwuity";
    in {
      preStart = lib.mkAfter ''
        if ${systemctl} is-active --quiet continuwuity.service; then
          : > "${marker}"
          ${systemctl} stop continuwuity.service
        fi
      '';
      postStop = lib.mkBefore ''
        if test -f "${marker}"; then
          ${systemctl} start continuwuity.service
        fi
      '';
    };

  };
}
