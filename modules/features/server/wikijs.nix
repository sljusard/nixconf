{ self, ... }: {

  # Secrets (root-only): /var/lib/wikijs/.env
  # DB_PASS=..., ADMIN_EMAIL=..., ADMIN_PASS=...
  #
  # Runs a Podman Quadlet
  flake.nixosModules.wikijs = { pkgs, lib, ... }: let
    port = 3200;

    quadletFile = pkgs.writeText "wikijs.container" ''
      [Unit]
      Description=Wiki.js
      Requires=postgresql-setup.service
      After=postgresql-setup.service
      PartOf=wikijs-quadlet.service

      [Container]
      Image=ghcr.io/requarks/wiki:3
      ContainerName=wikijs
      Network=host
      AutoUpdate=registry
      Environment=DB_HOST=127.0.0.1 DB_PORT=5432 DB_NAME=wikijs DB_USER=wikijs WIKI_PORT=${toString port}
      EnvironmentFile=/var/lib/wikijs/.env

      [Service]
      Restart=always
      TimeoutStartSec=900
    '';
  in {
    imports = [ self.nixosModules.postgres ];

    services.postgresql.ensureDatabases = [ "wikijs" ];
    services.postgresql.ensureUsers = [{ name = "wikijs"; ensureDBOwnership = true; }];
    services.postgresqlBackup.databases = [ "wikijs" ];

    virtualisation.podman.enable = true;

    environment.etc."containers/systemd/wikijs.container".source = quadletFile;

    systemd.services.wikijs-quadlet = {
      description = "Anchor for quadlet-generated wikijs.service";
      wantedBy = [ "multi-user.target" ];
      wants = [ "wikijs.service" ];
      restartTriggers = [ quadletFile ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${pkgs.coreutils}/bin/true";
      };
    };

    # Daily 'podman auto-update'
    systemd.timers.podman-auto-update.wantedBy = [ "timers.target" ];

    systemd.tmpfiles.rules = [ "d /var/lib/wikijs 0700 root root -" ];

    services.caddy.virtualHosts."wiki.econadzor.org".extraConfig = ''
      reverse_proxy 127.0.0.1:${toString port}
    '';
  };

}
