{ self, ... }: {

  # Secrets (root-only): /var/lib/vaultwarden/.env
  # ADMIN_TOKEN=...   (admin UI: https://vw.econadzor.org/admin)
  flake.nixosModules.vaultwarden = { ... }: let
    domain = "vw.econadzor.org";
    port = 3800;
  in {
    imports = [ self.nixosModules.caddy ];

    services.vaultwarden = {
      enable = true;
      backupDir = "/var/backup/vaultwarden";
      environmentFile = "/var/lib/vaultwarden/.env";
      config = {
        DOMAIN = "https://${domain}";
        ROCKET_ADDRESS = "127.0.0.1";
        ROCKET_PORT = port;
        SIGNUPS_ALLOWED = false;
      };
    };

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      reverse_proxy 127.0.0.1:${toString port}
    '';
  };

}
