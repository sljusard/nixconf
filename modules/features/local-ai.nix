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
          fast.model = toString (pkgs.fetchurl {
            url = "https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/resolve/3885219b6810b007914f3a7950a8d1b469d598a5/Qwen3.5-9B-Q6_K.gguf";
            sha256 = "91898433cf5ce0a8f45516a4cc3e9343b6e01d052d01f684309098c66a326c59";
          });

          balanced.model = toString (pkgs.fetchurl {
            url = "https://huggingface.co/unsloth/Qwen3.6-35B-A3B-GGUF/resolve/a483e9e6cbd595906af30beda3187c2663a1118c/Qwen3.6-35B-A3B-UD-Q4_K_M.gguf";
            sha256 = "ac0e2c1189e055faa36eff361580e79c5bd6f8e76bffb4ce547f167d53e31a61";
          });

          powerful.model = toString (pkgs.fetchurl {
            url = "https://huggingface.co/unsloth/Qwen3.6-27B-GGUF/resolve/82d411acf4a06cfb8d9b073a5211bf410bfc29bf/Qwen3.6-27B-Q4_K_M.gguf";
            sha256 = "5ed60d0af4650a854b1755bd392f9aef4872643dc25a254bc68043fa638392a0";
          });
        };
      };
    };
  };

}
