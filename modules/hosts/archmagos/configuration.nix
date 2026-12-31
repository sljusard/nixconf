{ self, inputs, ... }: {

  flake.nixosModules.archmagosConfiguration = { pkgs, lib, config, ... }: let
    selfpkgs = self.packages."${pkgs.stdenv.hostPlatform.system}";
  in {

    # ======================== #
    # === NixOS ESSENTIALS === #
    # ======================== #

    # Secure Boot via lanzaboote
    # Replaces systemd-boot
    # Keys in /var/lib/sbctl)
    boot.loader.systemd-boot.enable = lib.mkForce false;
    boot.loader.efi.canTouchEfiVariables = true;
    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      configurationLimit = 15;
    };

    boot.kernelPackages = pkgs.linuxPackages_latest;

    nix.settings.experimental-features = [ "nix-command" "flakes" ];

    networking.hostName = "archmagos";
    networking.networkmanager.enable = true;
    networking.wireless.enable = true;

    hardware.bluetooth.enable = true;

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

    # ================ #
    # === HARDWARE === #
    # ================ #

    # powerManagement.cpuFreqGovernor = "performance";

    hardware.graphics.enable = true;

    # Nvidia GPU settings
    hardware.nvidia = {
      open = true;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.latest;
    };

    services.xserver.videoDrivers = [ "nvidia" ];

    services.llama-cpp = {
      package = pkgs.llama-cpp-vulkan;
      # Leave room for the desktop on the same GPU (MiB).
      settings.fit-target = 4096;
    };

    systemd.services.llama-cpp = {
      # Keep VRAM free until the server is started manually.
      wantedBy = lib.mkForce [];
      environment.XDG_CACHE_HOME = "/var/cache/llama-cpp";
      serviceConfig = {
        CPUQuota = "800%";
        MemoryHigh = "20G";
        MemoryMax = "24G";
        MemorySwapMax = "1G";
      };
    };

    # ===================== #
    # === USER SETTINGS === #
    # ===================== #

    users.users.sljusard = {
      isNormalUser = true;
      description = "Denis Slyusar";
      extraGroups = [ "input" "networkmanager" "wheel" "gamemode" "podman" "scanner" "lp" "libvirtd" ];
      packages = with pkgs; [
        vlc
        obs-studio
        telegram-desktop
        gimp
        # obsidian
        vesktop
        onlyoffice-desktopeditors
        cliamp
        anki-bin
        digikam
        element-desktop
        jellyfin-desktop
        feishin
        inkscape
        zettlr
        qbittorrent
        winbox
        filezilla
        inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
        inputs.dvr-patched.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };

    # ========================== #
    # === MODULES & PACKAGES === #
    # ========================== #
    
    nixpkgs.config.allowUnfree = true;

    imports = with self.nixosModules; [
      gaming
      audio
      podman
      desktop
      keyboard
      locale
      ssh-server # Depends on archmagosSSH
      ssh-client
      passwords
      ai
      local-ai
      music-toolkit
      org-backup
      syncthing
      tailscale
      wireguard

      # Host-specific modules
      archmagosSSH
      archmagosHardware # Always keep this one!

      inputs.lanzaboote.nixosModules.lanzaboote # Secure Boot
    ];

    environment.systemPackages = with pkgs; [
      selfpkgs.myEmacs # Declared in emacs.nix
      exfat
      warehouse
      darktable
      udiskie
      tree-sitter
      gcc
      sqlite
      wl-clipboard
      dmidecode
      fontconfig
      calibre
      kdePackages.okular
      halloy
      imv
      qview
      mpv
      waypipe
      baobab
      sbctl # Secure Boot key management
    ];

    fonts.packages = [
      pkgs.monocraft
      pkgs.corefonts
    ]
    ++ builtins.filter lib.attrsets.isDerivation (builtins.attrValues pkgs.nerd-fonts);

    fonts.fontDir.enable = true;

    programs.amnezia-vpn.enable = true;
    programs.throne = {
      enable = true;
      tunMode.enable = true;
    };

    programs.git.enable = true;
    programs.git.package = selfpkgs.myGit; # Declared in git.nix

    # ========================= #
    # === FILESYSTEM MOUNTS === #
    # ========================= #

    # NAS mount
    boot.supportedFilesystems = [ "nfs" ];
    services.rpcbind.enable = true;

    fileSystems."/mnt/warehouse" = {
      device = "192.168.88.60:/nfs/warehouse";
      fsType = "nfs";
      options = [ "x-systemd.automount" "noauto" "x-systemd.idle-timeout=60" ];
    };

    # ====================== #
    # === SHELL SETTINGS === #
    # ====================== #

    programs.fish.shellAliases = {
      winboot = "sudo bootctl set-oneshot auto-windows && reboot"; # Reboot into Windows
      rebuild = "sudo nixos-rebuild switch --flake /home/sljusard/nixconf#archmagos -L";
      sysconf = "vim /home/sljusard/nixconf/modules/hosts/archmagos/configuration.nix"; # Edit host-specific configuration
      niri-displayfix = "niri msg output DP-4 mode 2560x1440@179.999"; # Enable 180 Hz mode for the monitor
    };

    # ===================== #
    # === TIME & LOCALE === #
    # ===================== #

    time.timeZone = "Asia/Yekaterinburg";

    # ================== #
    # === NETWORKING === #
    # ================== #

    networking.wireguard.interfaces.wg0 = {
      ips = [ "10.77.0.2/32" ];
      generatePrivateKeyFile = false;
      peers = [
        {
          name = "ecoserver";
          publicKey = "UpDYXryRTWruJ570eMlOdI0yJCZvP78pXy569RUkkWg=";
          endpoint = "192.168.88.63:43950";
          allowedIPs = [ "10.77.0.1/32" ];
        }
      ];
    };

    networking.firewall.enable = true;
    networking.firewall.allowedTCPPorts = [
      11345 # qBittorrent
    ];

    # ====================== #
    # === OTHER SETTINGS === #
    # ====================== #

    services.udisks2.enable = true;

    services.printing.enable = false;
    hardware.sane.enable = false;
    services.avahi.enable = false;
    services.avahi.nssmdns4 = false;

    # Allow Git to push from mounted NAS
    # environment.etc."gitconfig".text = ''
    #   [safe]
    #     directory = /mnt/nas/games/installers
    # '';

    programs.labwc.enable = false;

    services.flatpak.enable = true;
    services.lact.enable = true;

    programs.thunderbird.enable = true;
    services.protonmail-bridge.enable = true;

    xdg.mime.defaultApplications = {
      "application/pdf" = "okularApplication_pdf.desktop";
    } // lib.genAttrs [
      "image/png"
      "image/jpeg"
      "image/gif"
      "image/webp"
      "image/bmp"
      "image/tiff"
      "image/svg+xml"
      "image/avif"
      "image/heif"
      "image/heic"
      "image/jxl"
      "image/x-icon"
      "image/vnd.microsoft.icon"
    ] (_: "com.interversehq.qView.desktop");

    system.stateVersion = "26.05"; # Do not touch!
  };
}
