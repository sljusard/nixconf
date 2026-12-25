{ self, ... }: {

  flake.nixosModules.firefox-quadlet = { ... }: {
    imports = [ self.nixosModules.podman ];

    virtualisation.quadlet.containers.firefox.containerConfig = {
      image = "lscr.io/linuxserver/firefox:latest";
      autoUpdate = "registry";
      publishPorts = [ "127.0.0.1:5800:3000" ];
      volumes = [ "firefox-config:/config" ];
      podmanArgs = [ "--shm-size=1g" ];
    };
  };

}
