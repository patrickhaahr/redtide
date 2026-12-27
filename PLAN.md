# Redtide first release

Two people can sign in to a local server, browse the same folder of videos and watch the same film at different positions. Pause in the browser, open the Linux client and resume under the same account. The other viewer keeps their own place.

Start with direct playback of an MP4 containing H.264 video and AAC audio on machines with those decoders. Use filenames for titles. Show a clear playback error and a way back to the library when decoding fails. Defer transcoding, metadata downloads, subtitles, mobile packages and plugins. Keep scanning separate from playback so a future metadata plugin can enrich a library item without handling credentials or file access.

## Proposed changes in landing order

| ID | Depends on | Files owned | Result |
| --- | --- | --- | --- |
| P1 | Empty trunk | `devenv.*`, `package.*`, `client/`, `tests/playback/` | Prove one player on web and Linux |
| P2 | P1 | `server/media/`, `server/main.blood`, `tests/stream/` | Seek through a real file over loopback |
| P3 | P2 | `server/`, `shared/`, `tests/server/` | Protect a shared library and save progress |
| P4 | P3 | `client/`, `tests/flows/`, `README.md` | Complete the two-user viewing flow |

Each row builds on the previous one. Only P1 starts from trunk. These are planning IDs. Review the player in P1 and both complete clients in P4 with the owner before merging. Keep every QA run under 30 minutes. Record the revision, commands, fixture, target and results for each check. Measure the same scenario on trunk first where it exists. For new flows record the first working measurement as the baseline. The limits below are proposed acceptance criteria.

## P1. Prove playback before building the library

