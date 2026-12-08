{ self, ... }: {

  # State: /var/lib/forgejo (data/ = old rootless /var/lib/gitea volume, custom/conf = app.ini + secrets)
  # Secrets (auto-generated if missing): /var/lib/forgejo/custom/conf/{secret_key,internal_token,oauth2_jwt_secret,lfs_jwt_secret}
  # Admin CLI: forgejo-admin <args>   (e.g. forgejo-admin admin user list)
  flake.nixosModules.forgejo = { config, pkgs, ... }: let
    cfg = config.services.forgejo;
    domain = "git.sljusard.com";
    httpPort = 3000;
    sshPort = 3022;
  in {
    imports = [ self.nixosModules.postgres ];

    services.forgejo = {
      enable = true;
      package = pkgs.forgejo;
      database.type = "postgres";
      lfs.enable = true;
      # Rootless image layout
      lfs.contentDir = "${cfg.stateDir}/data/git/lfs";
      repositoryRoot = "${cfg.stateDir}/data/git/repositories";
      settings = {
        server = {
          DOMAIN = domain;
          ROOT_URL = "https://${domain}/";
          HTTP_ADDR = "127.0.0.1";
          HTTP_PORT = httpPort;
          START_SSH_SERVER = true;
          SSH_PORT = sshPort;
          SSH_LISTEN_PORT = sshPort;
          BUILTIN_SSH_SERVER_USER = "git";
        };
      };
    };

    systemd.tmpfiles.rules = [
      "d '${cfg.stateDir}/data/git' 0750 ${cfg.user} ${cfg.group} - -"
      "z '${cfg.stateDir}/data/git' 0750 ${cfg.user} ${cfg.group} - -"
    ];

    services.postgresqlBackup.databases = [ "forgejo" ];

    # Helper package for quick access to admin CLI
    environment.systemPackages = [
      (pkgs.writeShellScriptBin "forgejo-admin" ''
        exec sudo -u ${cfg.user} ${cfg.package}/bin/forgejo \
          --work-path ${cfg.stateDir} --config ${cfg.customDir}/conf/app.ini "$@"
      '')
    ];

    networking.firewall.allowedTCPPorts = [ sshPort ];

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      reverse_proxy 127.0.0.1:${toString httpPort}
    '';
  };

}
