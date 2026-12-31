{ self, inputs, ... }: {

  flake.nixosModules.ecoserverSSH = { pkgs, lib, ... }: {
    services.openssh.settings.AllowUsers = [ "sljusard" ];
    users.users."sljusard".openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBM2rF0pyN4Lhi0H5NlmzZbcSLfVjA0OTECJ09Cs2SAJ cypher@noosphere"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBnGmH1a6uqbhlToNGW/tCt1nVoWEQWxpQZB6gft4vXM u0_a230"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMP3ty1WoP5oYpthlZJjVYeMj55ijXn/+Wf+vf5XTqOi sljusard@archmagos"
    ];

    programs.ssh = {
      hosts = {
        praha-dev = {
          order = 400;
          Hostname = "37.205.15.215";
          Port = 4572;
          User = "sljusard";
          SetEnv = "TERM=xterm-256color";
        };

        hetzner-box-1 = {
          order = 500;
          Hostname = "u645105.your-storagebox.de";
          Port = 23;
          User = "u645105";
          ProxyJump = "praha-dev";
        };
      };
    };

  };

}
