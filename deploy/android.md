# Android

[Download the signed ARM64 APK](https://github.com/patrickhaahr/redtide/releases/latest/download/Redtide-arm64.apk) for Android 11 or later with Vulkan 1.1. Enter your server’s HTTPS address on first launch. Choose **Change server** at sign-in or under **Settings → Account** to switch. Each server keeps its own session. The public player installs separately from private builds.

## Build a private APK

Use the Android SDK in `ANDROID_HOME` with platform 35, build tools 37.0.0 and the Linux x86-64 NDK. Set the private server's HTTPS origin using a fully qualified DNS name with no trailing slash. This example uses NDK r27b.

```nu
with-env {
    ANDROID_NDK_HOME: ($env.ANDROID_HOME | path join ndk 27.1.12297006)
    REDTIDE_ORIGIN: "https://media.example.net:8787"
} {
    devenv shell -- just android
}
```

The build tests the Blood keyboard and touch scrolling, packages the `pkg/ui/android` NativeActivity host with [libmpv](../mobile/android/NOTICE), and signs and verifies `out/redtide.apk`. It targets ARM64, Android 11 or later and Vulkan 1.1. The phone and emulator builds use the same staged workspace and signing key. Build them one at a time.

Flick the library to keep scrolling after you lift your finger. Touch the list to stop it without opening a title, or hold still briefly before lifting for precise placement. The on-screen keyboard includes English and Danish letters.

The APK includes the origin, with no login credentials. Preserve `out/android/debug.keystore` privately to sign updates with the same key. This is a personal debug build. When the APK is present in the server's `out` directory, anyone with access to the private endpoint can download `/redtide.apk` before signing in. The media library still requires authentication.

## Run the Android emulator locally

Use the SDK and NDK above. For a new emulator, choose a system image that is installed and can run ARM64 apps. With the API 35 Google APIs x86-64 image, create a profile once with the following command.

```nu
"no" | avdmanager create avd --name redtide --device pixel_6 --package "system-images;android-35;google_apis;x86_64"
```

Start the profile in the Device panel and run Redtide on the host. Use the emulator's serial in place of `emulator-5554` if it differs.

```nu
devenv shell -- just android-emulator
adb -s emulator-5554 reverse tcp:8787 tcp:8787
adb -s emulator-5554 install -r out/redtide-emulator.apk
```

Open Redtide in the emulator. Repeat the `adb reverse` command after the emulator restarts or loses its connection. The emulator build always uses `http://127.0.0.1:8787` through this local port forward. It ignores `REDTIDE_ORIGIN` and leaves the phone download unchanged. Both APKs have the same application ID, so installing one replaces the other on that device.
