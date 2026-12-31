{ ... }: {

  flake.nixosModules.local-ai = { pkgs, ... }: {
    services.llama-cpp = {
      enable = true;
      settings = {
        host = "127.0.0.1";
        port = 13300;
        models-max = 1;
        ctx-size = 16384;
        parallel = 1;
        jinja = true;

        models-preset = (pkgs.formats.ini {}).generate "models-preset.ini" {
          fast = {
            hf-repo = "unsloth/Qwen3.5-9B-GGUF";
            hf-file = "Qwen3.5-9B-Q6_K.gguf";
          };

          balanced = {
            hf-repo = "unsloth/Qwen3.6-35B-A3B-GGUF";
            hf-file = "Qwen3.6-35B-A3B-UD-Q4_K_M.gguf";
          };

          powerful = {
            hf-repo = "unsloth/Qwen3.6-27B-GGUF";
            hf-file = "Qwen3.6-27B-Q4_K_M.gguf";
          };
        };
      };
    };
  };

}
