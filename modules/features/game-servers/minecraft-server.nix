{ ... }: {

  flake.nixosModules.minecraft = { pkgs, ... }: {
    services.minecraft-server = {
      enable = true;
      eula = true;
      declarative = true;
      openFirewall = true;
      package = pkgs.papermc;

      serverProperties = {
        gamemode = "survival";
        difficulty = "normal";
        online-mode = true;
        white-list = true;
      };

      whitelist = {
        # "PlayerName" = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx";
      };
    };
  };

}
