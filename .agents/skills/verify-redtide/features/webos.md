# LG webOS

## Sub-features

Homebrew Channel repository, generated package, startup page, remote navigation and support for old Chromium.

## How to get to it (user POV)

Follow [the TV guide](../../../../deploy/webos.md). Open Redtide on the TV, sign in with the remote, play a title, seek, choose subtitles and press Back until the app closes.

## Package

Fetch `/webos.json` and `/webos.ipk` with `Host` and `X-Forwarded-Proto: https`. Compare the SHA-256. Run `ares-package -i` from `@webos-tools/cli` on the package. Unpack it and check that `server.js` holds the HTTPS address. Dates before 1980 fail to install on webOS 5.

For the [GitHub release](../../../../deploy/releases.md), check that the IPK has an empty server string and its version matches the release tag. Open the unpacked launcher from disk in an isolated profile. Reject HTTP, credentials, paths and a repository without Redtide. Recover from an unreachable address. Connect to a temporary HTTPS Redtide server with Down and OK, reopen and verify automatic connection. Reopen again and press Up to change the saved address. After publication check the raw master feed against the downloaded IPK hash.

## Old browsers

webOS 5, 6 and 22 use Chromium 68, 79 and 87. Chromium snapshots of these versions run headless and accept DevTools input. Set a user agent containing `Web0S` to enable remote control. Serve over HTTPS, because session cookies are `Secure`. Snapshots lack H.264, so substitute a VP9 copy for `/api/play/` responses.

Open the unpacked `index.html` from disk and drive every step with key codes: arrows 37 to 40, OK 13, Back 461, Play 415, Pause 19, Stop 413, Rewind 412 and Fast forward 417. After each step read the focused label. Opening a title should focus Play or Resume. Back should restore the item it came from. At the first screen it should call `PalmSystem.platformBack`. Hide the document during playback and expect a pause.

`client/web/link.sh` rewrites SIMD and other instructions that Chromium 68 lacks. The web build cannot link `std.num.parse_f64`, so call the browser's `parseFloat`. `client/web/inter.woff2` has no `HVAR` table, which makes Chromium 68 space letters incorrectly.

## Real TV

With root SSH, forward the TV's port 9998 to reach the DevTools inspector of the running app. Profile there, because a desktop is far faster. Measure from a key press to the second animation frame.

LG limits app graphics to 1920x1080 and shows video at full 4K. The package asks for 1920x1080. The page has a 1280x720 layout with a zoom of 1.5. A larger canvas looks no sharper and makes each key press take over a second.

The TV plays Matroska and MP4 files directly when `info.tv` is true. Other files arrive as MPEG-TS, because webOS ends a fragmented MP4 stream after the part it has received. Let every playback check run past 20 seconds. Cover a direct file, a DTS file and burned subtitles.

Each scroll repaints once at the target. The browser then slides `#reel` there while `#crown` holds the header and `#trail` holds the text that scrolled away. Freeze the animation halfway and look for gaps, jumps or a header that moves. A scrolling key press should start moving within 200 ms. Copying posters or the header into a canvas on every press costs up to 700 ms more.

The focused card grows and shows its title and year. Pointing at a card with the Magic Remote focuses it without scrolling. Other cards show only their image. While a video plays, Up hides the controls at once. Loading a video shows its backdrop. Settings opens with placeholders the first time and with the last known content after that.

The `audioTracks` list has no `item()`, so index it. After playback starts, press Back once. A dead Back key means the page crashed.

`luna-send -n 1` prints nothing over SSH. Use `luna-send -i` and stop it after the reply.

A browser cannot verify hardware decoding, HDR, surround sound or TV memory limits. Report those separately after a check on a real TV.
