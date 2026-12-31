# Redtide

Redtide plays movies and TV shows from folders on your Linux desktop. Choose a folder, browse posters and seasons, and pick up where you left off. You can also [run a private server](#install-redtide) to share a library across a browser, Linux, Android and [LG TVs](deploy/webos.md). Each server account gets its own history and preferences.

The server, clients and browser bindings are written in [Blood](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46). All clients share the `pkg/ui` screens and player state. The WebAssembly build uses Emscripten's generated JavaScript runtime and Blood's upstream renderer. Native clients use libmpv. Redtide has no handwritten JavaScript, Java, Kotlin or C.

## Watch local folders

On x86-64 Linux with Wayland and Vulkan, [launch Redtide](deploy/nix.md#desktop-only) and select **Choose folder**. Open a directory or paste a path, then choose **Add this folder**. Or try the [fictional Pulse library](design/README.md).

- Select the folder icon at the top right to edit locations or autoplay. Redtide scans at launch. Select **Scan folders** there after adding files or reconnecting a drive. Removing a folder keeps your files and history.
- Local playback needs no account or server. Redtide reads [artwork and NFO files](#media-and-data), searches titles, cast and genres, and uses video frames for missing artwork. Optional [online lookup](#posters) starts off.
- The private desktop profile lives under `$XDG_STATE_HOME/redtide`, normally `~/.local/state/redtide`. It keeps the catalog, online matches, progress and preferences in `player.sqlite` and generated images in `art/`. Local history stays separate from server accounts. Closing the window stops scanning and playback.
- Choose **Connect to server** on the welcome screen or from the folder menu. Choose **Local folders** from sign-in or server settings to switch back. Redtide remembers the in-app choice. Launch with `redtide --local` or `redtide 8787` to open a particular source directly.

## Install Redtide

**If you're an agent, read [INSTALL.md](INSTALL.md).** It covers new installs and upgrades with Nix or Docker, from first check to handoff.

To install it yourself, pick [NixOS](deploy/nix.md#nixos-user-service), [Nix on other Linux](deploy/nix.md) or [Docker Compose](deploy/compose.md).

Keep the server private. It listens on [127.0.0.1:8787](http://127.0.0.1:8787/) by default. **Viewer signup starts open** and gives access to the full shared library. [Choose a signup policy](INSTALL.md#signup-policy) before connecting other devices.

## Try it locally

For a development demo on x86-64 Linux, run these Nushell commands from the repository root with [devenv](https://devenv.sh/). Use an unused port and a separate browser profile. This creates a temporary database and a test movie without touching an installed library.

```nu
devenv shell -- just build
devenv shell -- just fixture
let demo = (mktemp -d -t redtide-demo.XXXXXXXX)
let db = ($demo | path join library.sqlite)
./out/redtide-server user-add $db alex
devenv shell -- ./out/redtide-server serve $db out/library 18987
```

Choose a password at the hidden prompt. Open [the demo](http://127.0.0.1:18987/) and sign in as `alex`. Stop it with Ctrl+C. To try episodes, alternate audio and subtitles, run `devenv shell -- just fixture-series` and serve `out/verification/library` on the same demo port.

The desktop player needs Wayland and Vulkan, with PipeWire or PulseAudio for sound. Run `./out/redtide 18987` from another terminal. The browser needs H.264 and AAC support. It uses hardware WebGPU when available and Blood’s Canvas 2D renderer otherwise.

## Watching

- Select the Redtide logo to return home. The magnifying glass opens search. Escape closes it.
- On a server, the profile icon opens Settings.
- Home rotates featured titles every seven seconds. Hover to hold a pick, or browse with the arrow keys or a swipe. Click any picture to open its details.
- Open a title to see its details, play it or mark it watched or unwatched. Episodes offer a next episode button and a countdown when **Settings → Account → Autoplay next episode** is enabled.
- Open **Playback settings** to choose audio, playback speed and subtitles. The web client also has a quality limit. Redtide remembers language choices, [subtitle rendering](#subtitles), web quality and autoplay per account.
- Press Space or K to play or pause, J or Left to go back ten seconds, L or Right to go forward, Up or Down to change volume, M to mute, C for subtitles and F for fullscreen where available. Controls hide after three idle seconds. Escape closes the menu, exits fullscreen or returns to the library.
- Progress saves about every five seconds, on pause and on exit. Finishing clears the resume point. Refresh an open library on another device to see new progress. Android pauses playback when backgrounded.

## Accounts and access

- **Signups are open by default**, including after an upgrade. Anyone who can reach the private service can choose **Create account** and watch the full library. New accounts are viewers. Create the first administrator locally with `user-add`.
- Use **Settings → Users → Close signups** or **Open signups** to change this without restarting. SQLite keeps the setting across restarts. Closing signups leaves existing viewers signed in.
- To enforce a setting, use `services.redtide.allowSignups = false;` in NixOS or set `REDTIDE_ALLOW_SIGNUPS` to `"false"` for the server process or container. Use `true` to enforce open signups. Explicit values lock the control. Set the Nix option to `null` or leave the environment variable empty or unset and restart to restore the saved choice.
- Add viewers under **Settings → Users**. The administrator can disable accounts and reset passwords. A viewer can change their own password. To add an account from the terminal, stop the server and use `user-add` with the same database. Usernames are case-insensitive and accept 1–64 ASCII letters, digits, periods, underscores or hyphens. Passwords accept 1–1024 bytes of UTF-8 without control characters or line separators.
- **Settings → Account → Profiles** keeps up to eight accounts signed in on a device. Switching needs no password, so anyone using that device can open them. Signing out removes only the current one.
- Sign in separately on each device. Sessions last 30 days unless revoked. **Settings → Devices** shows active playback and lets you sign out a device. Administrators can manage all sessions. Tabs share the active profile, so use separate browser profiles for simultaneous accounts. The Linux client saves its session in a private file under `$XDG_STATE_HOME/redtide`, defaulting to `~/.local/state/redtide`.
- The packaged server includes the web player. A development build reads `out/web` from the working directory. When changing the server port, use the same port in your browser and pass it to the Linux player as `redtide PORT`.
- The Linux client connects to loopback. For a phone or another computer, use a trusted HTTPS proxy such as Tailscale Serve on the server machine. Forward to `http://127.0.0.1:8787`, preserve the original Host header and restrict access to your private network. Keep the service off the public internet.
- Open the private HTTPS address on your phone. The web client has a home screen icon, swipe scrolling, touch seeking and landscape playback. Playback requires a connection to the server.

## Media and data

Redtide indexes MP4 and MKV files recursively. It skips hidden entries, symlinks and incomplete downloads. Use folders like `movies/Orbit (2026)/Orbit.mkv` and `shows/Coast (2026)/Season 01/Coast S01E02.mkv` for movie years and grouped seasons. Unnumbered videos keep a readable title. Renaming or moving an unchanged file within a filesystem preserves its identity when the match is unambiguous. Editing, replacing or copying it can create a new item.

The server scans at startup and every five minutes. **Settings → Server** shows storage, recent scans, backup status and each configured folder. Use **Scan now** to pick up changes immediately. You can disable a folder without removing its watch history. Disconnected folders keep their catalog entries and are marked offline.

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

Redtide reads local NFO fields including title, plot, date, season, episode, cast, director, genre and rating. See [an example movie](design/library/Afterlight/Afterlight.nfo). It also recognizes `season.nfo`, named seasons in `tvshow.nfo`, `movie.nfo`, `Orbit-poster.jpg` and `Orbit-fanart.jpg`. Running time, resolution, HDR, surround sound and languages come from the videos, read once. Keep the server SQLite database on local disk outside the media folders. Protect the adjacent `library.sqlite.art/` cache like the library. You can remove the cache with the server stopped to rebuild it.

### Posters

[Online lookup](INSTALL.md#online-posters) starts off. Desktop and new servers each ask once during setup. Change it under the folder icon on desktop or in **Settings → Server** as an administrator.

When enabled, Redtide fills missing posters, backdrops, plots, cast, genres, directors, TMDB user scores and dates from TMDB, and shows cast photos. Local files and edits take priority. With lookup off, saved results last [up to six months](INSTALL.md#online-posters).

On a shared server, open a movie or series as an administrator and select the pencil. Search [TMDB](https://www.themoviedb.org) by title or IMDb ID, then select a preview to save it. In a desktop or mobile browser, **Upload image** also accepts JPEG, PNG or WebP up to 8 MiB. A change applies to all viewers and the entire series. **Restore default** removes your choice. Refresh other clients to see it.

Redtide uses your selection first, then local artwork, an automatic match and finally a video frame. Backdrops prefer local fanart. For local artwork, use `poster.jpg`, `folder.png`, `cover.webp`, a matching filename such as `Orbit-poster.jpg`, or a relative NFO reference such as `<thumb aspect="poster">art/cover.jpg</thumb>`. Put series metadata in `tvshow.nfo`. Local images and media stay read-only. Redtide saves automatic matches, selections and uploads as 480 × 720 WebP images in SQLite. They are included in backups. Local artwork and video frames used as posters get WebP copies in the disk cache.

Clients load visible covers first. Movies, Shows and episode lists grow by 20 as you scroll. Up to two background requests fetch the covers just ahead. On Home, they fetch the first movies and shows. Signing out clears the client cache. Prefetching only contacts your Redtide server.

When upgrading a library with JPEG posters, update the desktop client and reinstall the [Android APK](#build-the-android-apk). Reload open browser tabs. The server converts saved covers in the background, even with lookup off. It keeps the original until conversion succeeds and retries on restart.

## Metadata plugins

In **Settings → Server → Metadata plugins**, enable **Release details** to fill missing descriptions with resolution, codec and other tags from filenames. Existing NFO descriptions stay in place. All plugins start disabled. An administrator can switch them on or off while the server is running.

Place additional WASI modules in a private `plugins` folder next to the SQLite file and choose **Scan now**. See the [Blood example and plugin protocol](plugins/README.md) for installation, the data each plugin receives and resource limits.

## Playback formats

| Client | Delivery |
| --- | --- |
| Browser | Compatible H.264 and AAC MP4 plays directly over HTTP ranges. Other supported files stream as fragmented MP4. Auto keeps source resolution where possible. Explicit limits are 480p, 720p and 1080p. |
| Linux with local folders | libmpv plays the file directly. Embedded and matching external subtitles render locally. |
| Linux and Android with a server | libmpv plays the original file over HTTP ranges unless the server is rendering subtitles. Redtide fits the video to a canvas capped at 2160p on Linux and 1080p on Android. |

For a converted stream, FFmpeg copies compatible tracks when possible. A precise seek or lower resolution can require re-encoding. Video conversion tries VA-API and falls back to software H.264. The server allows three simultaneous converted streams. Media files are read-only.

[Blood Playback](client/PLAYBACK.md) contains the [HTML video](client/html_video/playback.blood) and [mpv](client/mpv/mpv.blood) backends. Redtide supplies URLs, cookies, watch state and UI. Run `devenv shell -- just playback` to check the standalone workspace and create `out/blood-playback.tar.gz`.

## Subtitles

Open **CC** or **Playback settings → Subtitles** on any client. Choose a language and a rendering mode. **Appearance**, also in **Settings → Account**, sets size, color, edge and background. Choices follow your account. **Earlier** and **Later** shift the current video's subtitles by up to 30 seconds.

| Mode | Behavior |
| --- | --- |
| **Auto** | The default. The server burns styled ASS/SSA and supported PGS, DVD and DVB bitmap subtitles into the video. The player renders simple text locally when possible. |
| **Client** | Uses the device’s decoder. The browser receives WebVTT and may lose styling. Tracks the browser cannot render are unavailable in this mode. |
| **Server** | Burns the selected supported track into the video, including plain text. This offloads subtitle rendering from the device. |

Use embedded tracks or matching `.srt`, `.ass` or `.ssa` files up to 4 MiB beside the video. A forced track is eligible for automatic selection when you have no saved subtitle language.

Burn-in uses mpv, libass and software H.264/AAC encoding on the server. It takes one of the three conversion slots and can use substantial CPU on high-resolution video. The packaged server includes DejaVu and Noto CJK fallback fonts. Redtide waits half a second after the last timing adjustment before replacing a burned stream. If that stream fails, the player tries once without captions and keeps the saved language. The original file stays unchanged.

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

The build tests the Blood keyboard and touch scrolling, packages the `pkg/ui/android` NativeActivity host with [libmpv](mobile/android/NOTICE), and signs and verifies `out/redtide.apk`. It targets ARM64, Android 11 or later and Vulkan 1.1. The phone and emulator builds use the same staged workspace and signing key. Build them one at a time.

Flick the library to keep scrolling after you lift your finger. Touch the list to stop it without opening a title, or hold still briefly before lifting for precise placement. The on-screen keyboard includes English and Danish letters.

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
