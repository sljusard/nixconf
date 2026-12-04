{ inputs, ... }: {

  flake.nixosModules.podman = { pkgs, lib, ... }: {
    imports = [ inputs.quadlet-nix.nixosModules.quadlet ];
    virtualisation.quadlet.autoUpdate.enable = true;

    virtualisation.containers.enable = true;
    virtualisation.podman = {
      enable = true;
      dockerCompat = false;
      dockerSocket.enable = false;
      defaultNetwork.settings.dns_enabled = true;
    };

    environment.systemPackages = with pkgs; [
      dive
      distrobox
      distrobox-tui
      podman-tui
      podman-compose
    ];
  };

}
