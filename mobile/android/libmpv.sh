set -eu

target=$1
assets=$target/../../assets/libmpv
cache=out/downloads
mkdir -p "$target" "$assets" "$cache"

fetch() {
    local path="$cache/${1##*/}"
    if ! echo "$2  $path" | sha256sum --check --status 2>/dev/null; then
        curl --fail --silent --show-error --location --retry 2 --proto '=https' "$1" -o "$path.part"
        echo "$2  $path.part" | sha256sum --check
        mv "$path.part" "$path"
    fi
}

tag=20260906162952
build=libmpv-0.41.0-android-arm64-lgpl-$tag
fetch "https://github.com/jason-yau/mpv-prebuilt/releases/download/$tag/$build.tar.gz" \
    6a3bbe267fce5893babaf39a03346cabd4e3bc2a57c5c1a402f879bf774b6993
tar -xzf "$cache/$build.tar.gz" -C "$target" --strip-components=2 "$build/lib/libmpv.so"
tar -xzf "$cache/$build.tar.gz" -C "$assets" --strip-components=1 "$build/licenses" "$build/manifest.txt"

ffmpeg=https://raw.githubusercontent.com/FFmpeg/FFmpeg/n9.0.1
fetch "$ffmpeg/COPYING.LGPLv3" da7eabb7bafdf7d3ae5e9f223aa5bdc1eece45ac569dc21b3b037520b4464768
fetch "$ffmpeg/COPYING.GPLv3" 8ceb4b9ee5adedde47b31e975c1d90c73ad27b6b165a1dcd80c7c545eb65b903
install -m 644 "$cache/COPYING.LGPLv3" "$cache/COPYING.GPLv3" mobile/android/NOTICE "$assets/"
