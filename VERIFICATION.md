# Redtide release verification

Use the [verification guide](.agents/skills/verify-redtide/SKILL.md) to reproduce these checks with generated media.

Remaining manual checks include reviewing the clients with the owner, listening on physical speakers, and testing playback over private HTTPS and interruptions from calls on the final Android build.

## Pulse and local desktop on 2026-12-29

The [desktop journey](.agents/skills/verify-redtide/features/desktop.md) used private profiles, generated videos, a headless Wayland display, software Vulkan and a virtual audio sink.

| Check | Observation |
| --- | --- |
| Builds | Blood 0.0.25 passed 217 tests with verdict caching disabled and zero lint findings. The standalone playback archive passed 13 tests. The Nix package and service checks passed. The isolated APK build passed 12 tests, signature verification and 16 KiB alignment. |
| Local playback | The packaged player opened a pasted path, read cast and ratings, found both films starring Iris Vale and played MP4 and MKV files directly from disk. Afterlight resumed at 30.7 seconds after closing the app. Completion cleared the resume point. The desktop database had no account or session tables. |
| Folder recovery | Two roots held 12 videos. Renaming a read-only test folder simulated a missing drive. Refresh recovered it with progress intact. Removing and re-adding it preserved the same record. Embedded English ASS and external Danish SRT both rendered. Media hashes stayed unchanged. |
| Process lifetime | Traced local sessions made no IPv4 or IPv6 connections and opened no listeners. The player and media helpers exited on close. The Nix wrapper found FFmpeg and ffprobe outside the development environment. |
| Shared library | The packaged Linux client paused at 56.67 seconds and mobile Chromium resumed at 56.68. A second account had independent progress. Retry recovered after a test server restart. Ardia resumed the moving fixture and saved progress on pause. |
| Layout | Checked movie and episode pages in Chromium at 320, 360 and 390 pixels wide, 844 × 390 landscape and 1440 × 940 desktop. Checked Linux source switching at two window sizes. |

This run did not exercise a physical display, speaker output or an Android device.

## Household release on 2026-12-28

| Check | Observation |
| --- | --- |
| Release build at `adc1491` | All 145 tests passed with the verdict cache disabled and zero lint findings. Each Android variant passed four keyboard tests, v3 signature verification and the 16 KiB alignment check. The private HTTPS download matched the signed phone APK byte for byte. |
| Accounts and viewing | Ardia, Linux and Android resumed shared progress. A second account stayed separate. Revoking a device, changing a password, disabling a viewer, recovering after an outage and rejecting an older paused client's save all worked. |
| Controls | Switched audio and subtitles, adjusted caption timing and tested fullscreen, speed, mute, quality caps and rapid seeks. Verified the six-second countdown, autoplay and watched indicators. The Android emulator returned from Home with the paused picture both at zero and at a saved position. |
| Sustained playback | A 20-minute 20-second browser run reached watched state with two dropped frames. Concurrent direct and converted FFmpeg readers decoded 12,200 and 12,190 frames with no reported errors or drops. The converted reader started one second in. A Linux stereo stream reached PipeWire at 48 kHz, idled on pause and resumed. |
| Recovery | The schema 3 to 8 upgrade preserved all 2,232 existing media identities and three saved positions. The read-only share supplied 195 new items. A separate restore of the daily snapshot passed SQLite integrity and foreign key checks with the same history and no sessions. |
| Private service | The browser stayed signed in after reload and the final emulator build opened the mounted library. Authenticated MP4 and MKV ranges matched the originals at two offsets. Unauthenticated requests returned HTTP 401. A real 1080p HEVC file yielded decodable H.264 and AAC through private HTTPS at 720p and after a seek to 80% at 480p. Both conversions used VA-API. |

## Household performance on 2026-12-28

The server comparison used seven alternating runs per build and workload on a 32-thread Linux host. The baseline was `219a149` and the candidate was `8737c75`. Each run started with an isolated database and 2,427 generated videos. Two sessions requested 32 posters while the clients read the library, checked sessions and wrote progress. A third viewer opened a 1080p MKV at 4.1 seconds with the second audio track and a 720p cap. Startup measures the time from the metadata request to the first complete, independently decodable video segment on loopback. Browser presentation and network travel to another device take additional time.

