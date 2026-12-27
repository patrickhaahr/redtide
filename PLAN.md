# Redtide first release

[Run Redtide locally](README.md) with the browser and Linux clients. Two people can sign in to a local server, browse the same folder of videos and watch the same film at different positions. Pause in the browser, open the Linux client and resume under the same account. The other viewer keeps their own place.

Start with direct playback of an MP4 containing H.264 video and AAC audio on machines with those decoders. Use filenames for titles. Show a clear playback error and a way back to the library when decoding fails. Defer transcoding, metadata downloads, subtitles, mobile packages and plugins. Keep scanning separate from playback so a future metadata plugin can enrich a library item without handling credentials or file access.

## Implementation status

| Phase | Implementation | Result |
| --- | --- | --- |
| P1 | `devenv.*`, `client/app`, `client/browser`, `client/decoder` | Shared controls and playback in a single window |
| P2 | `server/media` | Bounded streaming with HTTP byte ranges |
| P3 | `server/service`, `server/catalog`, `server/storage`, `server/credentials`, `shared` | Protected media, local accounts, SQLite watch history |
| P4 | `client/desktop`, `client/web` | Browser and Linux sign-in, library and resume |

Tests live beside the Blood packages. The [verification record](#local-verification) separates automated observations from the owner review still due before merging. Limit each QA run to 30 minutes.

## P1. Prove playback before building the library

- [x] Pin a compatible Blood compiler and packages in a Nix development environment. Include wasm-ld and the [Linux UI dependencies](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/ui/README.md#add-it-to-a-project). Open a real window.
- [x] Write the player state, events, controls and layout once in Blood using `pkg/ui`. Model idle, loading, playing, paused, ended and failed in one transition function. Allow cancel during loading, timeout, retry and back. Ignore late events from a closed item.
- [x] Play one local fixture on both targets. Use the [web host](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/ui/web) with a browser video element placed at the UI surface, and [libmpv](https://github.com/mpv-player/mpv/blob/master/include/mpv/client.h) through Blood FFI on Linux. Prove video output under Wayland.
- [x] Keep all Redtide source logic in Blood. Use upstream platform runtimes and decoder libraries. The [stock web loader](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/ui/web/js/window.js#L40-L43) rejects Wasm imports. The web client uses [Blood bindings](client/browser/values.blood) to call the Emscripten runtime for fetch, events and video. Both targets use the same `pkg/ui` layout.
- [x] Test play, pause, seek, failure recovery and closing during load. Verify moving frames, audio decoding, displayed time, seeking to the end and replay.
- [ ] Review both clients with the owner and check sound on physical speakers.
- [x] Measure play to first moving frame with a screen recording over five warm local starts. Investigate a median above two seconds before proceeding.

## P2. Stream a file without buffering it

- [x] Serve the web build and a fixed fixture from one loopback origin. Keep the fixture route local to the test until P3. Use [open_static_file](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/http/server/static.blood) and bounded reads with backpressure. Close the file on cancellation. The buffered helper defaults to a 16 MiB limit.
- [x] Check GET and HEAD, full and partial responses, open-ended and suffix ranges, unsatisfiable ranges, exact bytes and headers. Verify that disconnecting frees the stream.
- [x] Play a file larger than 1 GiB through both clients. Seek to 80% before download completes. Confirm a 206 response and playback from that point. Stop one client while the other continues.
- [x] Sample server RSS from /proc during one stream. Fail if growth over idle exceeds 64 MiB or keeps rising with bytes sent.

## P3. Give each viewer a private session and position

### SQLite storage

Use [SQLite](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/sql/sqlite) for the single Redtide server. Keep the database and its write-ahead log on local disk even when the media lives on a NAS. Revisit PostgreSQL if multiple hosts need to write to one database or measured write contention persists after batching.

- [x] Centralize queries and migrations in `server/storage/` using Blood's `sql.Db`. Share one `sql.sqlite.Open` pool with WAL enabled, dedicated readers and a bounded wait for the writer.
- [x] Normalize users, media and progress into separate tables. Enforce unique case-insensitive usernames, foreign keys and one progress row per `(user_id, media_id)`.
- [x] Apply versioned migrations transactionally. Before upgrading an existing schema, automatically create a consistent backup that includes committed WAL data. Abort the upgrade if backup fails.
- [x] Index one trusted read-only folder at startup. Skip symlinks. Give each item a persistent ID independent of its path. Preserve the ID on an unambiguous rename or move within the library. Never transfer watch history based on a reused filename alone.
- [x] Walk the filesystem outside write transactions. Commit scan updates in short batches so viewers can save progress between batches. Accept only catalog IDs from clients. Remove the fixture route.

### Accounts and sessions

- [x] Create accounts locally with a hidden password prompt. Use [libsodium Argon2id](https://doc.libsodium.org/password_hashing/default_phf) through Blood FFI given [Blood's crypto warning](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/std/crypto/README.md).
- [x] Define shared Blood records for login, logout, library, stream and progress. Issue random expiring sessions. Use same-origin HttpOnly SameSite cookies on web and an in-memory credential on desktop. Derive the user from the session. Authenticate every media request including seeks. Keep credentials out of URLs and logs.

### Verification

- [x] Upgrade a populated fixture and restore its backup separately. Verify accounts and progress in both. Force a migration failure and confirm the old schema and data remain usable.
- [x] During a rescan, browse the library and save distinct positions for two viewers. Require both saves to complete before the scan ends without lock errors. Kill the server mid-batch, restart and verify the last acknowledged positions, database integrity and a clean rescan without duplicate items.
- [x] Rename a watched file, move it to another folder in the library and put a different video at the original path. Rescan and verify both viewers' positions follow only the original video.
- [x] Verify bad passwords, expired and revoked sessions, missing files, traversal attempts and isolated progress. Run two real sessions against the same film, restart the server, sign in again and check both saved positions. Confirm logout blocks the next range request.
- [x] Time 20 authenticated library requests during playback with 1,000 indexed items on loopback. Investigate a median above 250 ms.

## P4. Finish the viewing flow

- [x] Share login, library, player and resume screens through `pkg/ui`. Bind the P1 player to authenticated streams on each host. Keep video inside the player with working controls. Save progress periodically and on pause or exit. Clear resume on completion. Cancel outstanding work on logout.
- [x] Test empty library, session expiry, server loss and retry. Document startup, account creation, local database placement, backup and restore, and the supported fixture format. Default to loopback and keep the service off the public internet.
- [x] Sign in as A on web, pause at 90 seconds, then resume on Linux within five seconds of that point. Sign in as B and verify a fresh start. Play concurrently, log out A and verify B can still seek. Repeat after restarting the server on loopback.
- [ ] Separately verify a second device on a private LAN behind trusted HTTPS. Keep Secure cookies and restrict access to the local network.
- [x] Repeat P1's first-frame probe over loopback and investigate more than one second of added median startup time.

## Local verification

The first release targets x86-64 Linux. Checks used an isolated Wayland compositor and audio sink, Chromium 159, temporary accounts and loopback HTTP. No persistent service, public address or LAN endpoint was configured.

- Build from a clean checkout with `devenv shell -- just check`. Run `devenv shell -- just fixture` to make the 128-second H.264/AAC pattern in `out/library`. The [README](README.md) gives the commands to create accounts and run both clients.
- For the large-file check, run `mkdir out/large` and `devenv shell -- ffmpeg -stream_loop 48 -i out/library/Orbit.mp4 -map 0 -c copy -movflags +faststart out/large/Orbit.mp4`. Serve `out/large` in isolation. Compare a full transfer and selected byte ranges with the file while other clients stall. Measure memory and open descriptors in `/proc`.
- For durability, exercise the migration and failure cases with `devenv shell -- blood test server/storage/`. Test a rescan of 1,000 items while two viewers save, interrupt the server, start it with the same database and check both accounts again.

### Results on 2026-12-27

| Check | Observation |
| --- | --- |
| Build at `9182b41` | Fresh source export and empty Blood caches. All 37 tests passed with zero lint findings. Built the server, Linux desktop and browser bundle. Validated the embedded Wasm module. |
| Local playback | Linux and Chromium showed moving video and could seek, cancel a stalled load, recover from an invalid file, finish and replay. The isolated Linux audio capture contained the fixture's 420 Hz tone. Chromium reported decoded audio. |
| Five warm starts | Direct Linux playback in P1 had a 283 ms median. On loopback it was 267 ms with the test audio sink active and 1,117 ms when the sink idled between starts. The browser median was 248 ms. Measurements used the first changed video frame in Wayland recordings or Chromium screencasts. |
| Range delivery at `28f35a5` | The 1,155,483,043-byte file matched the original. With three stalled readers, peak RSS rose 2,020 KiB and descriptors returned to 14. Seeking to 80% returned HTTP 206 from byte 924,909,568 in Chromium and 924,915,358 on Linux through a rate-limited test proxy. |
| Rapid seeking at `9182b41` | With native playback paused at the start, eight Page Up presses 125 ms apart reached 80% in both trials on the throttled stream. The player waited for the decoder to finish seeking before reading its clock again. |
| Accounts at `9182b41` | A paused at 90.000 s on web, resumed on Linux and paused at 92.083 s. B started at zero and could seek after A signed out. A forced restart preserved both positions. Repeated the handoff after restart. Browser tests rejected a stale tab’s save. A server test rejected its logout request. |
| Storage at `09e5d8a` | Two saves completed during a 1,000-item scan. After a forced stop, restart rebuilt the index and retained progress. Twenty authenticated library reads during streaming had a 0.69 ms median. A database made by `d46c14c` upgraded from schema 1 with outstanding WAL commits. Its independent backup and the upgraded database passed integrity checks. |
| Setup at `10b7700` | The Nushell setup and restore commands ran in a temporary home. The restored account signed in and read its 58.031 s position. |

## Mobile follow-up

Blood lists [Android and Apple compilation targets](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/docs/targets.md). Test the same UI with [ui.android](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/ui/android) and [ui.ios](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/ui/ios) before considering [Blood Native](https://github.com/erkamyaman/blood-native), which uses Expo and Fabric. Verify touch seeking, rotation, backgrounding and audio focus on devices. Compiler targets alone do not prove mobile playback.
