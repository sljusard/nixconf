{ self, ... }: {
  flake.nixosModules.ecoserverResticBackup = { config, pkgs, ... }: {
    imports = [ self.nixosModules.restic-backup ];

    backups.resticHome = config.users.users.sljusard.home;

    backups.restic.ecoserver = {
      paths = [ "/var/backup" ];
      repositoryName = config.networking.hostName;
    };

    systemd.services.restic-to-hetzner = let
      source = "/mnt/warehouse/backups/restic/";
    in {
      description = "Replicate Restic repositories to Hetzner Storage Box";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" "restic-backups-ecoserver.service" ];
      unitConfig.RequiresMountsFor = source;
      path = with pkgs; [ openssh rsync sshpass ];
      serviceConfig = {
        Type = "oneshot";
        User = "sljusard";
        LoadCredential = "hetzner-password:/home/sljusard/hetzner-box-1.password";
      };
      script = ''
        sshpass -f "$CREDENTIALS_DIRECTORY/hetzner-password" \
          rsync -rtvh --delay-updates --info=progress2 --outbuf=L --exclude='locks/*' ${source}/ hetzner-box-1:restic/
      '';
    };

    systemd.timers.restic-to-hetzner = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*-*-* 05:00:00";
        Persistent = true;
      };
    };
  };
}
