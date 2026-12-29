self:
{
  config,
  lib,
  pkgs,
  utils,
  ...
}:
let
  cfg = config.services.redtide;
  stateDir = "%h/.local/share/redtide";
in
{
  options.services.redtide = {
    enable = lib.mkEnableOption "the private Redtide media library";
    autoPosters = lib.mkOption {
      type = lib.types.nullOr lib.types.bool;
      default = null;
      example = true;
      description = "Automatically look up posters and metadata by title and year or IMDb ID. Null lets the administrator change the saved setting.";
    };
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.redtide;
      defaultText = lib.literalExpression "redtide.packages.\${pkgs.stdenv.hostPlatform.system}.redtide";
      description = "Redtide server, web player and desktop client.";
    };
    user = lib.mkOption {
      type = lib.types.strMatching "[a-zA-Z_][a-zA-Z0-9_-]*";
      description = "Local account that owns the library in ~/.local/share/redtide.";
    };
    allowSignups = lib.mkOption {
      type = lib.types.nullOr lib.types.bool;
      default = null;
      example = false;
      description = "Allow viewer registration. Null lets the administrator change the saved setting, initially enabled.";
    };
    mediaDirectories = lib.mkOption {
      type = lib.types.nonEmptyListOf (
        lib.types.pathWith {
          absolute = true;
          inStore = false;
        }
      );
      example = [ "/mnt/media" ];
      description = "Absolute paths to the read-only media directories, in priority order.";
    };
    port = lib.mkOption {
      type = lib.types.ints.between 1 65535;
      default = 8787;
      description = "HTTP port on the loopback interface.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];
    systemd.user.services.redtide = {
      description = "Redtide private media library";
      environment.REDTIDE_ALLOW_SIGNUPS =
        if cfg.allowSignups == null then "" else lib.boolToString cfg.allowSignups;
      environment.REDTIDE_AUTO_POSTERS = lib.mkIf (cfg.autoPosters != null) (lib.boolToString cfg.autoPosters);
      wantedBy = [ "default.target" ];
      unitConfig = {
        ConditionUser = cfg.user;
        ConditionPathExists = "${stateDir}/library.sqlite";
      };
      serviceConfig = {
        Type = "exec";
        WorkingDirectory = stateDir;
        ExecStart = utils.escapeSystemdExecArgs (
          [
            "${cfg.package}/bin/redtide-server"
            "serve"
            "library.sqlite"
          ]
          ++ cfg.mediaDirectories
          ++ [ cfg.port ]
        );
        Restart = "on-failure";
        RestartSec = "15s";
        UMask = "0077";
        LimitCORE = 0;
        NoNewPrivileges = true;
        RestrictSUIDSGID = true;
      };
    };
  };
}
