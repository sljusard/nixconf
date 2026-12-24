{ self, inputs, ... }: {

  flake.modules.wrapper.myOpencode = { pkgs, lib, config, ... }: let
    theme = ./opencode/claude-transparent.json;
  in {
    config = {
      envDefault.OPENCODE_CLI_CONFIG_CONTENT = builtins.toJSON {
        theme = {
          name = "claude-transparent";
          mode = "dark";
        };
      };

      runShell = [ ''
        themes="''${XDG_CONFIG_HOME:-$HOME/.config}/opencode/themes"
        target="$themes/claude-transparent.json"
        if [ ! -e "$target" ] || { [ -L "$target" ] && [ ! "$target" -ef ${theme} ]; }; then
          ${pkgs.coreutils}/bin/mkdir -p "$themes"
          ${pkgs.coreutils}/bin/ln -sfnT ${theme} "$target"
        fi
      '' ];

      settings = {
        permission = {
          edit = "ask";
          bash = "ask";
        };
      };
    };
  };

  perSystem = { pkgs, ... }: {
    packages.myOpencode = inputs.wrapper-modules.wrappers.opencode.wrap {
      inherit pkgs;
      imports = [self.modules.wrapper.myOpencode];
    };
  };

}
