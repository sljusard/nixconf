{ self, inputs, ... }: {

  flake.modules.wrapper.myOpencode = { pkgs, lib, config, ... }: let
    theme = ./claude-transparent.json;
  in {
    config = {
      envDefault.OPENCODE_CLI_CONFIG_CONTENT = builtins.toJSON {
        theme = {
          name = "system";
          mode = "system";
        };
      };

      # Apply custom theme
      runShell = [ ''
        themes="''${XDG_CONFIG_HOME:-$HOME/.config}/opencode/themes"
        target="$themes/claude-transparent.json"
        if [ ! -e "$target" ] || { [ -L "$target" ] && [ ! "$target" -ef ${theme} ]; }; then
          ${pkgs.coreutils}/bin/mkdir -p "$themes"
          ${pkgs.coreutils}/bin/ln -sfnT ${theme} "$target"
        fi
      '' ];
      
      settings.agents."Claude Plan" = {
        color = "#93E2D8";
        mode = "primary";
        description = "Plan changes with interactive, grouped questions";
        system = builtins.readFile ./agents/claude-plan.md;
        permissions = [
          { action = "edit"; resource = "*"; effect = "deny"; }
          { action = "shell"; resource = "*"; effect = "deny"; }
          { action = "subagent"; resource = "*"; effect = "deny"; }
        ];
      };

      # Per-action permissions
      settings.permissions = [
        { action = "edit"; resource = "*"; effect = "allow"; }
        { action = "shell"; resource = "*"; effect = "ask"; }
        { action = "shell"; resource = "journalctl *"; effect = "allow"; }
        { action = "shell"; resource = "ls *"; effect = "allow"; }
        { action = "shell"; resource = "git status *"; effect = "allow"; }
        { action = "shell"; resource = "git push *"; effect = "deny"; }
        { action = "shell"; resource = "git commit *"; effect = "deny"; }
        { action = "shell"; resource = "git diff *"; effect = "allow"; }
        { action = "shell"; resource = "nix eval *"; effect = "allow"; }
        { action = "shell"; resource = "nix build *"; effect = "allow"; }
        { action = "shell"; resource = "nix flake check *"; effect = "allow"; }
        { action = "external_directory"; resource = "*"; effect = "ask"; }
      ];
    };
  };

  perSystem = { pkgs, ... }: {
    packages.myOpencode = inputs.wrapper-modules.wrappers.opencode.wrap {
      inherit pkgs;
      imports = [self.modules.wrapper.myOpencode];
    };
  };

}
