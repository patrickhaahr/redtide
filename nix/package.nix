{
  lib,
  tools,
  stdenvNoCC,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  ffmpeg,
}:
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
    mkdir -p "$HOME"
    just check
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 -t "$out/bin" out/redtide out/redtide-server
    install -Dm644 -t "$out/share/redtide/web" out/web/*
    install -Dm644 client/web/icon.svg "$out/share/icons/hicolor/scalable/apps/redtide.svg"
    wrapProgram "$out/bin/redtide-server" \
      --prefix PATH : ${lib.makeBinPath [ ffmpeg ]} \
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
