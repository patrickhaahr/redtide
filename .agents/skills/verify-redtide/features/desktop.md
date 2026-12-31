# Local desktop

## Sub-features

Folder selection, indexing, cached artwork, direct playback, local history and switching to a shared server. Limit a run to 30 minutes. Use synthetic media and an isolated profile.

## How to get to it

On x86-64 Linux with Wayland and Vulkan, run the following in Nushell from the repository root. Start the regular build check first.

```nu
devenv shell -- just desktop showcase fixture-series
let work = (mktemp -d -t redtide-local.XXXXXXXX)
let profile = ($work | path join redtide)
let media = (pwd | path join out showcase)
with-env {XDG_STATE_HOME: $work, XDG_CONFIG_HOME: ($work | path join config)} {
    devenv shell -- ./out/redtide
}
```

## Driving it

1. Choose **Choose folder**, open the absolute showcase path and select **Add this folder**. Choose **Keep everything local**. Check the movie and show shelves, posters, two episodes of Coast and the cast and rating on Afterlight. Select **Search** and type Iris Vale. Clear the query.
2. Select the folder icon, then add `out/verification/library` by absolute path. Play the moving test pattern, change audio and subtitles, seek and pause. Close during playback. Reopen with the same profile. Check **Continue watching**, resume, finish and confirm the resume point clears. Press the mouse side buttons through a category, a title and a fullscreen video. Back must leave fullscreen, forward must reopen each page and both must stop at the ends. On Wayland use a headless Sway with a held virtual pointer and `swaymsg "seat seat0 cursor press BTN_SIDE"`. Hover the featured pictures, a card at the left edge and an episode. Each cover must grow without being cut off. Run with `WAYLAND_DEBUG=client` and expect `set_shape` 4 over buttons, 9 over text fields and 1 elsewhere.
3. Cancel a removal and verify nothing changed. Remove a folder and add it back. Check history and file hashes. Rename only a disposable copy of a folder while the app is closed, then refresh with it absent and after restoring it. Check that offline entries recover.
4. With the window closed, check that no associated scanner, media tool, listener or player remains. Inspect the database in read-only mode. Expect no account or session tables. The local profile should be private.
5. For source changes use the separate [temporary server](../SKILL.md). Launch with the test port in place of `--local`. Switch from sign-in, settings and a connection failure to **Local folders**. Switch back through the folder icon, then **Connect to server**. Check the port, the window size and independent histories.

```nu
^stat -c '%a %n' $profile
sqlite3 -readonly ($profile | path join player.sqlite) ".tables"
with-env {XDG_STATE_HOME: $work, XDG_CONFIG_HOME: ($work | path join config)} {
    devenv shell -- ./out/redtide --local $media
}
```

## Managed desktop

Evaluate the [Home Manager example](../../../../deploy/nix.md#home-manager) with a disposable user and the absolute fixture directory. Set lookup and autoplay to false. Link its generated JSON at `$work/config/redtide/config.json` and use the isolated environment above. Check that the library loads without setup, folder edits and source switching are absent, and the managed settings match. Change a subtitle color, remove the link, then reopen. Check that the saved color survives and the lookup choice and editable controls return. Repeat with server mode and the temporary server URL. Sign in and out and verify the source stays pinned. With only enable set, expect no managed file.

## Online lookup

Use only the [public poster fixtures](library.md#poster-checks) in a separate private profile. After **Add this folder**, check that **Posters and metadata** asks before the first scan. Check that the mark, heading and privacy text are centered and the two buttons are the same height. Close the app without answering. Reopen, select **Keep everything local** and check for zero automatic provider requests. Reopen once more and verify the question stays gone. Select the folder icon, enable the switch and return to the library.

Repeat in a fresh profile with the fixture path passed after `--local`. Select **Enable automatic lookup**. Verify the cover and episode titles update without reopening the app. Check that the enabled desktop leaves a disabled server alone. Verify a warm rescan and a restart without provider access reuse the saved posters and details. Turn it off again and check that cached content still appears and new files stay local. Keep lookup off for the showcase and personal media.

For cancellation, pause the test desktop's own curl child during an automatic request on a cold profile. Close the window while the request is stalled. Both processes should exit within a second and no partial result should be stored. Resume the test child if it survives. Relaunch the profile and verify the interrupted title is retried.

## Gotchas

Use a fresh private directory for each independent run. Verify startup with a saved library while a slow folder is being scanned. Opening a title and saving progress should work during the scan. Verify the Nix wrapper also finds FFmpeg and ffprobe outside a development shell. Keep generated clips, profiles and captures under ignored output or the temporary directory.
