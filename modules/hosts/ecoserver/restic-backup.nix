{ ... }: {
  flake.nixosModules.ecoserverResticBackup = { config, pkgs, ... }: {
    services.restic.backups.ecoserver = {
      paths = [ "/var/backup" ];
      repository = "rest:http://10.77.0.1:3040/ecoserver/";
      environmentFile = "/home/sljusard/ecoserver-backup.env";
      initialize = true;
      timerConfig = {
        OnCalendar = "*-*-* 04:00:00";
        Persistent = true;
      };
    };

    systemd.services.restic-to-hetzner = let
      source = config.services.restic.server.dataDir;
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
