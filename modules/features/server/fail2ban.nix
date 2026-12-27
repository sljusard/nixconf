{ ... }: {
  flake.nixosModules.fail2ban = {
    key = toString ./fail2ban.nix;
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
    };
  };
}
