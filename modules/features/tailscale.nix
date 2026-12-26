{ ... }: {

  flake.nixosModules.tailscale = { ... }: {
    services.tailscale = {
      enable = true;
      openFirewall = true;
      extraUpFlags = [ "--login-server=https://headscale.sljusard.com" ];
    };
  };

}
