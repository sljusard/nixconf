{ self, inputs, lib, ... }: {

  flake.modules.wrapper.myRofiConfig = { pkgs, config, ... }: {
    config = {
      "config.rasi".path = ./config.rasi;
 #     theme = "/home/sljusard/nixconf/modules/features/wrapped/rasi/squared-nord.rasi";
    };
  };

  perSystem = { pkgs, self', ... }: {
    packages.myRofi = inputs.wrapper-modules.wrappers.rofi.wrap {
      inherit pkgs;
      imports = [self.modules.wrapper.myRofiConfig];
    };
  };

}
