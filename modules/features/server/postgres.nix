{ config, pkgs, lib, ... }: {

  # To set DB password: sudo -u postgres psql -c '\password <role>'
  flake.nixosModules.postgres = { pkgs, lib, ... }: {
    services.postgresql = {
      enable = true;
      package = pkgs.postgresql_18; # Major upgrades need a manual pg_upgrade
    };

    # Dumps are in /var/backup/postgresql/<db>.sql.zst (+ .prev)
    services.postgresqlBackup = {
      enable = true;
      compression = "zstd";
      startAt = "*-*-* 03:00:00";
    };
  };

}
