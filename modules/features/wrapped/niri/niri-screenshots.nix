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
        file="$dir/$(date +%Y%m%d%H%M%S%N)-screenshot.png"

        niri msg action screenshot-screen --path "$file"

        # Niri can return before the PNG is complete.
        for _ in {1..100}; do
          if [[ -s "$file" ]] && pngcheck -q "$file" >/dev/null 2>&1; then
            exec satty --filename "$file" --output-filename "$file" --copy-command wl-copy --early-exit \
              --fullscreen current-screen --no-window-decoration --initial-tool crop
          fi
          sleep 0.02
        done

        echo "Screenshot capture timed out: $file" >&2
        exit 1
      '';
    };
  };
}
