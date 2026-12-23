{ ... }: {

  # Core + DB run outside nixconf (docker, http://127.0.0.1:9120)
  # Onboarding key (komodo-periphery:komodo-periphery 0600): /var/lib/komodo-periphery/onboarding.key
  # create in Core UI (Settings → Onboarding keys), Server name = hostname
  flake.nixosModules.komodo = { config, ... }: let
    coreAddress = "http://127.0.0.1:9120";
  in {
    services.komodo-periphery = {
      enable = true;
      outbound = {
        inherit coreAddress;
        connectAs = config.networking.hostName;
        onboardingKeyFile = "/var/lib/komodo-periphery/onboarding.key";
      };
    };
  };

}
