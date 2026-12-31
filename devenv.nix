{ pkgs, lib, ... }:

let
  version = "0.0.28";
  wasmtime = pkgs.wasmtime.overrideAttrs {
    outputs = [ "out" ];
    cargoBuildFlags = [ "--package" "wasmtime-cli" ];
    postInstall = "";
  };
  fonts = pkgs.makeFontsConf {
    fontDirectories = [
      pkgs.dejavu_fonts
      pkgs.noto-fonts-cjk-sans
    ];
  };
  blood = pkgs.stdenvNoCC.mkDerivation {
    pname = "blood";
    inherit version;
    src = pkgs.fetchurl {
      url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-x86_64.tar.gz";
      sha256 = "6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b";
    };
    sourceRoot = ".";
    meta.platforms = [ "x86_64-linux" ];
    nativeBuildInputs = [ pkgs.autoPatchelfHook ];
    dontStrip = true;
    installPhase = ''
      mkdir -p "$out/bin" "$out/libexec/blood"
      cp -r blood blood-dev share std-store "$out/libexec/blood/"
      ln -s "$out/libexec/blood/blood" "$out/bin/blood"
    '';
  };
  upstream = pkgs.fetchgit {
    url = "https://github.com/anomalyco/blood.git";
    tag = "v${version}";
    leaveDotGit = true;
    fetchSubmodules = false;
    postFetch = ''git -C "$out" tag v${version}'';
    hash = "sha256-QCmYIP+xn94BVc9xEU7naNEfVIFPOfeNVVBajUGxex4=";
  };
  source = pkgs.runCommand "blood-source" { nativeBuildInputs = [ pkgs.git ]; } ''
    cp -r --no-preserve=mode ${upstream} "$out"
    cd "$out"
    git reset -q --hard
    git apply --index ${./client/desktop/side_buttons.patch}
    export GIT_{AUTHOR,COMMITTER}_{NAME,EMAIL}=redtide GIT_{AUTHOR,COMMITTER}_DATE=2000-01-01T00:00:00Z
    git commit -qm "Forward mouse side buttons"
    git tag -f v${version}
  '';
  libraries = with pkgs; [
    wgpu-native
    wayland
    libxkbcommon
    libxcb
    freetype
    harfbuzz
    fontconfig
    dbus
    mpv-unwrapped
    libsodium
  ];
  deps = pkgs.symlinkJoin {
    name = "redtide-libraries";
    paths = lib.unique (map lib.getDev libraries ++ map lib.getLib libraries);
    postBuild = ''
      install -m755 -T ${pkgs.wgpu-native}/lib/libwgpu_native.so "$out/lib/libwgpu_native.so"
      ${pkgs.patchelf}/bin/patchelf --add-rpath ${pkgs.vulkan-loader}/lib "$out/lib/libwgpu_native.so"
    '';
  };
  wrapper = pkgs.writeShellScript "blood-clang" ''
    case " $* " in
      *" wasm32-"*|*" --target=wasm32-"*) exec ${pkgs.llvmPackages_22.clang.cc}/bin/clang "$@" ;;
    esac
    headers="$(dirname "$0")/../include"
    exec ${lib.getExe pkgs.clang} -Wno-unused-command-line-argument \
      -DUI_LINUX_HAS_WGPU=1 -idirafter "$headers" \
      -isystem "$headers/harfbuzz" -isystem "$headers/dbus-1.0" \
      -L${deps}/lib -Wl,-rpath,${deps}/lib "$@"
  '';
  bloodClang = pkgs.runCommand "blood-clang" { } ''
    mkdir -p "$out/bin" "$out/lib"
    cp ${wrapper} "$out/bin/blood-clang"
    ln -s ${lib.getLib pkgs.clang.cc}/lib/clang "$out/lib/clang"
    cp -rL --no-preserve=mode ${deps}/include "$out/include"
    cp -rL --no-preserve=mode ${deps}/lib/dbus-1.0/include/dbus "$out/include/dbus-1.0/"
    cp -rL --no-preserve=mode ${lib.getDev pkgs.stdenv.cc.libc}/include/. "$out/include/"
  '';
  webLinker = pkgs.runCommand "blood-web-link" { } ''
    mkdir "$out"
    cp ${./client/web/link.sh} "$out/link.sh"
    cp ${./client/web/plain.ll} "$out/plain.ll"
    patchShebangs "$out/link.sh"
  '';
in
{
  packages = with pkgs; [
    blood
    clang
    llvmPackages_22.lld
    just
    curl
    ffmpeg
    mpv-unwrapped
    wasmtime
    git
    rsync
    sqlite
    nodejs
    emscripten
    esbuild
    jdk17_headless
    zip
  ];

  env = {
    REDTIDE_RUNTIME = pkgs.runCommand "redtide-runtime" { } ''
      mkdir -p "$out/bin"
      ln -s ${lib.getBin pkgs.ffmpeg}/bin/{ffmpeg,ffprobe} "$out/bin/"
      ln -s ${lib.getBin pkgs.curl}/bin/curl "$out/bin/"
      ln -s ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt "$out/ca-bundle.crt"
      ln -s ${lib.getBin pkgs.mpv-unwrapped}/bin/mpv "$out/bin/"
      ln -s ${wasmtime}/bin/wasmtime "$out/bin/"
      ln -s ${fonts} "$out/fonts.conf"
      ln -s ${deps}/lib "$out/lib"
    '';
    BLOOD_TOOLCHAIN = "local";
    BLOOD_SOURCE = "${source}";
    BLOOD_PKG_OFFICIAL_REPO = "${source}";
    BLOOD_CC = "${bloodClang}/bin/blood-clang";
    REDTIDE_WEB_LINKER = "${webLinker}/link.sh";
    BLOOD_WASM_LD = "${pkgs.llvmPackages_22.lld}/bin/wasm-ld";
  };
}
