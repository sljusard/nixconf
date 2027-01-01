{ self, ... }: {

  flake.nixosModules.navidrome = { pkgs, lib, ... }: {
    imports = [ self.nixosModules.caddy ];

    services.navidrome = {
      enable = true;
      settings.Port = 4544;
      settings.MusicFolder = "/mnt/warehouse/media/music";
      settings.Address = "0.0.0.0";
    };

    systemd.services.navidrome.serviceConfig.IPAccounting = true;

    services.caddy.virtualHosts = {
      "music.sljusard.org".extraConfig = ''
        reverse_proxy 127.0.0.1:4544
      '';
    };

  };

}
