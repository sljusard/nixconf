{ self, ... }: {

  # Secrets (root-only): /var/lib/vaultwarden/.env
  # ADMIN_TOKEN=...   (admin UI: https://vw.econadzor.org/admin)
  flake.nixosModules.vaultwarden = { config, ... }: let
    cfg = config.services.vaultwarden;
    domain = "vw.econadzor.org";
    port = 3800;
  in {
    imports = with self.nixosModules; [ caddy restic-backup ];

    services.vaultwarden = {
      enable = true;
      backupDir = "/var/backup/vaultwarden";
      environmentFile = "/var/lib/vaultwarden/.env";
      config = {
        DOMAIN = "https://${domain}";
        ROCKET_ADDRESS = "127.0.0.1";
        ROCKET_PORT = port;
        SIGNUPS_ALLOWED = false;
      };
    };

    systemd.services.vaultwarden.serviceConfig.IPAccounting = true;

    # Backup
    backups.restic.vaultwarden = {
      paths = [ cfg.backupDir ] ++ cfg.environmentFile;
      schedule = "23:30";
    };

    systemd.services.restic-backups-vaultwarden.after = [ "backup-vaultwarden.service" ]; # In case both services start simultaneously for whatever reason

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      reverse_proxy 127.0.0.1:${toString port}
    '';
  };

}
