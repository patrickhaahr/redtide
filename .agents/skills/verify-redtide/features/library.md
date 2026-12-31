# Library and search

## Sub-features

Home and movie collections, search, movie details, shows by season, watch status, refresh and folder availability.

## How to get to it (user POV)

Sign in, browse Home, select Movies or Shows, then open a title. The magnifying glass opens **Search library**. Select the Redtide logo to return home. Select the profile icon, then **Refresh settings** and go back to refresh a server library. Continue watching shows unfinished videos. Recently added shows the 20 newest titles.

## Driving it with Ardia

At desktop and phone widths, select **Search** and type Orbit one letter at a time. Verify focus stays in the field and the result opens a film with a poster, backdrop, release date and plot. Clear the query, verify input focus, then press Escape. Repeat with **Close search**. The magnifying glass, tabs and profile button must not move when the field opens or closes. Around 1000 px the field covers the tabs. Elsewhere, select the active tab again to search every type. The header stays in place on movie and show pages. In a browser, use the back and forward buttons (`page.goBack`, `page.goForward`) through a tab, a genre, a title, playback and Settings. Each step should restore that page. Leaving playback must stop the video. Open Coast through Shows. Expect two regular episodes. Add a second season and enough distinct films in a disposable second root to check season switching and shelf paging. Toggle the check mark button, labelled Mark watched, and refresh to verify it stays red.

For genres and file facts use the [showcase](../../../../design/README.md) plus one disposable 10-bit clip with `-vf setparams=color_trc=smpte2084`, 5.1 audio, two audio languages and a `.da.srt` sidecar. Check the info page for running time, genres, `4K · HDR · 5.1` and the **Audio** and **Subtitles** buttons. Choose the second audio track and a subtitle there, press Play and confirm the player menu shows both choices. Under Movies and Shows, select the page title, then **Genres**. Expect one row per genre, with a title repeated in each of its genres and every poster drawn. Open a genre and a title, then press Escape three times and expect the genre, the rows and the full list. Restart and confirm `media.facts` is unchanged. A corrupt file stays listed without facts.

At desktop width, press Right and check that the next wide image and title replace the previous pick. Click a neighboring poster and expect its details page without playback. Hover over a cover and expect it to grow by up to 9% like the focused cover on a TV, without hiding its title, and shrink when the pointer leaves. Verify that a poster shown in both rows loads once. Select the profile icon, then press Escape. The page underneath should stay put.

On Home, let the [showcase](../../../../design/README.md) rotate every seven seconds. Check that the eight picks wrap to Afterlight without another backdrop request. Hover over the wide picture for ten seconds and expect it to stay. Swipe, open the picture, then go back to the same pick. Scroll down for eight seconds and return. Check the same pick and a fresh interval. With reduced motion on, expect manual navigation only.

For **Recently added**, copy the showcase folders into a disposable root one second apart, in an order that differs from the alphabet. Expect the last copy first, one card per show and the row between Continue watching and Movies. The date is `media.changed_ns`, the file's change time, because a new device number gives every file a new media ID. Page the row, select its title for the full list, then go back to the same page of the row. Copy a new episode of the oldest show, refresh and expect that show first. A title in several rows must load its poster once.

Start with a second folder supplied before the port. Hide and show that folder in Settings. Rename only that scratch folder, rescan, and check offline entries cannot play. Put it back and confirm that refresh recovers the original progress.

Delay the rescan while scrolled down Movies. Keep the covers and scroll position in view and check that a second refresh cannot start. Fail the request and retry. Search and open a title during the retry. If its position in the response changes, the same movie should remain open. On a 401 the cached library must disappear.

Hold a manual rescan for 20 seconds and play Orbit. Check that the movie advances past 15 seconds and that Back requests the latest library. Repeat the interruption with Settings, Edit poster, Mark watched and Sign out. None should wait for the scan. Use a disposable library for these checks.

## Poster checks

On a private copy of the fixture, add a JPEG, PNG or WebP beside the movie and reference it by relative path from its NFO. Check that the signed-in poster URL returns `image/webp` and decodes to 480 × 720 on both a cold and warm cache. Check the same for a title with only a frame preview. Open the pencil, labelled **Edit poster**, as ava, upload a different image in a browser and confirm the new cover survives a restart. Cancel the picker and try an invalid image. Both should leave the last saved cover intact. Restore the default and verify that the local image returns. Check that lou sees the shared artwork without any edit controls or access to the admin routes.

For an upgrade, use the version 11 server to save a poster and a manual override on a synthetic title. Stop it and start the new server with automatic lookup off. Check that the adjacent `.v11.bak` still has the JPEGs. Both layers must become WebP in `posters.bytes` with the same metadata. Check that a second start leaves their bytes unchanged and restoring the default exposes the converted automatic match.

