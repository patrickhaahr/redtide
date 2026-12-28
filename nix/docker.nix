{ dockerTools, redtide }:
dockerTools.buildLayeredImage {
  name = "redtide";
  tag = "local";
  config = {
    Entrypoint = [ "${redtide}/bin/redtide-server" ];
    User = "1000:1000";
    WorkingDir = "/data";
  };
}
