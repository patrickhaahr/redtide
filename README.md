# Redtide

Redtide is a private media server for MP4 and MKV files. Browse movies and shows, search by title, or open **Continue watching** to resume. Each account has its own watch history. The same library works in a mobile or desktop browser and a Linux window. An Android APK is available to build.

The server, clients and browser bindings are written in [Blood](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46). All clients share the `pkg/ui` screens and player state. The WebAssembly build uses Emscripten's generated JavaScript runtime and Blood's upstream renderer. Native clients use libmpv. Redtide has no handwritten JavaScript, Java, Kotlin or C.

## Try it locally

Use an x86-64 Linux machine with Nix and [devenv](https://devenv.sh/). The desktop player needs a graphical session with Vulkan. Run these Nushell commands from the repository root.

```nu
devenv shell -- just build
devenv shell -- just fixture
mkdir ~/.local/share/redtide
chmod 700 ~/.local/share/redtide
./out/redtide-server user-add ~/.local/share/redtide/library.sqlite alex
devenv shell -- ./out/redtide-server serve ~/.local/share/redtide/library.sqlite out/library
```

The password prompt hides input. The fixture is a 128-second test pattern with a quiet tone. To use your videos, skip the fixture command and replace `out/library` with a trusted folder such as `~/Videos`. Run the server inside the development environment so it can find FFmpeg and ffprobe.

Open [Redtide in the browser](http://127.0.0.1:8787/) or run the desktop client from another terminal in the same directory.

```nu
./out/redtide
```

Use **Refresh** to rescan after adding or moving videos. Space toggles playback, Left and Right seek ten seconds, and Escape returns to the library. Redtide saves roughly every five seconds as well as on pause and exit. Finishing a video clears its resume point.

## Accounts and access

- Stop the server with Ctrl+C before running `user-add` again. Use the same database and a different username. Usernames are case-insensitive and accept 1–64 ASCII letters, digits, periods, underscores or hyphens. Passwords accept 1–1024 bytes of UTF-8 without control characters or line separators.
- Sign in separately in each client. Sessions expire after seven days. Use separate browser profiles for simultaneous viewers. Tabs in one profile share a cookie, and an older tab must sign in again after the profile changes accounts.
- The server listens on `127.0.0.1` and serves the browser files from `out/web`. To change the port, append the same number to the server's `serve` command and `./out/redtide`. Use the matching port in your browser.
- The Linux client connects to loopback. For a phone or another computer, use a trusted HTTPS proxy such as Tailscale Serve on the server machine. Forward to `http://127.0.0.1:8787`, preserve the original Host header and restrict access to your private network. Keep the service off the public internet.
- Open the private HTTPS address on your phone. The web client has a home screen icon, swipe scrolling, touch seeking and landscape playback. Playback requires a connection to the server.

## Media and data

Redtide indexes MP4 and MKV files recursively. It skips hidden entries, symlinks and incomplete downloads. Use folders like `movies/Orbit (2026)/Orbit.mkv` and `shows/Coast (2026)/Season 01/Coast S01E02.mkv` for movie years and grouped seasons. Unnumbered videos keep a readable title. Renaming or moving an unchanged file within a filesystem preserves its identity when the match is unambiguous. Editing, replacing or copying it can create a new item.

Native clients stream the original file with HTTP byte ranges. Browsers do the same for compatible H.264/AAC MP4 files. For MKV and other supported inputs, FFmpeg converts the first video and audio tracks on demand to H.264 and stereo AAC at up to 1280×720. Seeking starts a new stream at the requested time. Conversion uses CPU on the server. It leaves the original files untouched. There is no subtitle or audio track picker.

The [Blood playback library](client/browser/playback.blood) wraps the browser video element. It exposes play, pause, seek and close, translates the [stream timeline](client/browser/timeline.blood) to media time and tags events so the client ignores stale callbacks. It uses the [Blood browser bindings](client/browser/values.blood) and [Emscripten linker settings](devenv.nix).

Keep the SQLite database on local disk outside the media folder. Redtide generates thumbnails from video frames on demand and caches them beside the database in `library.sqlite.art/`. Protect that directory like the library. You can remove it with the server stopped to rebuild thumbnails.

## Run as a NixOS user service

The [service](deploy/redtide.service) expects a mounted share at `/mnt/media` with a regular file named `.media-online` and two directories named `movies` and `shows`. On a marked share, Redtide indexes only those two directories. It refuses to replace an existing marked catalog if the marker disappears. A read-only mount is sufficient.

Create the account and database as above, build the clients you want, and stop any foreground server. Then run the following from the repository root.

```nu
devenv shell -- just deploy
systemctl --user status redtide
```

Deployment copies the current binaries and web assets to `~/.local/share/redtide/out`, pins their runtime with a Nix GC root, enables the unit and restarts it. Repeat after rebuilding. The service runs with the systemd user manager. Check `loginctl show-user $env.USER -p Linger` for startup without an interactive login. Use `systemctl --user stop redtide` before account maintenance or backups and `systemctl --user start redtide` afterwards. Configure private HTTPS separately.

## Build the Android APK

Use the Android SDK in `ANDROID_HOME` with platform 35, build tools 37.0.0 and the Linux x86-64 NDK. Set the private server's HTTPS origin using a fully qualified DNS name with no trailing slash. This example uses NDK r27b.

```nu
with-env {
    ANDROID_NDK_HOME: ($env.ANDROID_HOME | path join ndk 27.1.12297006)
    REDTIDE_ORIGIN: "https://media.example.net:8787"
} {
    devenv shell -- just android
}
```

The build checks and tests the Blood keyboard, packages the upstream `pkg/ui/android` NativeActivity host with [libmpv](mobile/android/NOTICE), and signs and verifies `out/redtide.apk`. It targets ARM64 devices with Android 11 or later and Vulkan 1.1. The on-screen keyboard includes English and Danish letters. Physical phone playback remains unverified.

The APK includes the origin, with no login credentials. Preserve `out/android/debug.keystore` privately to sign updates with the same key. This is a personal debug build. When the APK is present in the server's `out` directory, anyone with access to the private endpoint can download `/redtide.apk` before signing in. The media library still requires authentication.

### Run the Android emulator locally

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

## Back up and restore

Stop Redtide first. SQLite can keep committed changes in the write-ahead log. Use SQLite's backup command to create a snapshot in the private data directory. Pick a fresh filename for each backup.

```nu
let data = ($env.HOME | path join .local share redtide)
let backup = ($data | path join backup.sqlite)
devenv shell -- sqlite3 -readonly ($data | path join library.sqlite) $".backup '($backup)'"
chmod 600 $backup
devenv shell -- sqlite3 -readonly $backup "PRAGMA integrity_check"
```

Expect `ok`. To restore, copy the snapshot to an unused database name with no existing sidecars, then run the server with that file and the original media folder.

```nu
cp -n ~/.local/share/redtide/backup.sqlite ~/.local/share/redtide/restored.sqlite
devenv shell -- ./out/redtide-server serve ~/.local/share/redtide/restored.sqlite out/library
```

Before upgrading an older schema, Redtide checkpoints the log and writes a sibling backup such as `library.sqlite.v1.bak`. An unsuccessful backup stops the upgrade. Treat backups as private account data. They include password hashes, session records and watch history.

## Development

`devenv shell -- just check` fetches the pinned dependencies, checks and lints Blood, runs the tests and builds the server, Linux client and web bundle. The Android workspace has its own checks in `just android`. [The release plan](PLAN.md) records the verified flows and remaining work.
