{ self, ... }: {

  # State: /var/lib/forgejo (data/ = old rootless /var/lib/gitea volume, custom/conf = app.ini + secrets)
  # Secrets (auto-generated if missing): /var/lib/forgejo/custom/conf/{secret_key,internal_token,oauth2_jwt_secret,lfs_jwt_secret}
  # Admin CLI: forgejo-admin <args>   (e.g. forgejo-admin admin user list)
  # Runner token (root-only): /var/lib/forgejo/forgejoToken.key
  flake.nixosModules.forgejo = { config, lib, pkgs, ... }: let
    cfg = config.services.forgejo;
    domain = "git.sljusard.com";
    httpPort = 3000;
    sshPort = 3022;
  in {
    imports = with self.nixosModules; [ caddy postgres podman restic-backup ];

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
        actions.ENABLED = true;
        service.DISABLE_REGISTRATION = true;
      };
    };

    services.forgejo-runner.instances.ecoserver = {
      enable = true;
      runtimes.podman = true;
      runtimes.docker = false;
      settings = {
        runner = {
          capacity = 2;
          labels = [
            "docker:docker://node:22-bookworm"
            "ubuntu-latest:docker://node:22-bookworm"
          ];
        };
        container.docker_host = "unix:///run/podman/podman.sock";
        server.connections.forgejo = {
          url = "https://${domain}/";
          uuid = "6ab3ce4a-a6eb-49f0-9734-1f5923bf8c5d";
        };
      };
      secrets.server.connections.forgejo.token_url = "${cfg.stateDir}/forgejoToken.key";
    };

    systemd.tmpfiles.rules = [
      "d '${cfg.stateDir}/data/git' 0750 ${cfg.user} ${cfg.group} - -"
      "z '${cfg.stateDir}/data/git' 0750 ${cfg.user} ${cfg.group} - -"
    ];

    # Helper package for quick access to admin CLI
    environment.systemPackages = [
      (pkgs.writeShellScriptBin "forgejo-admin" ''
        exec sudo -u ${cfg.user} ${cfg.package}/bin/forgejo \
          --work-path ${cfg.stateDir} --config ${cfg.customDir}/conf/app.ini "$@"
      '')
    ];

    systemd.services.forgejo.serviceConfig.IPAccounting = true;

    networking.firewall.allowedTCPPorts = [ sshPort ];

    services.caddy.virtualHosts.${domain}.extraConfig = ''
      reverse_proxy 127.0.0.1:${toString httpPort}
    '';

    # ===============
    # === BACKUPS ===
    # ===============

    services.postgresqlBackup.databases = [ cfg.database.name ];

    # Restic triggers the dump while Forgejo is stopped.
    systemd.services.postgresqlBackup-forgejo.startAt = lib.mkForce [];
    backups.restic.forgejo = {
      schedule = config.services.postgresqlBackup.startAt;
      paths = [
        "${config.services.postgresqlBackup.location}/${cfg.database.name}.sql.zstd"
        cfg.stateDir
      ];
    };

    # Order: Stop Forgejo -> Dump PSQL -> restic snapshot -> Resume Forgejo
    systemd.services.restic-backups-forgejo = let
      systemctl = "${config.systemd.package}/bin/systemctl";
      marker = "$RUNTIME_DIRECTORY/resume-forgejo";
    in {
      preStart = lib.mkAfter ''
        if ${systemctl} is-active --quiet forgejo.service; then
          : > "${marker}"
          ${systemctl} stop forgejo.service
        fi
        ${systemctl} start postgresqlBackup-forgejo.service
      '';
      # postStop also runs if the dump or snapshot fails.
      postStop = lib.mkBefore ''
        if test -f "${marker}"; then
          ${systemctl} start forgejo.service
        fi
      '';
    };

  };

}
