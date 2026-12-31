{ ... }: {
  flake.nixosModules.ecoserverResticBackup = { ... }: {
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
  };
}
