{
  lib,
  tools,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
}:
let
  awslcHash = "eca8d3abe9fdde789e2a13c6585b7289cbd0a63378c9756216a3efc41cf80597";
  awslc = fetchurl {
    url = "https://anoma.ly/release/awslc/files/${awslcHash}/awslc-5.19.0-1-linux-x64.tar.gz";
    sha256 = awslcHash;
  };
in
stdenvNoCC.mkDerivation {
  pname = "redtide";
  version = "0-unstable";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../workspace.blood
      ../package.lock
      ../justfile
      ../client
      ../server
      ../shared
      ../plugins
    ];
  };

  nativeBuildInputs = tools.packages ++ [
    makeWrapper
    copyDesktopItems
  ];
  env = tools.env // {
    BLOOD_NO_VERDICT_CACHE = "1";
  };

  buildPhase = ''
    runHook preBuild
    export HOME="$TMPDIR/home"
    native="$HOME/.cache/blood/v1/pkgs/native/${awslcHash}"
    mkdir -p "$native"
    tar -xzf ${awslc} --strip-components=1 -C "$native"
    echo ${awslcHash} > "$native/.archive-sha256"
    just check
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 -t "$out/bin" out/redtide out/redtide-server
    install -Dm644 -t "$out/share/redtide/web" out/web/*
    install -Dm644 -t "$out/share/redtide/plugins" out/plugins/release-details.wasm
    install -Dm644 -t "$out/share/licenses/redtide" "$native"/licenses/{LICENSE,NOTICE}.aws-lc
    install -Dm644 client/web/icon-512.png "$out/share/icons/hicolor/512x512/apps/redtide.png"
    wrapProgram "$out/bin/redtide" \
      --prefix PATH : ${tools.env.REDTIDE_RUNTIME}/bin \
      --set-default CURL_CA_BUNDLE ${tools.env.REDTIDE_RUNTIME}/ca-bundle.crt \
      --set-default FONTCONFIG_FILE ${tools.env.REDTIDE_RUNTIME}/fonts.conf
    wrapProgram "$out/bin/redtide-server" \
      --prefix PATH : ${tools.env.REDTIDE_RUNTIME}/bin \
      --set-default CURL_CA_BUNDLE ${tools.env.REDTIDE_RUNTIME}/ca-bundle.crt \
      --set-default FONTCONFIG_FILE ${tools.env.REDTIDE_RUNTIME}/fonts.conf \
      --set REDTIDE_PLUGIN_ROOT "$out/share/redtide/plugins" \
      --set REDTIDE_WEB_ROOT "$out/share/redtide/web"
    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "redtide";
      desktopName = "Redtide";
      exec = "redtide";
      icon = "redtide";
      categories = [
        "AudioVideo"
        "Player"
      ];
    })
  ];

  meta = {
    description = "Private media server, web player and Linux desktop player";
    mainProgram = "redtide";
    platforms = [ "x86_64-linux" ];
  };
}
