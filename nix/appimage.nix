{
  redtide,
  runCommand,
  fetchurl,
  writeText,
  writeScript,
  binutils,
  patchelf,
  squashfsTools,
  glibc,
  mesa,
  ffmpeg,
  curl,
  cacert,
  dejavu_fonts,
  fontconfig,
  xkeyboard_config,
  libx11,
  libdrm,
}:
let
  runtime = fetchurl {
    url = "https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64";
    hash = "sha256-L8qLRDySUQ8Ug6iD9gBhrQm0a5eLJjHIB82HOkfsJg0=";
  };

  fontsConf = writeText "fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <dir prefix="relative">../fonts</dir>
      <dir>/usr/share/fonts</dir>
      <dir>/usr/local/share/fonts</dir>
      <dir>/run/current-system/sw/share/X11/fonts</dir>
      <dir prefix="xdg">fonts</dir>
      <dir>~/.fonts</dir>
      <cachedir prefix="xdg">fontconfig</cachedir>
      <include ignore_missing="yes">conf.d</include>
    </fontconfig>
  '';

  appRun = writeScript "AppRun" ''
    #!/bin/sh
    here=$(cd "''${0%/*}" && pwd) || exit 1
    libraries=$here/lib
    drivers=
    for name in radeon intel intel_hasvk nouveau virtio lvp; do
      drivers=$drivers''${drivers:+:}$here/share/vulkan/icd.d/$name.json
    done
    for icd in /usr/share/vulkan/icd.d/nvidia_icd*.json /etc/vulkan/icd.d/nvidia_icd*.json \
      /run/opengl-driver/share/vulkan/icd.d/nvidia_icd*x86_64.json; do
      [ -r "$icd" ] || continue
      drivers=$icd:$drivers
      libraries=$libraries:/usr/lib/x86_64-linux-gnu:/usr/lib64:/usr/lib:/run/opengl-driver/lib
      break
    done
    export VK_DRIVER_FILES="''${VK_DRIVER_FILES-$drivers}"
    export PATH="$here/libexec:$PATH"
    export CURL_CA_BUNDLE="''${CURL_CA_BUNDLE-$here/share/ca-bundle.crt}"
    export FONTCONFIG_FILE="''${FONTCONFIG_FILE-$here/share/fontconfig/fonts.conf}"
    export XKB_CONFIG_ROOT="''${XKB_CONFIG_ROOT-$here/share/xkb}"
    export XLOCALEDIR="''${XLOCALEDIR-$here/share/X11/locale}"
    export AMDGPU_ASIC_ID_TABLE_PATHS="$here/share/libdrm"
    export GCONV_PATH="$here/lib/gconv"
    exec "$here/lib/ld-linux-x86-64.so.2" --library-path "$libraries" --argv0 redtide "$here/bin/redtide" "$@"
  '';

  tool = writeScript "tool" ''
    #!/bin/sh
    here=''${0%/*}/..
    exec "$here/lib/ld-linux-x86-64.so.2" --library-path "$here/lib" --argv0 "''${0##*/}" "$here/bin/''${0##*/}" "$@"
  '';
in
runCommand "Redtide-x86_64.AppImage"
  {
    nativeBuildInputs = [
      binutils
      patchelf
      squashfsTools
    ];
  }
  ''
    app=$PWD/AppDir
    mkdir -p "$app"/{bin,lib,libexec} "$app"/share/{fonts,fontconfig/conf.d,vulkan/icd.d,redtide/web,licenses}

    cp ${redtide}/bin/.redtide-wrapped "$app/bin/redtide"
    cp -L ${ffmpeg.bin}/bin/{ffmpeg,ffprobe} ${curl.bin}/bin/curl "$app/bin/"
    for name in ffmpeg ffprobe curl; do install -m755 ${tool} "$app/libexec/$name"; done
    for name in radeon intel intel_hasvk nouveau virtio lvp; do
      install -m755 ${mesa}/lib/libvulkan_$name.so "$app/lib/"
      cat >"$app/share/vulkan/icd.d/$name.json" <<JSON
    {"file_format_version":"1.0.1","ICD":{"library_path":"../../../lib/libvulkan_$name.so","api_version":"1.4.0"}}
    JSON
    done

    for object in "$app"/bin/* ${mesa}/lib/libvulkan_{radeon,intel,intel_hasvk,nouveau,virtio,lvp}.so; do
      ${glibc}/lib/ld-linux-x86-64.so.2 --list "$object" >resolved
      if grep 'not found' resolved; then exit 1; fi
      awk '$2 == "=>" && $3 ~ /^\// { print $1, $3 } $1 ~ /^\/nix/ && $2 != "=>" { print $1, $1 }' resolved
    done | while read -r soname path; do echo "''${soname##*/} $(readlink -f "$path")"; done | sort -u >libraries
    while read -r soname path; do
      if [ ! -e "$app/lib/$soname" ]; then
        cp "$path" "$app/lib/$soname"
        continue
      fi
      nm -D --defined-only "$path" | cut -d' ' -f3 | sort >exports.candidate
      nm -D --defined-only "$app/lib/$soname" | cut -d' ' -f3 | sort >exports.bundled
      if ! cmp exports.candidate exports.bundled; then
        echo "Incompatible builds share the library name $soname" >&2
        exit 1
      fi
    done <libraries
    cp -rL ${glibc}/lib/gconv "$app/lib/gconv"
    chmod -R u+w "$app"

    for object in "$app"/bin/* "$app"/lib/*.so*; do
      case "''${object##*/}" in ld-linux-x86-64.so.2 | libc.so.6) continue ;; esac
      case "$object" in "$app"/bin/*) origin='$ORIGIN/../lib' ;; *) origin='$ORIGIN' ;; esac
      patchelf --set-rpath "$origin" "$object"
      for needed in $(patchelf --print-needed "$object" | grep / || true); do
        patchelf --replace-needed "$needed" "''${needed##*/}" "$object"
      done
    done
    for object in "$app"/bin/* "$app"/lib/libvulkan_*.so; do
      "$app/lib/ld-linux-x86-64.so.2" --library-path "$app/lib" --list "$object" >resolved
      if grep -E 'not found|=> /nix/store|^[[:space:]]*/nix/store[^ ]* \(' resolved; then
        echo "$object resolves libraries outside the AppImage" >&2
        exit 1
      fi
    done

    cp ${redtide}/share/redtide/web/icon-192.png "$app/share/redtide/web/"
    cp -L ${cacert}/etc/ssl/certs/ca-bundle.crt "$app/share/"
    cp -rL ${xkeyboard_config}/share/X11/xkb "$app/share/xkb"
    mkdir "$app"/share/{X11,libdrm}
    cp -rL ${libx11}/share/X11/locale "$app/share/X11/"
    cp -L ${libdrm}/share/libdrm/amdgpu.ids "$app/share/libdrm/"
    cp ${dejavu_fonts}/share/fonts/truetype/DejaVuSans{,-Bold,Mono}.ttf "$app/share/fonts/"
    cp -L ${fontconfig.out}/etc/fonts/conf.d/*.conf "$app/share/fontconfig/conf.d/"
    cp ${fontsConf} "$app/share/fontconfig/fonts.conf"
    cp -r --no-preserve=mode ${redtide}/share/licenses/redtide "$app/share/licenses/"
    install -m644 ${../LICENSE} "$app/share/licenses/redtide/LICENSE"
    { cut -d' ' -f2 libraries; printf '%s\n' ${mesa} ${ffmpeg.bin} ${curl.bin} ${dejavu_fonts} ${xkeyboard_config}; } |
      sed -E 's|^/nix/store/[a-z0-9]+-([^/]+).*|\1|' | sort -u >"$app/share/licenses/COMPONENTS"

    install -m755 ${appRun} "$app/AppRun"
    cp ${redtide}/share/applications/redtide.desktop "$app/"
    cp ${redtide}/share/icons/hicolor/512x512/apps/redtide.png "$app/redtide.png"
    ln -s redtide.png "$app/.DirIcon"

    mksquashfs "$app" squashfs -root-owned -noappend -no-xattrs -comp zstd -Xcompression-level 19 -b 1M -quiet -no-progress
    cat ${runtime} squashfs >"$out"
    chmod +x "$out"
  ''
