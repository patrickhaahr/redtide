# Android

## Sub-features

Signed ARM64 packaging, keyboard, authentication, TLS, native subtitles, suspension and playback recovery.

## How to get to it (user POV)

Install the appropriate APK, open Redtide, sign in, play Tidal pool, select subtitles, go Home and return to Redtide.

## Driving it with the Device panel

Use the SDK paths and commands in the repository README. Build the emulator and HTTPS variants sequentially. Verify signatures and alignment separately. For local testing, forward device loopback 8787 to the scratch server with an unused reverse mapping. For HTTPS, install the normal build and verify it works with no reverse mapping. Use the bound device command for every launch, gesture and key. Capture the app through device_screenshot.

Pause and resume, check [both subtitle renderers](playback.md#subtitle-rendering), enter fullscreen, then background the app while playing and while opening. Verify audio stops, the saved time is stable, and the app returns paused. Reopen after an upgrade to test persistent authentication and the saved subtitle mode. Test the mobile browser separately.

Start Orbit at zero. Press Home immediately while the decoder opens. Return without pressing Play. If opening reached the player, expect the paused first frame of the test pattern at 0:00. Repeat at a saved position and confirm the clock and frame match that position.

## Gotchas

Builds share a private signing key and staging area. Do not remove an existing device mapping or another session. Skip and report hardware coverage if a compatible authorized device is unavailable. Signature verification alone does not demonstrate playback.
