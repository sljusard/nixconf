{ self, inputs, ... }: {

  flake.nixosModules.org-backup = { pkgs, config, ... }: let
      selfpkgs = self.packages."${pkgs.stdenv.hostPlatform.system}";
  in {
    # User service runs inside the session of whichever user is logged in, so $HOME is theirs.
    systemd.user.services."org-backup" = {
      description = "Auto-commit and push all changes in org Git repo";
      path = [ selfpkgs.myGit config.programs.ssh.package ]; # myGit declared in git.nix, carries baked-in identity
      unitConfig.ConditionPathExists = "%h/org/.git"; # skip for users without the repo
      script = ''
        set -eu
        repo="$HOME/org"
        export GIT_SSH_COMMAND="ssh -i $HOME/.ssh/deploy-key-org-files -o IdentitiesOnly=yes"
        if [ -n "$(git -C "$repo" status --porcelain)" ]; then
          git -C "$repo" add -A
          git -C "$repo" commit -m "auto: backup at $(date -u +%Y-%m-%dT%H:%M:%SZ) from ${config.networking.hostName}"
        fi
        git -C "$repo" push
      '';
      serviceConfig.Type = "oneshot";
    };

    systemd.user.timers."org-backup" = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnStartupSec = "2h";
        OnUnitActiveSec = "2h";
        Unit = "org-backup.service";
      };
    };
  };

}
