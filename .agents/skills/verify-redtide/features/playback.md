# Playback

## Sub-features

Direct MP4, Matroska conversion, alternate audio, caption timing, pause and seek, rate, volume, fullscreen, watch state and next episode.

## How to get to it (user POV)

Play Orbit from Movies. Open Coast in Shows, then play Tidal pool. Use Subtitles or Playback settings in the player.

## Driving it with Ardia and Linux

Check that Orbit with Auto uses /api/media/ and that Tidal pool uses /api/play/ in the browser. Confirm moving video and increasing elapsed time. Pause, select Danish audio, set quality to 480p and switch captions between English and Danish. Read the line on the frame and check that Later moves the cue by 100 ms. Use M, J, K, L and F. A seek must preserve the video time, audio selection and pause state. After a long pause, resume playback.

While paused early in Tidal pool, tap **+10 s** five times less than 100 ms apart. Expect one new stream, a 50-second jump and a paused frame. Play and do the same with **-10 s**. Check the clock advances and the player never shows Retry. Seek again and immediately go Back. The library must stay visible and offer Resume at the chosen position.

On Linux resume Tidal pool at 31 seconds with the English track. Expect Into the water immediately. Switch to Danish and expect I havet. Check another account has separate progress. At the end, cancel the countdown once and then choose Next episode. Repeat with autoplay enabled. Verify watched state and that the second episode starts at the beginning.

Leave a paused movie untouched for ten seconds. Press **+10 s** and check for a new still frame and a changed SQLite checkpoint within the next five seconds. Try fullscreen, resume and pause again. For an episode with autoplay enabled verify the countdown starts at six when the episode actually finishes. Only the next episode may begin after it reaches zero.

## Gotchas

The two synthetic audio tracks carry the same quiet test tone. Verify the selected track ID and URL separately from sound output. Test the fallback path with VA-API disabled as well as a supported GPU when changing conversion. A complete viewing test needs the server and client to agree on the end time.
