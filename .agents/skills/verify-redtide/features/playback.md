# Playback

## Sub-features

Direct MP4, Matroska conversion, alternate audio, caption timing, pause and seek, rate, volume, fullscreen, watch state and next episode.

## How to get to it (user POV)

Play Orbit from Movies. Open Coast in Shows, then play Tidal pool. Use Subtitles or Playback settings in the player.

## Driving it with Ardia and Linux

Check that Orbit with Auto uses /api/media/ and that Tidal pool uses /api/play/ in the browser. Confirm moving video and increasing elapsed time. Pause, select Danish audio, set quality to 480p and switch captions between English and Danish. Read the line on the frame and check that Later moves the cue by 100 ms. Use M, J, K, L and F. A seek must preserve the video time, audio selection and pause state. After a long pause, resume playback.

On Linux resume Tidal pool at 31 seconds with the English track. Expect Into the water immediately. Switch to Danish and expect I havet. Check another account has separate progress. At the end, cancel the countdown once and then choose Next episode. Repeat with autoplay enabled. Verify watched state and that the second episode starts at the beginning.

## Gotchas

The two synthetic audio tracks carry the same quiet test tone. Verify the selected track ID and URL separately from sound output. Test the fallback path with VA-API disabled as well as a supported GPU when changing conversion. A complete viewing test needs the server and client to agree on the end time.
