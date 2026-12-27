{ ... }: {
  flake.nixosModules.fail2ban = {
    key = toString ./fail2ban.nix;
    config.environment.etc."fail2ban/filter.d/per-jail-recidive.conf".text = ''
      [Definition]
      journalmatch = _SYSTEMD_UNIT=fail2ban.service
      # Use each jail's persisted ban count instead of pooling ban events.
      failregex = ^.*?\[(?!recidive\])[\w.-]+\] Increase Ban <ADDR> \((?:[5-9]|\d{2,})\s
    '';

    config.services.fail2ban = {
      enable = true;
      bantime = "24h";
      bantime-increment = {
        enable = true;
        multipliers = "1 2 4 7";
        maxtime = "168h";
        overalljails = false;
      };

      ignoreIP = [
        "10.0.0.0/8"
        "172.16.0.0/12"
        "192.168.0.0/16"
        "fc00::/7"
      ];

      daemonSettings.Definition.dbpurgeage = "100y";

      jails.recidive.settings = {
        filter = "per-jail-recidive";
        backend = "systemd";
        maxretry = 1;
        findtime = "10m";
        bantime = -1;
        "bantime.increment" = false;
        banaction = "%(banaction_allports)s";
        protocol = "all";
      };
    };
  };
}
