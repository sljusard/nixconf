{ ... }: {
  perSystem = { pkgs, ... }: {
    packages.niri-screenshot-edit = pkgs.writeShellApplication {
      name = "niri-screenshot-edit";
      runtimeInputs = with pkgs; [
        niri
        satty
        wl-clipboard
        coreutils
        pngcheck
      ];
      text = ''
        dir="$HOME/Pictures/Screenshots"
        mkdir -p "$dir"
        output="$dir/$(date +%Y%m%d%H%M%S)-screenshot.png"
        tmp=$(mktemp -d --tmpdir="$XDG_RUNTIME_DIR" niri-screenshot.XXXXXXXX)
        trap 'rm -rf -- "$tmp"' EXIT
        file="$tmp/capture.png"

        niri msg action screenshot-screen --path "$file"

        # Niri can return before the PNG is complete.
        for _ in {1..100}; do
          if [[ -s "$file" ]] && pngcheck -q "$file" >/dev/null 2>&1; then
            satty --filename "$file" --output-filename "$output" --copy-command wl-copy --early-exit \
              --fullscreen current-screen --no-window-decoration --initial-tool crop
            if [[ "$output" -nt "$file" ]]; then
              wl-copy --type image/png < "$output"
            fi
            exit 0
          fi
          sleep 0.02
        done

        echo "Screenshot capture timed out: $file" >&2
        exit 1
      '';
    };
  };
}