For online verification use only public sample titles in a separate disposable library. Give the fixture movie the title Inception and year 2010 and use Sherlock and 2010 in the show NFO. Leave `REDTIDE_AUTO_POSTERS` unset. Sign in as lou and verify the question is absent. Sign in as ava in two sessions. Choose **Keep everything local** in one. Attempt **Enable automatic lookup** in the other. Check the 409 response, the displayed saved choice and zero provider requests. Restart and confirm no further prompt. Repeat in a fresh install and drop the response after a successful save. Expect the client to read the saved policy before showing any new choice.

As ava, check **Settings → Server → Posters and metadata**. Enable it and check the existing library without triggering a rescan. Expect one match per title, a single series cover shared by both episodes, and distinct episode names and plots. Check that local NFO fields survive. Disable and restart, then compare the details, WebP bytes and timestamps again. Confirm explicit configuration locks either value and removing it restores the saved preference. On a phone layout and desktop, search by title and by `tt1475582`, select a different series poster and confirm both episodes change. Verify **Restore default** and the same session after restart. Disable automatic lookup for other fixtures.

For the TMDB upgrade, start the new server on a version 16 library with earlier matches. Old details and covers stay visible until `title_id` changes from `tt…` to `movie/…` or `tv/…`. Set `checked` back 151 days on a selected poster and expect a refetch with lookup on. Set it back 181 days with lookup off, restart, and expect the automatic cover. An uploaded poster of the same age survives.

Backdrops download in the background after details. Check `select photo,length(bytes) from backdrops`, then that `/api/backdrop/{id}` returns `image/webp` at 1280 × 720 for a matched title, the same image for each episode of a series, local fanart when present, and a JPEG video frame for an unmatched title.

Hold the initial poster details request, enter a different title and submit Search. Release the request and confirm the search uses the typed query. Hold a selection request and verify the preview takes the place of the old cover immediately. Return a 409 and check that the original cover and choices are restored. Retry the choice and confirm it persists. The selected preview should stay visible without a second image request. Unrelated covers and episode frames should still be cached. For series artwork, compare the saved images for two episodes as the other viewer.

## Mobile web scrolling

Use a private library with at least 24 movies. Enable touch before loading the page at 390 × 844. On Movies, drag from a poster, hold still for 200 ms and release. The poster should stay put. Flick up and check that the cards keep moving after release, then slow to a stop. Tap during the glide to stop without opening a title. Tap again to open the visible card and use Back to restore the row. Search for Orbit and expect the results to start at the top.

Keep the header fixed while the cards move. Open search and verify the field also stays fixed. Compare a fully visible card’s change in position with the change in `#scroller.scrollTop`. Check the first and last rows, rotate the viewport and repeat in Settings. At 180 px of remaining height above a landscape keyboard, swipe to reach Sign in. Drag the playback position in landscape and verify that the video seeks without scrolling. On a touch laptop, one mouse wheel step should move the list just once.

On an idle Movies page with poster images, record scroll events, image loads and batches of `aria-label` mutations under `#controls` while scrolling through new rows. Each scroll position should update the controls once. Loaded posters should appear without another update to the controls. Repeat with CPU throttling to check frame pacing.

On a 390 × 844 phone viewport with 120 movies, start with an empty client cache and disable the browser HTTP cache. On Home, wait without scrolling. The visible covers and backdrop should load first, followed by up to two low-priority requests at a time until 20 posters are ready. Covers visible in Recently added and one upcoming backdrop from the rotation come on top of those 20 posters. On wide screens the 20 include the next poster entering the featured row. Opening Movies should need no additional poster requests. With mixed shelves, count both shows and movies in that budget. Opening a poster search must never prefetch remote candidates.

Remember the first four image elements. Scroll to the last row in steps of 300 px and back. The original four must be visible on the first frame back with no new image loads or poster requests. Delay one background response while scrolling it into view and away. It must remain hidden on completion and reappear without another request. A failed cover should allow other requests to proceed and retry on visible reentry.

Scroll through at least 100 movies. The list should grow without a button and end with every title listed once. Open a title near the end and go back. The list should return to the same row. Only visible images and at most 64 hidden images should remain on the web. Scroll back 40 titles and check for immediate reuse. Refresh and verify that an administrator's new artwork replaces the old image. Sign out during prefetch and release delayed responses. Confirm that no artwork remains in the document and no queue restarts. Sign in as a different viewer and verify that Movies starts at the top. On Linux, scroll a full page both ways and visit Settings. Check that returning doesn't request the same covers again. Opening the player must release the gallery textures.

## Gotchas

Duplicate copies with identical identities collapse into one entry. Use different media for distinct films. A marked root needs the marker plus movies and shows subdirectories. Never simulate a disconnect on the household share.

For cast photos use Inception (2010) and Breaking Bad (2008) in the same disposable library. Open each title at phone and desktop widths and check the names under round photos. Check `select count(*),sum(length(bytes)>0) from portraits`: only opened titles have photo bytes. Turn lookup off, restart and confirm opened photos still load. Check the TMDB logo and notice at the end of Settings and in **Manage local folders**.
