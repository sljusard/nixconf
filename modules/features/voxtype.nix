{ ... }: {
  flake.nixosModules.voxtype = { pkgs, ... }: let
    voxtype = pkgs.voxtype-vulkan;
    configFile = (pkgs.formats.toml {}).generate "voxtype.toml" {
      hotkey.enabled = false;
      whisper = {
        model = "large-v3";
        language = [ "en" "ru" ];
        translate = false;
        on_demand_loading = true;
        initial_prompt = ''
          NixOS, nixpkgs, Niri, Noctalia, Voxtype, OpenCode,
          LazyGit, systemd, PipeWire, Wayland, NVIDIA,
          Forgejo, Grafana, Prometheus, WireGuard,
          archmagos, lexmechanic, ecoserver.
        '';
      };
      audio.pause_media = true;
      audio.external_trigger_silence_timeout_secs = 4.0;
      audio.external_trigger_speech_threshold_dbfs = -30.0;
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
      path = with pkgs; [ curl wtype wl-clipboard libnotify ];
      serviceConfig = {
        ExecStartPre = "${voxtype}/bin/voxtype --config ${configFile} setup --download --quiet";
        TimeoutStartSec = "30min";
        ExecStart = "${voxtype}/bin/voxtype --config ${configFile} daemon";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };
  };
}
