{ self, inputs, ... }: {
  
  flake.nixosModules.prahadevConfiguration = { pkgs, lib, ... }: let
    selfpkgs = self.packages."${pkgs.stdenv.hostPlatform.system}";
  in {
    imports = with self.nixosModules; [
      locale
      ssh-server # Depends on prahadevSSH
      ssh-client
      podman
      firefox-quadlet
      docker
      git

      # Host specific modules
      inputs.vpsadminos.nixosModules.containerUnstable
      prahadevSSH
      prahadevHardware
    ];

    boot.loader.systemd-boot.enable = false;
    boot.isContainer = true;
    boot.loader.efi.canTouchEfiVariables = true;

    nix.settings.experimental-features = [ "nix-command" "flakes" ];
  
    # Automatic upgrading
    system.autoUpgrade.enable = false;
    system.autoUpgrade.dates = "weekly";

    # Automatic cleanup
    nix.gc.automatic = true;
    nix.gc.dates = "daily";
    nix.gc.options = "--delete-older-than 7d";
    nix.settings.auto-optimise-store = true;

    networking.hostName = "praha-dev";

    networking.networkmanager.enable = true;
    # The VPS has no wireless device or /dev/rfkill.
    systemd.services.wpa_supplicant.enable = false;

    time.timeZone = "Europe/Netherlands";
    services.ntp.enable = true;

    services.xserver.enable = true;

    services.xserver.xkb = {
      layout = "us,us,ru";
      variant = ",colemak,";
      options = "
        grp:alt_shift_toggle,
      	compose:rctrl
      ";
    };

    services.printing.enable = false;

    services.pulseaudio.enable = false;
    security.rtkit.enable = true;

    services.pipewire = {
      enable = false;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    users.users.sljusard = {
      isNormalUser = true;
      description = "Denis Sliusar";
      extraGroups = [ "networkmanager" "wheel" ];
      packages = with pkgs; [
        claude-code
      ];
    };

    nixpkgs.config.allowUnfree = true;

    environment.systemPackages = with pkgs; [
      openssl
      jq
      gawk
    ];


    # ====================== #
    # === SHELL SETTINGS === #
    # ====================== #

    programs.git.enable = true;
    programs.git.package = selfpkgs.myGit;

    programs.fish.enable = true;
    programs.fish.package = selfpkgs.myEnvironment;

    programs.fish.shellAliases = {
      rebuild = "sudo nixos-rebuild switch --flake /home/sljusard/nixconf#praha-dev -L";
      sysconf = "vim /home/sljusard/nixconf/modules/hosts/vpsfree.cz/configuration.nix"; # Edit host-specific configuration
    };

    # ================== #
    # === NETWORKING === #
    # ================== #
    
    services.caddy.enable = true;

    services.caddy.virtualHosts."cdn01.sljusard.com".extraConfig = ''
      # Panel
      # handle /bkLk5yLje293gufOSj/* {
      #   reverse_proxy 127.0.0.1:2100
      # }

      # Subscription
      handle /api/* {
        reverse_proxy 127.0.0.1:2096
      }
    '';

    services.caddy.virtualHosts."aigw.sljusard.com".extraConfig = ''
      reverse_proxy 127.0.0.1:4441
    '';

    networking.firewall.enable = true;
    networking.firewall.allowedTCPPorts = [ 80 443 8080 ];
    networking.firewall.allowedUDPPorts = [ 59775 ];
    
    networking.hosts = {
      "127.0.0.1" = [ 
      ];
    };

    system.stateVersion = "26.11";
  };
}