- [ ] Pin a compatible Blood compiler and packages in a Nix development environment. Include wasm-ld and the [Linux UI dependencies](https://github.com/anomalyco/blood/blob/2be9cb629007127ce459b0fe6cb4359863f5cc9d/pkg/ui/README.md#add-it-to-a-project). Open a real window.
- [ ] Write the player state, events, controls and layout once in Blood using `pkg/ui`. Model idle, loading, playing, paused, ended and failed in one transition function. Allow cancel during loading, timeout, retry and back. Ignore late events from a closed item.
- [ ] Play one local fixture on both targets. Try the [web host](https://github.com/anomalyco/blood/tree/2be9cb629007127ce459b0fe6cb4359863f5cc9d/pkg/ui/web) with a browser video element placed at the UI surface, and [libmpv](https://github.com/mpv-player/mpv/blob/master/include/mpv/client.h) through Blood FFI on Linux. Prove video output under Wayland. A separate playback window is acceptable for this experiment only.
- [ ] Keep all Redtide source logic in Blood. Use upstream platform runtimes and decoder libraries. The [stock web loader](https://github.com/anomalyco/blood/blob/2be9cb629007127ce459b0fe6cb4359863f5cc9d/pkg/ui/web/js/window.js#L40-L43) rejects Wasm imports. Start with exported Blood commands and event handlers. Check whether existing host bindings can handle network requests, video commands and events. If custom JavaScript or native host code is required, document the missing operations and get agreement before adding it.
- [ ] Test play, pause, seek, failure recovery and closing during load. Watch and listen on both targets, seek near the end, then replay. Confirm the displayed time follows the decoder.
- [ ] Measure play to first moving frame with a screen recording over five warm local starts. Investigate a median above two seconds before proceeding.

## P2. Stream a file without buffering it

- [ ] Serve the web build and a fixed fixture from one loopback origin. Keep the fixture route local to the test until P3. Use [open_static_file](https://github.com/anomalyco/blood/blob/2be9cb629007127ce459b0fe6cb4359863f5cc9d/pkg/http/server/static.blood) and bounded reads with backpressure. Close the file on cancellation. The buffered helper defaults to a 16 MiB limit.
- [ ] Check GET and HEAD, full and partial responses, open-ended and suffix ranges, unsatisfiable ranges, exact bytes and headers. Verify that disconnecting frees the stream.
- [ ] Play a file larger than 1 GiB through both clients. Seek to 80% before download completes. Confirm a 206 response and playback from that point. Stop one client while the other continues.
- [ ] Sample server RSS from /proc during one stream. Fail if growth over idle exceeds 64 MiB or keeps rising with bytes sent.

## P3. Give each viewer a private session and position

### SQLite storage

Use [SQLite](https://github.com/anomalyco/blood/tree/2be9cb629007127ce459b0fe6cb4359863f5cc9d/pkg/sql/sqlite) for the single Redtide server. Keep the database and its write-ahead log on local disk even when the media lives on a NAS. Revisit PostgreSQL if multiple hosts need to write to one database or measured write contention persists after batching.

- [ ] Centralize queries and migrations in `server/storage/` using Blood's `sql.Db`. Share one `sql.sqlite.Open` pool with WAL enabled, dedicated readers and a bounded wait for the writer.
- [ ] Normalize users, media and progress into separate tables. Enforce unique case-insensitive usernames, foreign keys and one progress row per `(user_id, media_id)`.
- [ ] Apply versioned migrations transactionally. Before upgrading an existing schema, automatically create a consistent backup that includes committed WAL data. Abort the upgrade if backup fails.
- [ ] Index one trusted read-only folder at startup. Skip symlinks. Give each item a persistent ID independent of its path. Preserve the ID on an unambiguous rename or move within the library. Never transfer watch history based on a reused filename alone.
- [ ] Walk the filesystem outside write transactions. Commit scan updates in short batches so viewers can save progress between batches. Accept only catalog IDs from clients. Remove the fixture route.

### Accounts and sessions

- [ ] Create accounts locally with a hidden password prompt. Use [libsodium Argon2id](https://doc.libsodium.org/password_hashing/default_phf) through Blood FFI given [Blood's crypto warning](https://github.com/anomalyco/blood/blob/2be9cb629007127ce459b0fe6cb4359863f5cc9d/std/crypto/README.md).
- [ ] Define shared Blood records for login, logout, library, stream and progress. Issue random expiring sessions. Use same-origin HttpOnly SameSite cookies on web and an in-memory credential on desktop. Derive the user from the session. Authenticate every media request including seeks. Keep credentials out of URLs and logs.

### Verification

- [ ] Upgrade a populated fixture and restore its backup separately. Verify accounts and progress in both. Force a migration failure and confirm the old schema and data remain usable.
- [ ] During a rescan, browse the library and save distinct positions for two viewers. Require both saves to complete before the scan ends without lock errors. Kill the server mid-batch, restart and verify the last acknowledged positions, database integrity and a clean rescan without duplicate items.
- [ ] Rename a watched file, move it to another folder in the library and put a different video at the original path. Rescan and verify both viewers' positions follow only the original video.
- [ ] Verify bad passwords, expired and revoked sessions, missing files, traversal attempts and isolated progress. Run two real sessions against the same film, restart the server, sign in again and check both saved positions. Confirm logout blocks the next range request.
- [ ] Time 20 authenticated library requests during playback with 1,000 indexed items on loopback. Investigate a median above 250 ms.

## P4. Finish the viewing flow

- [ ] Share login, library, player and resume screens through `pkg/ui`. Bind the P1 player to authenticated streams on each host. Keep video inside the player with working controls. Save progress periodically and on pause or exit. Clear resume on completion. Cancel outstanding work on logout.
- [ ] Test empty library, session expiry, server loss and retry. Document startup, account creation, local database placement, backup and restore, and the supported fixture format. Default to loopback. For a second device use an explicit private address behind trusted HTTPS with Secure cookies and restrict access to the local network. Keep the service off the public internet.
- [ ] Sign in as A on web, pause at 90 seconds, then resume on Linux within five seconds of that point. Sign in as B and verify a fresh start. Play concurrently, log out A and verify B can still seek. Repeat after restarting the server. Record local and LAN results separately.
- [ ] Repeat P1's first-frame probe over loopback and investigate more than one second of added median startup time.

## Mobile follow-up

Blood lists [Android and Apple compilation targets](https://github.com/anomalyco/blood/blob/2be9cb629007127ce459b0fe6cb4359863f5cc9d/docs/targets.md). Test the same UI with [ui.android](https://github.com/anomalyco/blood/tree/2be9cb629007127ce459b0fe6cb4359863f5cc9d/pkg/ui/android) and [ui.ios](https://github.com/anomalyco/blood/tree/2be9cb629007127ce459b0fe6cb4359863f5cc9d/pkg/ui/ios) before considering [Blood Native](https://github.com/erkamyaman/blood-native), which uses Expo and Fabric. Verify touch seeking, rotation, backgrounding and audio focus on devices. Compiler targets alone do not prove mobile playback.
