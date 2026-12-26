{ self, ... }: {

  flake.nixosModules.element-web = { ... }: {
    imports = with self.nixosModules; [ caddy podman ];

    virtualisation.quadlet.containers.element-web.containerConfig = {
      image = "docker.io/vectorim/element-web:latest";
      autoUpdate = "registry";
      environments.ELEMENT_WEB_PORT = "8080";
      publishPorts = [ "127.0.0.1:6100:8080" ];
      volumes = [ "${./config.json}:/app/config.json:ro" ];
    };

    services.caddy.virtualHosts."chat.econadzor.org".extraConfig = ''
      reverse_proxy 127.0.0.1:6100
    '';
  };

}
