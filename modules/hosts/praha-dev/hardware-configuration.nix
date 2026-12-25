{ self, inputs, ... }: {

  flake.nixosModules.prahadevHardware = { config, lib, pkgs, modulesPath, ... }: {
  imports = [ ];
  
  networking.hostId = "007f0200";
  boot.initrd.availableKernelModules = [ "megaraid_sas" "xhci_pci" "ahci" ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];

  # Do not declare "/": the VPS host mounts it, and activation would try to remount it as ZFS.
  # fileSystems."/" =
  #   { device = "tank/ct/29992";
  #     fsType = "zfs";
  #   };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";  
  };

}
