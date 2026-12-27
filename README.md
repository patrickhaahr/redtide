# Redtide

Redtide plays local MP4s in a browser or a Linux window. Everyone sees the same library. Each account has its own watch history, so you can pause in one client and resume in the other.

The server, both clients and the browser playback bindings are written in [Blood](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46). Both clients use the same `pkg/ui` screens and player state. The browser build runs WebAssembly with Emscripten's generated JavaScript runtime and Blood's upstream renderer. Redtide has no handwritten JavaScript or C.

## Try it locally

Use an x86-64 Linux machine with Nix and [devenv](https://devenv.sh/). The desktop player needs a graphical session with Vulkan. Run these Nushell commands from the repository root.

```nu
devenv shell -- just build
devenv shell -- just fixture
mkdir ~/.local/share/redtide
chmod 700 ~/.local/share/redtide
./out/redtide-server user-add ~/.local/share/redtide/library.sqlite alex
./out/redtide-server serve ~/.local/share/redtide/library.sqlite out/library
```

The password prompt hides input. The fixture is a 128-second test pattern with a quiet tone. Skip the fixture command and replace `out/library` with your own folder, such as `~/Videos`, to use your videos.

Open [Redtide in the browser](http://127.0.0.1:8787/) or run the desktop client from another terminal in the same directory.

```nu
./out/redtide
```

Use **Refresh** to rescan after adding or moving videos. Space toggles playback, Left and Right seek ten seconds, and Escape returns to the library. Redtide saves roughly every five seconds as well as on pause and exit. Finishing a video clears its resume point.

## Accounts and access

- Stop the server with Ctrl+C before running `user-add` again. Use the same database and a different username. Usernames are case-insensitive and accept 1–64 ASCII letters, digits, periods, underscores or hyphens. Passwords accept 1–1024 bytes of UTF-8 without control characters or line separators.
- Sign in separately in each client. Sessions expire after seven days. Use separate browser profiles for simultaneous viewers. Tabs in one profile share a cookie, and an older tab must sign in again after the profile changes accounts.
- The server listens on `127.0.0.1` and serves the browser files from `out/web`. To change the port, append the same number to the server's `serve` command and `./out/redtide`. Use the matching port in your browser.
- Keep the service private. For a second device, a trusted HTTPS reverse proxy on the server machine can forward a private LAN address to the loopback port. Preserve the original Host header and restrict access to your LAN. The desktop client connects to loopback only. LAN access has not been tested.

## Media and data

Use MP4 files containing H.264 video and AAC audio. Playback depends on each client's available decoders. Redtide streams the original file with byte-range requests. It does not transcode. The Linux client uses libmpv, and the browser uses its video element.

The [Blood playback library](client/browser/playback.blood) wraps the browser's video element. `Video.open` takes a browser scope, a container, a playback ID, a URL, a starting position and an event listener. The ID lets [the web client](client/web/main.blood) ignore late events after switching videos. The library exposes play, pause, seek and close, and reports playback state, position and duration. It uses the Emscripten bindings in [values.blood](client/browser/values.blood) and the linker settings in [devenv.nix](devenv.nix).

Redtide scans one trusted folder recursively and skips symlinks. It displays filenames as titles. Renaming or moving an unchanged file within the same filesystem preserves its identity. Copying, replacing or editing a file can create a new item. Keep the SQLite database on local disk, outside the media folder, even if the videos live on a network share.

### Back up and restore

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
./out/redtide-server serve ~/.local/share/redtide/restored.sqlite out/library
```

Before upgrading an older schema, Redtide checkpoints the log and writes a sibling backup such as `library.sqlite.v1.bak`. An unsuccessful backup stops the upgrade. Treat backups as private account data. They include password hashes, session records and watch history.

## Development

`devenv shell -- just check` fetches the pinned dependencies, checks and lints Blood, runs the tests and builds all three targets. [The release plan](PLAN.md) records the verified flows and remaining work. Native mobile packaging, plugins, metadata downloads, subtitles and transcoding are deferred.
