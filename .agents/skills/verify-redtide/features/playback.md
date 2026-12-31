# Playback

## Sub-features

Direct MP4, Matroska conversion, alternate audio, caption timing, pause and seek, rate, volume, fullscreen, watch state and next episode.

## How to get to it (user POV)

Play Orbit from Movies. Open Coast in Shows, then play Tidal pool. Use Subtitles or Playback settings in the player.

## Driving it with Ardia and Linux

Check that Orbit with Auto uses /api/media/ and that Tidal pool uses /api/play/ in the browser. Confirm moving video and increasing elapsed time. Pause, select Danish audio, set quality to 480p and switch captions between English and Danish. Read the line on the frame and check that Later moves the cue by 100 ms. Use M, J, K, L and F. A seek must preserve the video time, audio selection and pause state. After a long pause, resume playback.

While paused early in Tidal pool, tap **+10 s** five times less than 100 ms apart. Expect one new stream, a 50-second jump and a paused frame. Play and do the same with **-10 s**. Check the clock advances and the player never shows Retry. Seek again and immediately go Back. The library must stay visible and offer Resume at the chosen position.

On Linux resume Tidal pool at 31 seconds with the English track. Expect Into the water immediately. Switch to Danish and expect I havet. Check another account has separate progress. At the end, cancel the countdown once and then choose Next episode. Repeat with autoplay enabled. Verify watched state and that the second episode starts at the beginning.

Check the control bar on each client. **Fullscreen** is the last button in the bottom bar, or beside Play in the portrait phone layout. While a video plays, wait three seconds without input. The bar, title and pointer should disappear and the picture must keep its size. Move the pointer, press a key or tap to bring them back. They stay up while paused or while a menu is open. Captions rise above the bar and drop back when it hides, also while paused.

Leave a paused movie untouched for ten seconds. Press **+10 s** and check for a new still frame and a changed SQLite checkpoint within the next five seconds. Try fullscreen, resume and pause again. For an episode with autoplay enabled verify the countdown starts at six when the episode actually finishes. Only the next episode may begin after it reaches zero.

## Subtitle rendering

In the browser, Linux player and Android emulator, open **Subtitles**. With **Auto**, English ASS must report **Server burn-in** and show **Into the water**. Danish SRT should report **Client** and show **I havet**. Force the opposite renderer for each. Restart the client and confirm the saved mode follows the account. Switch accounts to confirm isolation.

Check the browser video source. A burned track uses `/api/play/{id}/{start_ms}/{audio}/{height}/{subtitle}/{delay_ms}` without a text track. In Client mode the browser fetches `/api/subtitle/{id}/{subtitle}`. The menu should hide image-based tracks that the browser cannot render locally. With a paused burned stream, press Later five times at 200 ms intervals. One replacement stream should open after the last tap at +500 ms. Press Later then Earlier within that delay and expect no new stream. Repeat while playing and verify the clock advances through the burst.

With a read-only network share, use a temporary database and seek into a long Matroska video with an embedded ASS or PGS track. Alternate seven paired seeks at zero and −100 ms. Time the first complete segment on each request. Earlier should not add a full second to warm seeks. Decode the first frame just inside a known cue and confirm moving it earlier by 30 seconds still shows the cue at its adjusted time. Keep private media and file names out of test reports.

In the disposable library, add an `Orbit.en.forced.ass` file with only an ASS header and no cues. With English selected in Auto, open Orbit. Expect a warning and a moving picture without subtitles. Select the same broken track while paused. Check the picture stays paused at the same time and the next episode still uses the saved language. Remove the bad file afterward.

## Gotchas

The two synthetic audio tracks carry the same quiet test tone. Verify the selected track ID and URL separately from sound output. Test the fallback path with VA-API disabled as well as a supported GPU when changing conversion. A complete viewing test needs the server and client to agree on the end time.
