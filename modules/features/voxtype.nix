{ ... }: {
  flake.nixosModules.voxtype = { pkgs, ... }: let
    voxtype = pkgs.voxtype-vulkan;
    model = pkgs.fetchurl {
      url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo.bin";
      sha256 = "1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69";
    };
    configFile = (pkgs.formats.toml {}).generate "voxtype.toml" {
      hotkey.enabled = false;
      whisper = {
        model = "${model}";
        language = "en";
      };
      audio.feedback = {
        enabled = true;
        theme = "subtle";
      };
      output = {
        mode = "type";
        fallback_to_clipboard = true;
        auto_submit = false;
      };
    };
  in {
    environment.systemPackages = [ voxtype ];

    systemd.user.services.voxtype = {
      description = "Voxtype voice dictation";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      path = with pkgs; [ wtype wl-clipboard libnotify ];
      serviceConfig = {
        ExecStart = "${voxtype}/bin/voxtype --config ${configFile} daemon";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };
  };
}
