---
name: verify-redtide
description: Verify Redtide changes with an isolated SQLite library, real Blood clients, playback, recovery and private release checks.
---

# Verify Redtide

Start at the repository root on x86-64 Linux. Use Nix, devenv and Nushell. Graphical checks need Vulkan for Linux and a hardware WebGPU or Canvas 2D renderer for the browser. SQLite CLI and curl provide independent observations. Limit each QA session to 30 minutes. Pick flows from the [feature map](features/README.md) before starting.

## Launch

Run `devenv shell -- just check`. Every test and build must pass. Check the lint output for advisories. For release QA run it with `BLOOD_NO_VERDICT_CACHE=1`. Seed a disposable dataset using these commands.

```nu
devenv shell -- just fixture-series
let work = (mktemp -d -t redtide-qa.XXXXXXXX)
let db = ($work | path join library.sqlite)
let proof = (pwd | path join out verification ($work | path basename))
mkdir $proof
chmod 700 $work $proof
"orbit\n" | ^./out/redtide-server user-add $db ava
"river\n" | ^./out/redtide-server user-add $db lou
print $work
print $proof
devenv shell -- ./out/redtide-server serve $db out/verification/library 18987
```

Keep the server in its own terminal. An occupied port is a reason to choose another unused one for all steps. Do not stop a process you did not start. Do not run deployment recipes during verification.

## Doctor

In a second terminal set `work` to the printed scratch directory and set `db` and `proof` as above. Check the server executable, application file and all three playable entries.

```nu
^ss -ltnp 'sport = :18987'
^curl -fsS http://127.0.0.1:18987/redtide.js | ^sha256sum
^sha256sum out/web/redtide.js
^sqlite3 -readonly $db 'select count(*),sum(online) from library'
^sqlite3 -readonly $db 'select count(*),sum(admin) from users'
```

Expect a loopback listener for the test server, identical hashes, `3|3` and `2|1`. After signing in, use `GET /api/session` in the same profile to confirm HTTP 204. A fresh unauthenticated request must return 401. If the library is still offline, check the scan and repeat the doctor before driving.

## Drive

Use an isolated Ardia profile on `http://127.0.0.1:18987/`. Browser cookies span ports. Do not reuse the household profile. For a temporary profile with an existing Ardia instance, point `ardia-cli browse --data-dir` to that instance's private data directory. Use a background tab for inspection. Use a visible tab in an isolated graphical session for physical input when required. For Linux, run `with-env {XDG_STATE_HOME: $work, XDG_CONFIG_HOME: ($work | path join config)} { ^./out/redtide 18987 }` in another terminal.

Sign in with the generated account ava and password orbit. On a fresh library choose **Keep everything local**. Only use **Enable automatic lookup** with the [public poster fixtures](features/library.md#poster-checks). Select **Search** and type Orbit in **Search library**. Open the movie, press Play, wait at least six seconds and pause. Check that the time stays still and that there is positive progress in SQLite. Return to the library. Reopen or refresh the other client with ava. It must offer Resume near the same position. Select the profile icon, then **Sign out**, then sign in as lou with river. Orbit must offer Play from the start. Use the same test for loss of network, Retry, completion and restart after changes to persistence.

## Proof

Save before and after screenshots for synthetic titles and the following side effect under `$proof`. A screenshot alone cannot prove persistence. Keep credentials, cookies, personal devices, private filenames, real databases and actual video frames out of evidence and Git.

```nu
^sqlite3 -readonly $db 'select username,title,position_ms,watched from progress join users on users.id=user_id join library on library.id=media_id order by username,title' | save -f ($proof | path join progress.txt)
```

Record the build revision, surfaces, observed results and unverified paths. Use actual playback and the settings actions. Avoid direct data edits or test-only endpoints.

## Cleanup

Sign out in the disposable clients, close only your test windows and stop this server with Ctrl+C. Remove any USB reverse mapping created by this run. Check the scratch path before removal. Leave the proof and repeatable fixtures intact.

```nu
if (($work | path basename) | str starts-with 'redtide-qa.') { rm -r $work }
ls $proof
```
