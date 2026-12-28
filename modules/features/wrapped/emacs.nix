{ self, inputs, ... }: {

  flake.modules.wrapper.myEmacs = { pkgs, lib, ... }: {
    config = {
      package = pkgs.emacs-pgtk;

      env.FONTCONFIG_FILE = pkgs.writeText "emacs-fonts.conf" ''
        <fontconfig>
          <include>/etc/fonts/fonts.conf</include>
          <dir>${pkgs.maple-mono.NF}/share/fonts</dir>
          <dir>${pkgs.literata}/share/fonts</dir>
        </fontconfig>
      '';

      # natively-built extras (e.g. treesit grammars, vterm)
      emacsPackages = epkgs: [
        pkgs.symbola
      ];

      runtimePkgs = with pkgs; [
        # Doom core
        git
        ripgrep
        fd
        
        # Not exactly core, but needed
        curl
        python3
        openssh

        # :lang nix + (lsp +eglot)
        nixd
        nixfmt

        # :lang sh, :checkers syntax
        shellcheck
        shfmt
        bash-language-server

        # :lang markdown, org export
        pandoc

        # (org +roam) graph, (org +dragndrop) clipboard images
        graphviz
        wl-clipboard

        # sqlite CLI
        sqlite
      ];
    };
  };

  perSystem = { pkgs, ... }: {
    packages.myEmacs = inputs.wrapper-modules.wrappers.emacs.wrap {
      inherit pkgs;
      imports = [ self.modules.wrapper.myEmacs ];
    };
  };

}
