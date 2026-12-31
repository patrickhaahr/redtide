self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.redtide;
  optional =
    type: description:
    lib.mkOption {
      type = lib.types.nullOr type;
      default = null;
      inherit description;
    };
  settings = lib.filterAttrs (_: value: value != null) {
    inherit (cfg) mode autoplay;
    server_url = cfg.serverUrl;
    media_directories = cfg.mediaDirectories;
    auto_posters = cfg.autoPosters;
    subtitle_language = cfg.subtitles.language;
    subtitle_size = cfg.subtitles.size;
  };
in
{
  options.programs.redtide = {
    enable = lib.mkEnableOption "Redtide desktop player";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.redtide;
      defaultText = lib.literalExpression "self.packages.${pkgs.stdenv.hostPlatform.system}.redtide";
      description = "Redtide desktop package.";
    };
    mode = optional (lib.types.enum [
      "standalone"
      "server"
    ]) "Pin the desktop source. Null remembers the in-app choice.";
    serverUrl = optional (lib.types.addCheck lib.types.str (
      url:
      let
        label = "([a-z0-9-]{0,61}[a-z0-9])?";
        dns = "([a-z0-9]${label}[.])+[a-z]${label}";
        origin = builtins.match "(https://${dns}|http://127[.]0[.]0[.]1)(:([1-9][0-9]{0,4}))?" url;
        port = lib.last origin;
      in
      origin != null && (port == null || lib.toInt port <= 65535)
    )) "HTTPS server origin or HTTP loopback origin.";
    mediaDirectories = optional (lib.types.addCheck
      (lib.types.nonEmptyListOf (
        lib.types.pathWith {
          absolute = true;
          inStore = false;
        }
      ))
      (
        roots:
        lib.all (
          root:
          root != "/"
          && !(lib.elem ".." (lib.splitString "/" root))
          && lib.count (other: lib.hasPrefix "${other}/" "${root}/") roots == 1
        ) roots
      )
    ) "Ordered standalone media directories. Null allows folder edits in the app.";
    autoPosters = optional lib.types.bool "Enable online metadata lookup for local media.";
    autoplay = optional lib.types.bool "Play the next local episode automatically.";
    subtitles = {
      language = optional lib.types.str "Preferred local subtitle language code, or - for off.";
      size = optional (lib.types.enum [
        75
        100
        130
        170
      ]) "Local subtitle size in percent.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    xdg.configFile."redtide/config.json" = lib.mkIf (settings != { }) {
      text = builtins.toJSON settings;
    };
  };
}
