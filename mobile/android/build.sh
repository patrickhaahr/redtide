set -euo pipefail

ui="$BLOOD_SOURCE/pkg/ui"
build=out/android
tools="$ANDROID_HOME/build-tools/37.0.0"
libc="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/aarch64-linux-android/30/libc.so"
origin=http://127.0.0.1:8787
if [[ ${1:-} == --emulator ]]; then
    apk=../redtide-emulator.apk
else
    origin=${REDTIDE_ORIGIN:-$origin}
    apk=../redtide.apk
fi
if ! [[ "$origin" =~ ^(https://[a-zA-Z0-9.-]+|http://127\.0\.0\.1)(:([1-9][0-9]{0,4}))?$ ]] ||
    (( ${BASH_REMATCH[3]:-0} > 65535 )); then
    echo "Expected REDTIDE_ORIGIN to be an HTTPS origin or loopback URL." >&2
    exit 1
fi

rm -rf "$build"/{android,keyboard,app,shared,transport,res,playback,mpv,art,assets}
mkdir -p "$build"/{android/android,android/mac,android/libs,assets,res/mipmap-xxxhdpi}
cp mobile/android/{workspace.blood,package.lock,AndroidManifest.xml} "$build/"
cp mobile/android/app/*.blood "$build/android/"
printf 'namespace android\nconst ORIGIN: str = "%s"\nconst LOGO: str = "%s"\n' \
    "$origin" "$(base64 -w0 client/web/icon-192.png)" > "$build/android/origin.blood"
cp -r client/{app,transport,art,mpv,playback} mobile/android/{res,keyboard} shared "$build/"
cp -r --no-preserve=mode "$ui"/android/{AndroidApp.h,host} "$build/android/android/"
activity="$build/android/android/host/native_activity.c"
if [[ $(grep -Fc 'if (!was_dragging) {' "$activity") != 1 ]]; then
    echo "Check NativeActivity drag release handling before building Redtide." >&2
    exit 1
fi
sed -i '/bool was_dragging = host->dragging;/d; s/if (!was_dragging) //' "$activity"
cp "$ui"/{ui_host_abi.h,ui_host_abi_gen.h,ui_clips.h,ui_icons.h} "$build/android/"
cp "$ui"/mac/ui_types.h "$build/android/mac/"
cp client/web/LICENSE.blood-ui "$build/assets/"
cp client/web/icon-192.png "$build/res/mipmap-xxxhdpi/icon.png"
bash mobile/android/libmpv.sh "$build/lib/arm64-v8a"
cp "$build/lib/arm64-v8a/libmpv.so" "$libc" "$build/android/libs/"

cd "$build"
blood pkg fetch
blood check
blood lint
blood test keyboard/
unset BLOOD_CC
blood build android --cdylib --target android-arm64 -o lib/arm64-v8a/libredtide.so
awslc=$(grep -A2 'target: "android-arm64"' "$BLOOD_SOURCE/pkg/tls/awslc/package.blood" | sed -n 's/.*sha256: "\(.*\)"/\1/p')
cp "$HOME/.cache/blood/v1/pkgs/native/$awslc/licenses"/{LICENSE,NOTICE}.aws-lc assets/
"$tools/aapt2" compile --dir res -o resources.zip
"$tools/aapt2" link -I "$ANDROID_HOME/platforms/android-35/android.jar" \
    --manifest AndroidManifest.xml -A assets -o unsigned.apk resources.zip
zip -q -0 unsigned.apk lib/arm64-v8a/{libmpv,libredtide}.so
"$tools/zipalign" -f -P 16 4 unsigned.apk aligned.apk
if [[ -f debug.keystore ]]; then
    chmod 600 debug.keystore
else
    (
        umask 077
        keytool -genkeypair -keystore debug.keystore -storepass android -keypass android \
            -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Redtide Debug"
    )
fi
"$tools/apksigner" sign --ks debug.keystore --ks-pass pass:android --out "$apk" aligned.apk
"$tools/apksigner" verify --verbose "$apk"
"$tools/zipalign" -c -P 16 4 "$apk"
