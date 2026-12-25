{ self, inputs, ... }: {

  flake.modules.wrapper.myTmux = { pkgs, lib, config, ... }: {
    config = {
      terminal = "tmux-256color";
      configAfter = builtins.readFile ./tmux.conf;
    };
  };

  perSystem = { pkgs, ... }: {
    packages.myTmux = inputs.wrapper-modules.wrappers.tmux.wrap {
      inherit pkgs;
      imports = [self.modules.wrapper.myTmux];
    };
  };

}
