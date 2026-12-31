{ self, inputs, ... }: {
  
  flake.nixosModules.ecoserverConfiguration = { pkgs, lib, ... }: let
    selfpkgs = self.packages."${pkgs.stdenv.hostPlatform.system}";
  in {
    # ======================== #
    # === NixOS ESSENTIALS === #
    # ======================== #

    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;

    nix.settings.experimental-features = [ "nix-command" "flakes" ];
  
    networking.hostName = "ecoserver";

    networking.networkmanager.enable = true;

    # =================== # 
    # === AUTOMATIONS === #
    # =================== #

    # Automatic upgrading
    system.autoUpgrade.enable = false;
    system.autoUpgrade.dates = "weekly";

    # Automatic cleanup
    nix.gc.automatic = true;
    nix.gc.dates = "daily";
    nix.gc.options = "--delete-older-than 7d";
    nix.settings.auto-optimise-store = true;

    services.restic.backups.ecoserver = {
      paths = [ "/var/backup" ];
      repository = "rest:http://10.77.0.1:3040/ecoserver/";
      environmentFile = "/home/sljusard/ecoserver-backup.env";
      initialize = true;
      timerConfig = {
        OnCalendar = "*-*-* 04:00:00";
        Persistent = true;
      };
    };

    # ================ #
    # === KEYBOARD === #
    # ================ #

    services.xserver.xkb = {
      layout = "us,us,ru";
      variant = ",colemak,";
      options = "
        grp:alt_shift_toggle,
      	compose:rctrl
      ";
    };

    # ===================== #
    # === USER SETTINGS === #
    # ===================== #

    users.users.sljusard = {
      isNormalUser = true;
      description = "Denis Sliusar";
      extraGroups = [ "networkmanager" "wheel" "media" ];
      packages = with pkgs; [
      ];
    };

    # ========================== #
    # === MODULES & PACKAGES === #
    # ========================== #

    nixpkgs.config.allowUnfree = true;

    imports = with self.nixosModules; [
      git
      locale
      ssh-server # Depends on ecoserverSSH
      continuwuity
      podman
      docker
      livekit
      navidrome
      jellyfin
      immich
      wikijs
      element-web
      forgejo
      rest-server
      vaultwarden

      # Host specific modules
      ecoserverHardware
      ecoserverSSH
      ecoserverNetworking
    ];

    environment.systemPackages = with pkgs; [
      openssl
      jq
      gawk
      restic
    ];

    # ========================= #
    # === FILESYSTEM MOUNTS === #
    # ========================= #

    # NAS mount
    boot.supportedFilesystems = [ "nfs" ];
    services.rpcbind.enable = true;

    fileSystems."/mnt/warehouse" = {
      device = "192.168.88.60:/nfs/warehouse";
      fsType = "nfs";
      # No idle-timeout: services (SFTPGo, Navidrome, Jellyfin) run in their own mount
      # namespaces, so the host sees the share as idle and would unmount it under them
      options = [ "x-systemd.automount" "noauto" ];
    };

    # ====================== #
    # === SHELL SETTINGS === #
    # ====================== #

    programs.fish.enable = true;
    programs.fish.package = selfpkgs.myEnvironment;

    programs.fish.shellAliases = {
      rebuild = "sudo nixos-rebuild switch --flake /home/sljusard/nixconf#ecoserver -L";
      sysconf = "vim /home/sljusard/nixconf/modules/hosts/ecoserver/configuration.nix"; # Edit host-specific configuration
      update-podman = "podman compose down && podman compose pull && podman compose up -d";
    };

    # ================ #
    # === AUTHELIA === #
    # ================ #

    services.authelia.instances = { 
      econadzor-org = {
        enable = true;
        user = "sljusard";
        secrets = {
          jwtSecretFile = "/home/sljusard/authelia-secrets/jwt";
          sessionSecretFile = "/home/sljusard/authelia-secrets/session";
          storageEncryptionKeyFile = "/home/sljusard/authelia-secrets/storage";
        };
        settings = {
          theme = "auto";
          server.address = "tcp://127.0.0.1:9091/";
          authentication_backend = {
            file.path = "/var/lib/authelia-econadzor-org/users.yml";
            password_reset.disable = true;
          };
          access_control = {
            default_policy = "deny";
            rules = [
              { domain = "wfr.econadzor.org"; policy = "one_factor"; }
              { domain = "pt.econadzor.org"; policy = "one_factor"; }
            ];
          };
          session = {
            inactivity = "8h";
            expiration = "12h";
            cookies = [{
              domain = "econadzor.org";
              authelia_url = "https://auth.econadzor.org";
            }];
          };
          storage.local.path = "/var/lib/authelia-econadzor-org/db.sqlite3";
          notifier.filesystem.filename = "/var/lib/authelia-econadzor-org/notification.txt";
        };
      };
    };

    # ====================== #
    # === [TEST] GRAFANA === #
    # ====================== #
    
    services.grafana = {
      enable = true;
      settings = {
        server = {
          http_addr = "127.0.0.1";
          http_port = 3030;
          enforce_domain = false;
          enable_gzip = true;
          domain = "grafana.sljusard.com";
        };
        analytics.reporting_enabled = false;
        security.secret_key = "SW2YcwTIb9zpOOhoPsMm"; # Temp key, test purposes only
      };
    };
    
    services.prometheus.exporters.node = {
      enable = true;
      port = 9000;

      enabledCollectors = [
        "ethtool"
        "softirqs"
        "systemd"
        "tcpstat"
        "wifi"
      ];
    };

    # ===================== #
    # === TIME & LOCALE === #
    # ===================== #

    time.timeZone = "Asia/Yekaterinburg";

    # ====================== #
    # === OTHER SETTINGS === #
    # ====================== #

    services.printing.enable = false;

    security.rtkit.enable = true;

    programs.git.enable = true;
    programs.git.package = selfpkgs.myGit;

    system.stateVersion = "25.11";
  };
}
