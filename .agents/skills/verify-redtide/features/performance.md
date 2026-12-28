# Performance

## Sub-features

Measure complete playback segments, displayed frames, checkpoint latency and concurrent library traffic. Use generated clips and disposable accounts. Keep the two binaries, client traffic, window size and fixtures fixed across seven alternating pairs. Record the revision and hashes, median, range, failures and completed work in `out/verification/`. Collect diagnostic traces in separate runs. Stop each QA run within 30 minutes.

## How to get to it (user POV)

Two viewers open Movies while a third selects the second audio track on a 1080p MKV and limits it to 720p. For native playback, pause a film, leave it still, advance ten seconds, wait for the checkpoint and resume. Repeat with uncached and cached posters.

## Driving it

1. Use FFmpeg test patterns with 24 fps H.264, a 48-frame keyframe interval, 4:2:0 and stereo AAC. Make one 36-second 1080p file at 6 Mbit/s, 32 independent copies, one MKV remux with two audio tracks, one 30-second 4K file at 20 Mbit/s and 2,392 two-second 320 × 180 copies. Check that the library contains 2,427 distinct available IDs.
2. Start each server run with a fresh copy of the account database, a new loopback port and an empty art cache. Wait for indexing and the daily snapshot. Open three sessions across two users. Issue two batches of 16 poster reads with six connections each. Repeat with overlapping IDs, disjoint IDs, cached overlapping IDs and no posters.
3. After 18 ms, start three concurrent sequences of eight requests each, spaced 24 ms apart. Read the other viewer's library, check the session and write ordered progress to the direct-play title. Include the library instance and increasing sequence number. Assert the last position in SQLite and verify the other viewer's progress stayed separate.
4. After 24 ms from the poster start, fetch `/api/info/{id}` followed by `/api/play/{id}/4100/2/720`. Stop timing after the first complete fragmented MP4 media payload. Decode a frame independently. Repeat the stream request at 13,200, 21,100 and 2,800 ms. The four frame hashes must differ by offset and match between builds on the same encoder. Decode every poster and verify the response is a complete 480 × 720 WebP. For older builds verify their original JPEG format. Report per-run p95s and the median first segment time.
5. On Linux use a 1440 × 940 Wayland window. Measure the first and last displayed posters from the appearance of Play. For playback, compare 1080p and 4K process CPU and peak RSS while requiring changing frame hashes. On pause, verify that the picture and SQLite position stay still. Sample CPU time and main-thread voluntary context switches over at least three seconds. Confirm a paused seek changes the frame, saves within the five-second checkpoint interval and resumes when pressed.

## Gotchas

The first segment reaches the client before presentation. Time a visible frame separately. A concurrent seek should replace its closing stream even when two other conversions are running. Confirm the three-stream cap still holds. Emulator CPU includes the entire virtual machine and does not measure phone battery use.
