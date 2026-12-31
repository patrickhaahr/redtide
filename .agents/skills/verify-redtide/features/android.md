# Android

## Sub-features

Signed ARM64 packaging, touch scrolling, keyboard, authentication, TLS, native subtitles, suspension and playback recovery.

## How to get to it (user POV)

Install the appropriate APK, open Redtide, sign in, play Tidal pool, select subtitles, go Home and return to Redtide.

## Driving it with the Device panel

Use the SDK paths and commands in the [Android build guide](../../../../deploy/android.md). Build the emulator and HTTPS variants sequentially. Verify signatures and alignment separately. For local testing, forward device loopback 8787 to the scratch server with an unused reverse mapping. For HTTPS, install the normal build and verify it works with no reverse mapping. Use the bound device command for every launch, gesture and key. Capture the app through device_screenshot.

Pause and resume, check [both subtitle renderers](playback.md#subtitle-rendering), enter fullscreen, then background the app while playing and while opening. Verify audio stops, the saved time is stable, and the app returns paused. Reopen after an upgrade to test persistent authentication and the saved subtitle mode. Test the mobile browser separately.

Start Orbit at zero. Press Home immediately while the decoder opens. Return without pressing Play. If opening reached the player, expect the paused first frame of the test pattern at 0:00. Repeat at a saved position and confirm the clock and frame match that position.

## Public release

Install [the release build](../../../../deploy/releases.md) separately as `io.redtide.player`. Check the signing certificate against the previous release, verify APK alignment and check that a clean launch offers server setup. Test a malformed address, a failed connection, recovery, sign-in and restart against a disposable HTTPS server. Confirm you can change servers without sending the first session to the new host.

## Fullscreen

Start an episode in portrait and press **Fullscreen**. Expect landscape and hidden status and navigation bars in `dumpsys window`, even with rotation locked. The video should reach the top and bottom edges at once with the controls hidden. Tap the picture to show and hide them. They also hide after three seconds without a touch. Playback must continue through the rotation in both directions, although Android briefly takes the window focus away. After Home and a return the video stays paused with its controls showing. Check that the next episode stays fullscreen, and that Android Back, the button and the end of the last episode each restore portrait and the bars. Go Home and return, then exit. `mobile/android/native_activity.patch` implements the pinned host's empty fullscreen call. Dismiss Android's one-time hint on a fresh emulator. It pauses playback.

## Touch scrolling

Open Movies with at least 20 distinct fixtures. Record an upward swipe over a poster and follow a row in the recording. The row should follow the finger, coast beyond the drag and decelerate. The header should stay fixed.

On the 1080 × 2400 emulator, start each check at the first row. Test a gentle swipe with `gesture pan 290 1730 0 -160 260` and a fast flick with `gesture pan 290 1730 0 -450 180`. A fast flick alone can hide a dead stop on lift-off.

Use the bound `gesture path` command for a swipe that slows down. Keep x at 290 and use these (ms, y) samples with a 250 ms duration.

```text
(0, 1730) (55, 1695) (110, 1605) (165, 1515) (205, 1472) (232, 1461) (250, 1460)
```

Repeat with a final (480, 1460) sample and a 480 ms duration. The immediate release should travel visibly farther. The held drag should stop at 270 px. Check a deliberate reversal and both ends of the page. Tap during a glide to stop it, then tap again to open the movie. Check that horizontal seeking still works.

Run these checks on the APK after a Blood upgrade. The scene tests supply the release event themselves. Blood 0.0.28's NativeActivity drops finger-up after a drag and all sideways movement. The build applies `mobile/android/native_activity.patch` to the staging copy to forward both, and fails if the patch no longer fits. Drop the patch once the pinned host forwards them. The host currently passes a constant false for reduced motion.

## Page swiping

Home, Movies, Shows and Continue sit side by side in that order. `client/app/pager.blood` draws the neighbouring page and `mobile/android/keyboard/scroll.blood` tracks the finger. Start on Home and record `gesture pan 850 1700 -650 20 250` three times, then once more on Continue. Expect one page per swipe, both pages moving together in the recording, and a spring back at the end. Return with `gesture pan 230 1700 650 0 250`. A slow `gesture pan 500 1700 -250 0 900` should spring back. Reverse a swipe before lifting and expect the original page. Touch a moving page to stop it and check that no title opens.

On Home, a swipe that starts on a shelf's thumbnails slides that shelf by pairs and leaves the page and the other shelves alone. A hard flick crosses several pairs, both ends spring back, and the content below keeps its height. Headings, the featured text and gaps turn the page, and so does a shelf with nothing more to show. Flick a shelf and scroll down at once to check that it finishes settling. A sideways swipe on the featured Home cover slides the cover and its title together to the next or previous pick, and a small drag springs back. Search, title pages, settings and the player do not change page. Check that vertical scrolling and horizontal seeking still work.

## Thumbnail reuse

Use the [cold library setup](library.md#mobile-web-scrolling) with full-size 480 × 720 posters. Count requests with a loopback proxy that logs only paths. Start on Home, open Movies and check that the first 20 posters are ready without scrolling. On a fresh page, delay responses by two seconds, swipe several rows forward and immediately reverse direction. Let the covers fill in. Each successful cover should have one request.

Scroll past 40 titles, return to the top and record it. Check the edges of the viewport frame by frame for brief placeholders, including the first six posters on the return trip. Scroll through 120 titles and back over the last 40. With small WebP files the return should download nothing. Android keeps up to 20 decoded thumbnails, 64 encoded thumbnails within 12 MiB and 16 MiB of renderer images. Older entries can be evicted. Verify that sign-out during a delayed load clears the gallery.

## Gotchas

Builds share a private signing key and staging area. Do not remove an existing device mapping or another session. Skip and report hardware coverage if a compatible authorized device is unavailable. Signature verification alone does not demonstrate playback.
