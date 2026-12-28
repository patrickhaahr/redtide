# Redtide

Redtide serves a private movie and TV library to a browser, a Linux desktop or an Android phone. Search by title, browse a show by season, switch audio and captions, and continue on another screen. Each account has its own watch history and playback preferences.

The server, clients and browser bindings are written in [Blood](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46). All clients share the `pkg/ui` screens and player state. The WebAssembly build uses Emscripten's generated JavaScript runtime and Blood's upstream renderer. Native clients use libmpv. Redtide has no handwritten JavaScript, Java, Kotlin or C.

## Try it locally

Use an x86-64 Linux machine with Nix. The desktop player needs Wayland and Vulkan. For audio, use PipeWire or PulseAudio. The browser needs H.264 and AAC support. It uses hardware WebGPU when available and Blood’s Canvas 2D renderer otherwise. For a permanent installation, see the [NixOS service](#run-as-a-nixos-user-service). The development commands below use [devenv](https://devenv.sh/) and Nushell from the repository root.

```nu
devenv shell -- just build
devenv shell -- just fixture
mkdir ~/.local/share/redtide
chmod 700 ~/.local/share/redtide
./out/redtide-server user-add ~/.local/share/redtide/library.sqlite alex
devenv shell -- ./out/redtide-server serve ~/.local/share/redtide/library.sqlite out/library
```

The password prompt hides input. The fixture is a 128-second test pattern with a quiet tone. To use your videos, skip the fixture command and replace `out/library` with a trusted folder such as `~/Videos`. Run the server inside the development environment so it can find FFmpeg, ffprobe, mpv and Wasmtime.

Open [Redtide in the browser](http://127.0.0.1:8787/) or run the desktop client from another terminal in the same directory.

```nu
./out/redtide
```

The first account is the administrator. To try the episode picker, two audio tracks and captions, use `devenv shell -- just fixture-series` and serve `out/verification/library` instead. For multiple libraries, pass each separate directory before the optional port.

```nu
devenv shell -- ./out/redtide-server serve ~/.local/share/redtide/library.sqlite ~/Movies ~/Shows 8787
```

## Watching

- Choose **Play** on Home or open a title to see its details and mark it watched or unwatched. Episodes offer a next episode button and a countdown when **Settings → Account → Autoplay next episode** is enabled.
- Open **Playback settings** to choose audio, playback speed and subtitles. The web client also has a quality limit. Redtide remembers language choices, [subtitle rendering](#subtitles), web quality and autoplay per account.
- Press Space or K to play or pause, J or Left to go back ten seconds, L or Right to go forward ten seconds, Up or Down to change volume, M to mute, C for subtitles and F for fullscreen where available. Escape closes the menu, exits fullscreen or returns to the library.
- Progress saves about every five seconds, on pause and on exit. Finishing a video clears its resume point. Refresh an already open library on another device to see the latest progress. Android pauses playback when backgrounded.

## Accounts and access

- **Signups are open by default**, including after an upgrade. Anyone who can reach the private service can choose **Create account** and watch the full library. New accounts are viewers. Create the first administrator locally with `user-add`.
- Use **Settings → Users → Close signups** or **Open signups** to change this without restarting. SQLite keeps the setting across restarts. Closing signups leaves existing viewers signed in.
- To enforce a setting, use `services.redtide.allowSignups = false;` in NixOS or set `REDTIDE_ALLOW_SIGNUPS` to `"false"` for the server process or container. Use `true` to enforce open signups. Explicit values lock the control. Set the Nix option to `null` or leave the environment variable empty or unset and restart to restore the saved choice.
- Add viewers under **Settings → Users**. The administrator can disable accounts and reset passwords. A viewer can change their own password. To add an account from the terminal, stop the server and use `user-add` with the same database. Usernames are case-insensitive and accept 1–64 ASCII letters, digits, periods, underscores or hyphens. Passwords accept 1–1024 bytes of UTF-8 without control characters or line separators.
- Sign in separately on each device. Sessions last 30 days unless revoked. **Settings → Devices** shows active playback and lets you sign out a device. Administrators can manage all sessions. Tabs share a browser cookie, so use separate profiles for simultaneous accounts. The Linux client saves its session in a private file under `$XDG_STATE_HOME/redtide`, defaulting to `~/.local/state/redtide`.
- The server listens on `127.0.0.1` and serves the browser files from `out/web`. To change the port, append the same number to the server's `serve` command and `./out/redtide`. Use the matching port in your browser.
- The Linux client connects to loopback. For a phone or another computer, use a trusted HTTPS proxy such as Tailscale Serve on the server machine. Forward to `http://127.0.0.1:8787`, preserve the original Host header and restrict access to your private network. Keep the service off the public internet.
- Open the private HTTPS address on your phone. The web client has a home screen icon, swipe scrolling, touch seeking and landscape playback. Playback requires a connection to the server.

## Media and data

Redtide indexes MP4 and MKV files recursively. It skips hidden entries, symlinks and incomplete downloads. Use folders like `movies/Orbit (2026)/Orbit.mkv` and `shows/Coast (2026)/Season 01/Coast S01E02.mkv` for movie years and grouped seasons. Unnumbered videos keep a readable title. Renaming or moving an unchanged file within a filesystem preserves its identity when the match is unambiguous. Editing, replacing or copying it can create a new item.

Redtide scans at startup and every five minutes. **Settings → Server** shows storage, recent scans, backup status and each configured folder. Use **Scan now** to pick up changes immediately. You can disable a folder without removing its watch history. Disconnected folders keep their catalog entries and are marked offline.

Use matching files beside the video for richer details. These examples show a movie and an episode.

```text
movies/Orbit (2026)/Orbit.mkv
movies/Orbit (2026)/Orbit.nfo
movies/Orbit (2026)/poster.jpg
movies/Orbit (2026)/fanart.jpg
movies/Orbit (2026)/Orbit.da.srt
shows/Coast/tvshow.nfo
shows/Coast/Season 01/Coast S01E01.mkv
shows/Coast/Season 01/Coast S01E01.nfo
shows/Coast/Season 01/Coast S01E01.en.forced.srt
shows/Coast/Season 01/Coast S01E01.ja.ass
```

Redtide reads local NFO fields including title, plot, premiere or air date, season and episode. It also recognizes `movie.nfo`, `Orbit-poster.jpg` and `Orbit-fanart.jpg`. With no artwork, it extracts frames on demand. No external metadata account is needed. Keep the SQLite database on local disk outside the media folders. Protect the adjacent `library.sqlite.art/` cache like the library. You can remove the cache with the server stopped to rebuild it.

## Metadata plugins

In **Settings → Server → Metadata plugins**, enable **Release details** to fill missing descriptions with resolution, codec and other tags from filenames. Existing NFO descriptions stay in place. All plugins start disabled. An administrator can switch them on or off while the server is running.

Place additional WASI modules in a private `plugins` folder next to the SQLite file and choose **Scan now**. See the [Blood example and plugin protocol](plugins/README.md) for installation, the data each plugin receives and resource limits.

## Playback formats

| Client | Delivery |
| --- | --- |
| Browser | Compatible H.264 and AAC MP4 plays directly over HTTP ranges. Other supported files stream as fragmented MP4. Auto keeps source resolution where possible. Explicit limits are 480p, 720p and 1080p. |
| Linux and Android | libmpv plays the original file over HTTP ranges unless the server is rendering subtitles. Redtide fits the video to a canvas capped at 2160p on Linux and 1080p on Android. |

For a converted stream, FFmpeg copies compatible tracks when possible. A precise seek or lower resolution can require re-encoding. Video conversion tries VA-API and falls back to software H.264. The server allows three simultaneous converted streams. Media files are read-only.

[Blood Playback](client/PLAYBACK.md) contains the [HTML video](client/html_video/playback.blood) and [mpv](client/mpv/mpv.blood) backends. Redtide supplies URLs, cookies, watch state and UI. Run `devenv shell -- just playback` to check the standalone workspace and create `out/blood-playback.tar.gz`.

## Subtitles

Open **CC** or **Playback settings → Subtitles** on any client. Choose a language and a rendering mode. The choice follows your account across devices. **Off** hides the captions. **Earlier** and **Later** adjust the current video in 100 ms steps up to 30 seconds in either direction.

| Mode | Behavior |
| --- | --- |
| **Auto** | The default. The server burns styled ASS/SSA and supported PGS, DVD and DVB bitmap subtitles into the video. The player renders simple text locally when possible. |
| **Client** | Uses the device’s decoder. The browser receives WebVTT and may lose styling. Tracks the browser cannot render are unavailable in this mode. |
| **Server** | Burns the selected supported track into the video, including plain text. This offloads subtitle rendering from the device. |

Use embedded tracks or matching `.srt`, `.ass` or `.ssa` files up to 4 MiB beside the video. A forced track is eligible for automatic selection when you have no saved subtitle language.

Burn-in uses mpv, libass and software H.264/AAC encoding on the server. It takes one of the three conversion slots and can use substantial CPU on high-resolution video. The packaged server includes DejaVu and Noto CJK fallback fonts. Redtide waits half a second after the last timing adjustment before replacing a burned stream. If that stream fails, the player tries once without captions and keeps the saved language. The original file stays unchanged.

## Docker Compose

The [Compose guide](deploy/compose.md) builds a local image with Nix and runs the same packaged server on x86-64 Linux. The service runs as a non-root user, binds to loopback, reads media from a read-only mount and keeps its database and plugins under `/data`. It accepts the same `REDTIDE_ALLOW_SIGNUPS` override.

## Native Nix package

The [flake](flake.nix) builds the server, web player and Linux desktop player on x86-64 Linux. The package includes its web assets and locates FFmpeg and ffprobe automatically. No development shell is needed to run it. From the checkout, with Nix flakes enabled, run

```nu
let source = $"git+file://(pwd)"
mkdir out
nix build $source --out-link out/nix
nix flake check $source
```

For a **new** library, run the following as the Linux user who will run Redtide. Use a trusted folder in place of `~/Videos`. The first Redtide username can differ from the Linux username.

```nu
mkdir ~/.local/share/redtide
chmod 700 ~/.local/share/redtide
./out/nix/bin/redtide-server user-add ~/.local/share/redtide/library.sqlite alex
./out/nix/bin/redtide-server serve ~/.local/share/redtide/library.sqlite ~/Videos
```

Open [the web player](http://127.0.0.1:8787/) or run `./out/nix/bin/redtide`. Use `nix develop $"git+file://(pwd)"` for an interactive Blood development shell. The flake also exposes the server CLI through `nix run $"git+file://(pwd)#server"`.

## Run as a NixOS user service

Add the Redtide checkout to your NixOS flake inputs. Use an absolute path to a committed checkout on the machine that evaluates the configuration.

```nix
inputs.redtide.url = "git+file:///home/alex/dev/redtide";
inputs.redtide.inputs.nixpkgs.follows = "nixpkgs";
```

Import the [module](nix/module.nix) in your host configuration. Here `inputs` refers to the flake inputs. Replace `alex` with the existing Linux account that owns the database.

```nix
{
  imports = [ inputs.redtide.nixosModules.default ];
  users.users.alex.linger = true;
  services.redtide = {
    enable = true;
    user = "alex";
    mediaDirectories = [ "/mnt/media" ];
    allowSignups = null;
    port = 8787;
  };
}
```

The unit runs as that user, binds to loopback and reads `~/.local/share/redtide/library.sqlite`. It skips startup if that file is missing. To set up the first administrator, use the package instructions above and stop the foreground server before starting the service. Lingering lets the service start at boot without a desktop login. Keep the database on local disk. Configure private HTTPS separately.

On a share marked by a regular `.media-online` file, Redtide indexes only the `movies` and `shows` directories. If the marker disappears, the library goes offline and scans retry automatically. A read-only mount is sufficient.

For an [existing library](#upgrading-an-existing-library), keep its folder order and database. A manually installed `~/.config/systemd/user/redtide.service` takes precedence over the NixOS unit. Before switching, preserve that unit for rollback and move it and its enablement link out of the systemd search path. Once the host configuration is active, reload the user manager and check the running unit.

```nu
systemctl --user daemon-reload
systemctl --user restart redtide
systemctl --user show redtide -p FragmentPath -p ActiveState -p ExecStart
```

Expect an active service using the Nix store executable. Update the Redtide input and rebuild the host for each release. The older `just deploy` recipe is for manual installations only. It refuses to overwrite a managed unit.

The signed Android download stays outside the Nix store. To offer an APK built for this server, copy it separately. The service reads the new file without a restart.

```nu
install -Dm600 out/redtide.apk ~/.local/share/redtide/out/redtide.apk
```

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

The build checks and tests the Blood keyboard, packages the upstream `pkg/ui/android` NativeActivity host with [libmpv](mobile/android/NOTICE), and signs and verifies `out/redtide.apk`. It targets ARM64 devices with Android 11 or later and Vulkan 1.1. The on-screen keyboard includes English and Danish letters. The phone and emulator builds use the same staged workspace and signing key. Build them one at a time.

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

The server keeps seven dated SQLite snapshots in `library.sqlite.backups/`, one per UTC date. **Settings → Server → Back up now** refreshes today's snapshot. Keep an independent private copy on another disk. Snapshots include password hashes and viewing history. Back up your videos separately.

Restore into a **new** database. This example opens a separate recovery server on port 8788 for inspection. Replace `out/library` with the original library folders. The restore command checks integrity, refuses an existing destination or stale sidecars and removes saved sessions.

```nu
let data = ($env.HOME | path join .local share redtide)
let archive = (ls ($data | path join library.sqlite.backups) | where name ends-with '.sqlite' | sort-by name | last | get name)
let recovered = ($data | path join recovered.sqlite)
./out/redtide-server restore $recovered $archive
devenv shell -- sqlite3 -readonly $recovered "PRAGMA integrity_check; PRAGMA foreign_key_check;"
devenv shell -- ./out/redtide-server serve $recovered out/library 8788
```

Expect `ok` and no foreign key errors. Sign in again in a separate browser profile. Confirm the users, library and watch history before switching the service to the restored file. Keep the original database and its SQLite sidecars together.

## Upgrading an existing library

Before a schema change, Redtide writes a sibling backup such as `library.sqlite.v3.bak`. Keep that file and the previous binaries together. A legacy installation with one account and one original folder upgrades on the first start. The account becomes the administrator. Sign in again on each device after the administrator upgrade.

If a legacy library has more than one account or you are adding folders during the upgrade, stop the old service and explicitly associate the original folder and owner first. Use an existing username and the original media directory, including its marker if present. Run these commands from the new checkout after building. Replace `alex` and the folder as appropriate.

```nu
systemctl --user stop redtide
./out/redtide-server upgrade ~/.local/share/redtide/library.sqlite alex /mnt/media
```

On success, deploy the new version, or start it with the full list of folders. If the upgrade fails, keep the service stopped and check the reported cause. Run an older binary only with its matching database backup.

## Development

`devenv shell -- just check` fetches the pinned dependencies, checks and lints Blood, runs the tests and builds the server, Linux client and web bundle. The Android workspace has its own checks in `just android`. Use the [verification guide](.agents/skills/verify-redtide/SKILL.md) with a disposable library for end-to-end checks. The [release plan](PLAN.md) lists the household features and remaining work. The [verification record](VERIFICATION.md) covers builds, devices, recovery and performance.
