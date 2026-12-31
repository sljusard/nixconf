{ self, ... }: {

  # Secrets (root-only): /var/lib/wikijs/.env
  # DB_PASS=..., ADMIN_EMAIL=..., ADMIN_PASS=...
  flake.nixosModules.wikijs = { config, ... }: let
    cfg = config.virtualisation.quadlet.containers.wikijs.containerConfig;
    port = 3200;
  in {
    imports = with self.nixosModules; [ caddy postgres podman restic-backup ];

    services.postgresql.ensureDatabases = [ "wikijs" ];
    services.postgresql.ensureUsers = [{ name = "wikijs"; ensureDBOwnership = true; }];
    services.postgresqlBackup.databases = [ cfg.environments.DB_NAME ];

    backups.restic.wikijs.paths = [
      "${config.services.postgresqlBackup.location}/${cfg.environments.DB_NAME}.sql.zstd"
    ] ++ cfg.environmentFiles;

    systemd.services.restic-backups-wikijs.after = [ "postgresqlBackup-${cfg.environments.DB_NAME}.service" ];

    virtualisation.quadlet.containers.wikijs = {
      containerConfig = {
        image = "ghcr.io/requarks/wiki:3";
        networks = [ "host" ];
        autoUpdate = "registry";
        environments = {
          DB_HOST = "127.0.0.1";
          DB_PORT = "5432";
          DB_NAME = "wikijs";
          DB_USER = "wikijs";
          WIKI_PORT = toString port;
        };
        environmentFiles = [ "/var/lib/wikijs/.env" ];
      };
      unitConfig = {
        Requires = [ "postgresql-setup.service" ];
        After = [ "postgresql-setup.service" ];
      };
    };

    systemd.tmpfiles.rules = [ "d /var/lib/wikijs 0700 root root -" ];

    services.caddy.virtualHosts."wiki.econadzor.org".extraConfig = ''
      reverse_proxy 127.0.0.1:${toString port}
    '';
  };

}
