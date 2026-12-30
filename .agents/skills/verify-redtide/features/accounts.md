# Accounts and administration

## Sub-features

Persistent sign-in, saved profiles, password changes, adding and disabling accounts, signing devices out, active playback, scan status and preferences.

## How to get to it (user POV)

Select the profile icon. Settings is one scrolling page. The Account, Devices, Users and Server tabs stay at the top, jump to their section and follow the scroll position. Under **Account → Subtitles**, change the look and check that the preview follows. Play a file with SRT and ASS tracks. The player's **Subtitles → Appearance** must show the same choice and change the picture at once. Burned ASS takes the color, keeps positioned signs and returns to its own design after **Reset**. Change **Rendering** and confirm that the player menu agrees. Confirmations and password forms open as a centered dialog that Escape closes. Use a second signed-in client to observe changes.

## Driving it with Ardia

Fill both sign-in fields with valid fixture credentials. Select the whole password, press Backspace and submit. The browser must remain signed out without sending the old password. Clear the username with the keyboard, retype both fields and sign in. In search, backspace the final character, including a non-ASCII character, and check that the full catalog returns.

With ava, add a third synthetic viewer. Sign in as that viewer using a separate profile. Play a video for at least six seconds and refresh Devices as ava. Confirm the title is visible while playing and clears after pause. Revoke the viewer's session and check its next request returns to sign-in. Test password reset, change and disabling and enabling the synthetic viewer. Verify lou cannot see the Users and Server tabs or sections.

Sign in to two clients as ava. Change quality in one and autoplay in the other, refresh and verify both. In two tabs sharing a cookie, save progress from one then mark watched in the other. Reload to verify completion. Try signing out while offline, then reconnect and reload. The signed-out browser must stay signed out.

## Saved profiles

As ava, open Settings and choose **Add profile**. The arrow returns to **Who's watching?** with ava still saved. Try a wrong password for lou, then the right one. Settings must list both with lou ringed. Switch to ava, reload and check that `/api/library` still answers as ava. Sign out: the chooser must offer only lou, before and after a reload. Block `/api/logout`, sign out of lou and reload. No profile may remain. Revoke a saved session from another device and pick it in an open chooser. It must ask for the password with the username filled in. On Linux and Android, restart the app after a switch.

## Gotchas

Only use synthetic users. A guest shares the media collection but cannot change other accounts. Changing the password can expire other sessions. The browser shares cookies across tabs and ports.

## Registration

Inspect sign-in on hardware WebGPU and a software graphics adapter. Expect the wave icon, visible field labels or placeholders, and a distinct Sign in button. Switch to Create account and back. On tall screens check that the red wave responds to input and respects reduced motion. On a touch screen, drag across the blank margin beside Username and check that the form still works without a console error. Enter the password first and try to submit with an empty username. Complete the username and submit again. Confirm the session opens without retyping the password.

Start with a locally created administrator. At sign-in choose **Create account**. Try a taken name, then register a viewer and check automatic sign-in, library access, separate progress and the absence of admin controls. Sign in as the administrator and confirm **Settings → Users → Close signups**. Reopen the browser in a separate profile. Registration should be absent and direct POST requests rejected. Restart the server and confirm that signups remain closed.

Restart with `REDTIDE_ALLOW_SIGNUPS=true`, then with `false`. Each value must lock the administrator control and affect registration. Remove the variable and restart. The saved choice must return. Confirm **Open signups** and check a new registration.
