set -euo pipefail

version=$(sed -n 's/^priv const VERSION: str = "\(.*\)"/\1/p' server/webos/webos.blood)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
grep -Fq "android:versionName=\"$version\"" mobile/android/AndroidManifest.xml
test -z "$(git status --porcelain)" || { echo "Build from a clean checkout" >&2; exit 1; }
tag=v$version
revision=$(git rev-parse HEAD)
just check
bash mobile/android/build.sh --release
bash deploy/appimage.sh
./out/redtide-server webos out/release "https://github.com/patrickhaahr/redtide/releases/download/$tag"
cp client/web/icon-192.png out/release/
cd out/release
sha256sum Redtide-arm64.apk Redtide-x86_64.AppImage webos.ipk webos.json icon-192.png Linux-sources.tsv > SHA256SUMS
printf '%s\n' "$revision" > revision
