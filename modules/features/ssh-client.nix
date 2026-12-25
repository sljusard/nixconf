{ self, inputs, ... }: {

  flake.nixosModules.ssh-client = { pkgs, lib, ... }: {
    programs.ssh = {
      startAgent = true;
      agentTimeout = "4h";

      hosts."*" = {
        order = 1000;
        AddKeysToAgent = true;
      };
    };

    services.gnome.gcr-ssh-agent.enable = false;
  };

}
