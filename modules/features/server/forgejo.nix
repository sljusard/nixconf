{ self, ... }: {

  # State: /var/lib/forgejo (data/ = old rootless /var/lib/gitea volume, custom/conf = app.ini + secrets)
  # Secrets (auto-generated if missing): /var/lib/forgejo/custom/conf/{secret_key,internal_token,oauth2_jwt_secret,lfs_jwt_secret}
  # Admin CLI: forgejo-admin <args>   (e.g. forgejo-admin admin user list)
  # Runner token (root-only): /var/lib/forgejo/forgejoToken.key
  flake.nixosModules.forgejo = { config, lib, pkgs, ... }: let
    cfg = config.services.forgejo;
    backupDir = "/var/backup/forgejo";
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

    services.postgresqlBackup.databases = [ "forgejo" ];

    backups.restic.forgejo.paths = [
      "${config.services.postgresqlBackup.location}/forgejo.sql.zstd"
      "${backupDir}/state.tar"
    ];

    systemd.services.restic-backups-forgejo.after = [ "postgresqlBackup-forgejo.service" ];

    systemd.services.postgresqlBackup-forgejo.serviceConfig = let
      systemctl = "${config.systemd.package}/bin/systemctl";
      marker = "/run/forgejo-backup-$INVOCATION_ID";
    in {
      ExecStartPre = lib.mkBefore [ "+${pkgs.writeShellScript "pause-forgejo" ''
        set -eu
        if ${systemctl} is-active --quiet forgejo.service; then
          umask 077
          : > "${marker}"
          ${systemctl} stop forgejo.service
        fi
      ''}" ];
      ExecStartPost = [ "+${pkgs.writeShellScript "backup-forgejo" ''
        set -eu
        umask 077
        ${pkgs.coreutils}/bin/install -d -m 0700 ${backupDir}
        archive=$(${pkgs.coreutils}/bin/mktemp ${backupDir}/.state.tar.XXXXXXXX)
        trap '${pkgs.coreutils}/bin/rm -f "$archive"' EXIT
        ${pkgs.gnutar}/bin/tar -cf "$archive" -C ${cfg.stateDir} .
        ${pkgs.coreutils}/bin/mv -f "$archive" ${backupDir}/state.tar
      ''}" ];
      # ExecStopPost also runs when either backup fails.
      ExecStopPost = lib.mkAfter [ "+${pkgs.writeShellScript "resume-forgejo" ''
        set -eu
        if test -f "${marker}"; then
          ${systemctl} start forgejo.service
          ${pkgs.coreutils}/bin/rm "${marker}"
        fi
      ''}" ];
    };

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
