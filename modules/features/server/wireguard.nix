{ ... }: {

  flake.nixosModules.wireguard = { config, lib, pkgs, ... }: let
    cfg = config.networking.wireguard.interfaces.wg0;
  in {
    key = "nixconf#nixosModules.wireguard";

    environment.systemPackages = [ pkgs.wireguard-tools ];

    networking.wireguard.interfaces.wg0 = {
      privateKeyFile = lib.mkDefault "/var/lib/wireguard/wg0.key";
      generatePrivateKeyFile = lib.mkDefault true;
    };

    systemd.tmpfiles.rules = [
      "d /var/lib/wireguard 0700 root root -"
    ];

    networking.firewall.allowedUDPPorts =
      lib.optional (cfg.listenPort != null) cfg.listenPort;
  };

}
