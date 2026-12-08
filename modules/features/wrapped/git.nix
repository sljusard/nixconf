{ self, inputs, ... }: {

  flake.modules.wrapper.myGit = { pkgs, lib, config, ... }: {
    config = {
      settings = {
        user.name = "Denis Slyusar";
        user.email = "sljusarde@gmail.com";
        init.defaultBranch = "main";
      };
    };
  };

  perSystem = { pkgs, ... }: {
    packages.myGit = inputs.wrapper-modules.wrappers.git.wrap {
      inherit pkgs;
      imports = [self.modules.wrapper.myGit];
    };
  };

}
