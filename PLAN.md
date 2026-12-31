# Redtide household release

[Run Redtide locally](REFERENCE.md#try-it-locally) on one server with SQLite on local disk and video files on local or read-only network storage. Two people can browse the same library and watch at different positions. Pause on one client and resume on another with the same account.

Use Blood for the application, including the browser bridge. Share the UI and player state across web, Linux and Android. Stream originals to native players and compatible MP4 files to browsers. Convert other supported files on demand for the web. Keep metadata parsing separate from playback so plugins can enrich a title without handling credentials. [Blood Playback](client/PLAYBACK.md) packages the browser and libmpv backends together. The server invokes FFmpeg for conversion.

## Household features

| Area | Delivered |
| --- | --- |
| Desktop | [Local folders](REFERENCE.md#watch-local-folders), offline NFO and artwork, in-app playback, private history and a switch to the server library |
| Accounts | Viewer registration, saved signup policy with deployment overrides, persistent sessions, account management and isolated history |
| Player | Audio selection, embedded captions and SRT/ASS/SSA sidecars, subtitle timing, volume, mute, speed, keyboard and fullscreen controls |
| Subtitles | Auto burns styled and supported bitmap tracks on the server. Client and Server overrides persist per viewer. A failed burn retries once without captions. |
| Episodes | Season browsing, watched state, manual completion, next episode and optional autoplay |
| Library | Film and series details, shelves, local NFO fields and artwork, frame extraction, search and optional [metadata plugins](plugins/README.md) |
| Posters | Optional automatic TMDB matching, IMDb ID and title search, browser image uploads and shared corrections with restore |
| Delivery | Direct byte ranges, compatible track copying, video size limits, VA-API with software fallback and accurate converted seeks |
| Operations | Multiple roots, periodic scans, offline folders, device and stream activity, storage totals, verified daily snapshots and restore |
| Packaging | Native Nix package, NixOS user service and [Docker Compose](deploy/compose.md) for a private x86-64 Linux host |
| Android | Native touch controls, portrait and landscape layouts, background pause, private HTTPS build and emulator build |

### Release checks

Follow the [verification guide](.agents/skills/verify-redtide/SKILL.md) with generated media and separate accounts. Run each QA session for at most 30 minutes. Use the same input and traffic on both sides of each performance comparison. Count successful responses and decode actual frames before comparing speed.

- [x] Run a real browser, Linux client and Android client. Pause on one screen and resume on another. Verify that another viewer has independent progress and cannot administer other accounts.
- [x] Exercise account changes, lost connections, stale sessions, offline media, manual backup and restore. Verify a recovered database opens independently with no signed-in sessions.
- [x] Play a 20-minute generated title to completion. Verify the watch state, decoder failures and dropped frame count.
- [x] Reproduce rapid converted seeks while paused and playing. Confirm five fast skips produce one new stream, keep pause state and reach the requested offset.
- [x] Verify burned subtitle pixels, direct playback after a caption failure, timing adjustments, client override, account isolation and autoplay. Exercise server rendering in Ardia, on Linux and in the Android emulator.
- [x] Verify open and closed signup policies across restarts, administrative control of local metadata plugins and recovery after a failed module.
- [x] Use a Pixel 7a for playback, caption selection, Home and return, landscape, episode progression and library access through private HTTPS. The playback run used a forwarded fixture. The private HTTPS check covered sign-in and the mounted library.
- [ ] Verify playback through private HTTPS on the final phone build, audible output on physical speakers and interruptions from calls. The final testing scope uses the emulator and the Pixel checks already completed.

iOS and TV packaging, downloads, watch parties, recommendations and music or photo libraries are outside this release.

## Foundation milestones

| Phase | Implementation | Result |
| --- | --- | --- |
| P1 | `devenv.*`, `client/app`, `client/browser`, `client/html_video`, `client/mpv` | Shared controls and playback in a single window |
| P2 | `server/media` | Bounded streaming with HTTP byte ranges |
| P3 | `server/service`, `server/catalog`, `server/storage`, `server/credentials`, `shared` | Protected media, local accounts, SQLite watch history |
| P4 | `client/desktop`, `client/web` | Browser and Linux sign-in, library and resume |
| P5 | `server/previews`, `server/media`, `server/catalog`, `deploy` | Read-only media share, private HTTPS, thumbnails and seekable web conversion |
| P6 | `client/app`, `client/transport`, `client/art`, `client/playback`, `mobile/android` | Responsive mobile web player and signed ARM64 APK |

Tests live beside the Blood packages. The [verification record](#local-verification) distinguishes builds from observed playback. Limit each QA run to 30 minutes.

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
- [x] Index the configured trusted read-only folders at startup. Skip symlinks. Give each item a persistent ID independent of its path. Preserve the ID on an unambiguous rename or move within the library. Never transfer watch history based on a reused filename alone.
- [x] Walk the filesystem outside write transactions. Commit scan updates in short batches so viewers can save progress between batches. Accept only catalog IDs from clients. Remove the fixture route.

### Accounts and sessions

- [x] Create accounts locally with a hidden password prompt. Use [libsodium Argon2id](https://doc.libsodium.org/password_hashing/default_phf) through Blood FFI given [Blood's crypto warning](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/std/crypto/README.md).
- [x] Define shared Blood records for login, logout, library, stream and progress. Issue random expiring sessions. Use same-origin HttpOnly SameSite cookies on web and a private persistent session file on Linux and Android. Derive the user from the session. Authenticate every media request including seeks. Keep credentials out of URLs and logs.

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
- [x] Verify access from a second host over private HTTPS with Secure cookies and the original Host header. Confirm logout blocks subsequent media access.
- [x] Repeat P1's first-frame probe over loopback and investigate more than one second of added median startup time.

## P5. Serve a mounted library

- [x] Index MP4 and MKV files from a read-only share. Restrict a marked share to movies and shows, preserve the catalog if the marker disappears, and avoid reopening unchanged files on a warm scan.
- [x] Group series and seasons, distinguish extras and editions, and generate private thumbnails from local video frames.
- [x] Deliver authenticated, seekable H.264/AAC conversions for MKV and other supported browser inputs. Test completion when a subtitle track outlasts the video.
- [x] Enable a local systemd user service with a pinned runtime and a private HTTPS proxy. Leave media and credentials outside the checkout.

## P6. Mobile web and Android

- [x] Verify smartphone layouts, swipe scrolling, search, filters, seeking, rotation, fullscreen, browser back, resume, logout and failed playback recovery.
- [x] Package the shared Blood screens with [ui.android](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/ui/android), a Blood touch keyboard and libmpv. Verify the signed APK and the private download.
- [x] Install the local APK on an Android 15 emulator. Check touch sign-in, loading the library, play, pause, touch seeking, resume and account isolation.
- [x] Check the private HTTPS APK on a physical ARM64 phone for sign-in and library access. See the [release checks](#release-checks) for the separate playback run.

## Local verification

The first checks used x86-64 Linux, an isolated Wayland compositor and audio sink, Chromium 159, temporary accounts and loopback HTTP. The mounted-library checks also used a persistent private service, a second host and Ardia.

- Build from a clean checkout with `devenv shell -- just check`. Run `devenv shell -- just fixture` to make the 128-second H.264/AAC pattern in `out/library`. The [reference](REFERENCE.md#try-it-locally) gives the commands to create accounts and run both clients.
- For the large-file check, run `mkdir out/large` and `devenv shell -- ffmpeg -stream_loop 48 -i out/library/Orbit.mp4 -map 0 -c copy -movflags +faststart out/large/Orbit.mp4`. Serve `out/large` in isolation. Compare a full transfer and selected byte ranges with the file while other clients stall. Measure memory and open descriptors in `/proc`.
- For durability, exercise the migration and failure cases with `devenv shell -- blood test server/storage/`. Test a rescan of 1,000 items while two viewers save, interrupt the server, start it with the same database and check both accounts again.

See the [household release results](VERIFICATION.md#household-release-on-2026-12-28) for device, playback and recovery checks. The [performance comparison](VERIFICATION.md#household-performance-on-2026-12-28) covers server load, startup, seeking and native rendering.

## Future platforms

Blood lists [Android and Apple compilation targets](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/docs/targets.md). The Android build uses the upstream host directly. For iOS, evaluate [ui.ios](https://github.com/anomalyco/blood/tree/427981f4d5a53da52eaa1f70b75170bd23c2de46/pkg/ui/ios) before considering [Blood Native](https://github.com/erkamyaman/blood-native).
