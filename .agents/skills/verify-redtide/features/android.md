# Android

## Sub-features

Signed ARM64 packaging, touch scrolling, keyboard, authentication, TLS, native subtitles, suspension and playback recovery.

## How to get to it (user POV)

Install the appropriate APK, open Redtide, sign in, play Tidal pool, select subtitles, go Home and return to Redtide.

## Driving it with the Device panel

Use the SDK paths and commands in the repository README. Build the emulator and HTTPS variants sequentially. Verify signatures and alignment separately. For local testing, forward device loopback 8787 to the scratch server with an unused reverse mapping. For HTTPS, install the normal build and verify it works with no reverse mapping. Use the bound device command for every launch, gesture and key. Capture the app through device_screenshot.

Pause and resume, check [both subtitle renderers](playback.md#subtitle-rendering), enter fullscreen, then background the app while playing and while opening. Verify audio stops, the saved time is stable, and the app returns paused. Reopen after an upgrade to test persistent authentication and the saved subtitle mode. Test the mobile browser separately.

Start Orbit at zero. Press Home immediately while the decoder opens. Return without pressing Play. If opening reached the player, expect the paused first frame of the test pattern at 0:00. Repeat at a saved position and confirm the clock and frame match that position.

## Touch scrolling

Open Movies with at least 20 distinct fixtures. Record an upward swipe over a poster and follow a row in the recording. The row should follow the finger, coast beyond the drag and decelerate. The header should stay fixed.

On the 1080 × 2400 emulator, start each check at the first row. Test a gentle swipe with `gesture pan 290 1730 0 -160 260` and a fast flick with `gesture pan 290 1730 0 -450 180`. A fast flick alone can hide a dead stop on lift-off.

Use the bound `gesture path` command for a swipe that slows down. Keep x at 290 and use these (ms, y) samples with a 250 ms duration.

```text
(0, 1730) (55, 1695) (110, 1605) (165, 1515) (205, 1472) (232, 1461) (250, 1460)
```

Repeat with a final (480, 1460) sample and a 480 ms duration. The immediate release should travel visibly farther. The held drag should stop at 270 px. Check a deliberate reversal and both ends of the page. Tap during a glide to stop it, then tap again to open the movie. Check that horizontal seeking still works.

Run these checks on the APK after a Blood upgrade. The scene tests supply the release event themselves. Blood 0.0.25's NativeActivity filters out finger-up after vertical drags, so the build removes that filter from the staging copy. Drop the build adjustment once the pinned host forwards drag releases. The host currently passes a constant false for reduced motion.

## Thumbnail reuse

Use the [cold library setup](library.md#mobile-web-scrolling) with full-size 480 × 720 posters. Count requests with a loopback proxy that logs only paths. Start on Home, open Movies and check that all 20 posters are ready without scrolling. On a fresh page, delay responses by two seconds, swipe several rows forward and immediately reverse direction. Let the page fill. Each successful cover should have one request.

Visit page two, return to page one and record a full scroll down and back. Check the edges of the viewport frame by frame for brief placeholders, including the first six posters on the return trip. Visit six pages and return two pages. With small WebP files there should be no downloads on those two return visits. Android keeps up to 20 decoded thumbnails, 64 encoded thumbnails within 12 MiB and 16 MiB of renderer images. Older entries can be evicted. Verify that sign-out during a delayed load clears the gallery.

## Gotchas

Builds share a private signing key and staging area. Do not remove an existing device mapping or another session. Skip and report hardware coverage if a compatible authorized device is unavailable. Signature verification alone does not demonstrate playback.