| Median across runs | Before | After |
| --- | ---: | ---: |
| Startup with shared cold posters | 448 ms | 173 ms |
| Startup with disjoint cold posters | 445 ms | 209 ms |
| Startup with cached posters | 177 ms | 156 ms |
| Startup without artwork traffic | 167 ms | 150 ms |
| Library read p95 with shared cold posters | 147 ms | 10 ms |
| Progress write p95 with shared cold posters | 160 ms | 13 ms |
| All shared cold posters | 483 ms | 380 ms |
| All disjoint cold posters | 514 ms | 524 ms |

All 56 runs passed. Each build delivered 672 JPEGs and 112 video segments. Four frames per run were independently decoded and matched across builds. All 448 progress updates succeeded. Cold posters use a bounded queue and duplicate requests share one render. A separate fingerprint-checked cache avoids repeated probes.

With two other conversions active, 35 of 35 immediate replacement seeks succeeded, up from 15 of 35. A fourth simultaneous stream still received HTTP 503 within 655 ms. The first library response included all 2,427 titles on seven consecutive restarts.

Seven paired 4K runs at 1440 × 940 on Linux compared the native renderer with and without sizing frames to the display. Median peak memory fell from 686 to 532 MiB and CPU from 2.57 to 1.95 cores. First frame stayed near 358 ms. The same 1080p test saw a smaller memory improvement. These are measurements from a headless Wayland session with software graphics.

After `dc288dd`, paused 1080p playback used 1.6% of a CPU core, down from 9.2%. Main-thread voluntary context switches fell from 119 to 3 per second. A paused seek still showed its target in about 84 ms and saved by the next checkpoint. Android stopped requesting frames when the paused picture, subtitles and saved position were ready. The six-second countdown now begins at the end of the episode.

With four native artwork workers at `adc1491`, seven visible posters took a median 290 ms after Play appeared, down from 997 ms without caching. With a warm disk cache the time fell from 148 to 49 ms. All 28 samples showed the same image content. Peak client memory during a cold load increased from 224 to 230 MiB.

A nine-second injected directory stall left the healthy folder playable within 1.2 seconds in either order. The server walks at most four folders at once and serializes database updates. A blocked kernel read can still occupy a walker until the filesystem responds.

See the [performance procedure](.agents/skills/verify-redtide/features/performance.md) for the workload, timing boundaries and correctness checks.

## Results on 2026-12-27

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

## First Android release on 2026-12-28

| Check | Observation |
| --- | --- |
| Clean build | All 78 main tests ran and passed with zero lint findings. Built the server, Linux desktop and WebAssembly bundle. The Android workspace passed both keyboard tests and produced a v3-signed ARM64 APK. The clean build reproduced both native libraries byte for byte. Signature verification, 16 KiB alignment and the private download comparison passed. |
| Private service | The user service started with a read-only network mount. A second host retrieved the library, a JPEG and an exact byte range over HTTPS. The same range returned HTTP 401 after logout. SQLite reported a clean integrity check. |
| Mobile web | Ardia showed the real library at phone width, decoded audio and video from a movie and an episode, and displayed the landscape player. Touch tests in Chromium covered 320, 375, 390, 430 and 844 pixel widths. An MKV seek past one hour resumed at the saved position. |
| Playback and isolation | Two temporary accounts kept separate positions across a server restart. Restoring a SQLite backup preserved their positions of 65.100 s and 0.573 s on the same MP4. Tests also covered converted MKV, delayed subtitle end, failed decoding, blocked autoplay, retry, fullscreen, back and replay. |
| Android emulator | The API 35 Google APIs x86-64 image ran the ARM64 APK. In the translated process, Blood 0.0.25 selected the x86-64 directory flag when reading Android's certificate store. The open failed with EINVAL. The [local build and port forward](deploy/android.md#run-the-android-emulator-locally) reached the same server through loopback. |
| Native playback | The emulator showed moving frames from the fixture, paused at 7.542 s, sought to 91.750 s and resumed. Android reported audio frames delivered to AudioTrack. Two accounts saved independent positions of 93.708 s and 1.750 s. After reconnecting to the live service, the app displayed the mounted library and thumbnails. |
