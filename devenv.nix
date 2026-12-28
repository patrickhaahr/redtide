{ pkgs, lib, ... }:

let
  version = "0.0.25";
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
      sha256 = "0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84";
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
  source = pkgs.fetchgit {
    url = "https://github.com/anomalyco/blood.git";
    tag = "v${version}";
    leaveDotGit = true;
    fetchSubmodules = false;
    postFetch = ''git -C "$out" tag v${version}'';
    hash = "sha256-h151fka/jyitEyWJudoCHjIniVIhhVc+37iKwCvx6jU=";
  };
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
  webLinker = pkgs.writeShellScript "blood-web-link" ''
    set -eu
    emcc "$2" -O1 -msimd128 -sMALLOC=none -sINITIAL_MEMORY=128MB -sSTACK_SIZE=1MB \
      -sENVIRONMENT=web -sFILESYSTEM=0 -sDYNAMIC_EXECUTION=0 -sSINGLE_FILE \
      -sSINGLE_FILE_BINARY_ENCODE=0 -sEXPORTED_RUNTIME_METHODS=HEAPU8,stringToUTF8 \
      -lembind.js -lemval.js -o "$4.js"
    mv "$4.js" "$4"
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
    REDTIDE_WEB_LINKER = "${webLinker}";
    BLOOD_WASM_LD = "${pkgs.llvmPackages_22.lld}/bin/wasm-ld";
  };
}
