{ ... }: {
  flake.nixosModules.restic-backup = { config, lib, ... }: let
    host = config.networking.hostName;
    home = config.backups.resticHome;
    address = "rest:http://10.77.0.1:3040";
  in {
    key = "nixconf#nixosModules.restic-backup";

    options.backups.resticHome = lib.mkOption {
      type = lib.types.path;
      default = config.users.users.sljusard.home;
      description = "Directory containing the default Restic environment files.";
    };

    # Custom options for ease of making restic jobs in modules
    # Each job defaults to a private repository named <hostname>-<job> with a matching REST username.
    options.backups.restic = lib.mkOption {
      default = {};
      type = lib.types.attrsOf (lib.types.submodule ({ name, config, ... }: {
        options = {
          paths = lib.mkOption {
            type = lib.types.nonEmptyListOf lib.types.str;
          };
          repositoryName = lib.mkOption {
            type = lib.types.strMatching "[a-zA-Z0-9][a-zA-Z0-9._-]*";
            default = "${host}-${name}";
            description = "Repository name and matching private REST server username.";
          };
          environmentFile = lib.mkOption {
            type = lib.types.path;
            default = "${home}/${config.repositoryName}-backup.env";
          };
          schedule = lib.mkOption {
            type = lib.types.str;
            default = "*-*-* 04:00:00";
          };
        };
      }));
    };

    config.services.restic.backups = lib.mapAttrs (_: job: {
      inherit (job) paths environmentFile;
      repository = "${address}/${job.repositoryName}/";
      initialize = true;
      timerConfig = {
        OnCalendar = job.schedule;
        Persistent = true;
      };
    }) config.backups.restic;
  };
}
