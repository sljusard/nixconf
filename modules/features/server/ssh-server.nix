{ self, ... }: {

  flake.nixosModules.ssh-server = {
    imports = [ self.nixosModules.fail2ban ];

    services.openssh = {
      enable = true;
      ports = [ 4572 ];
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };
    };

    services.fail2ban.jails.sshd.settings.maxretry = 3;

    services.endlessh = {
      enable = true;
      port = 22;
      openFirewall = true;
    };
  };

}
