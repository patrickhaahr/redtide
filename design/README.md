# Pulse showcase

[The sample collection](library) has seven fictional movies and two episodes of *Coast*. The names, credits, scores and plots are fictional. The original poster and backdrop illustrations were generated for Redtide. There are no household titles, credentials or watch records in this collection.

From the repository root on x86-64 Linux, run these Nushell commands to open a clean library for a recording or README screenshot.

```nu
devenv shell -- just desktop showcase
let profile = (mktemp -d -t redtide-showcase.XXXXXXXX)
with-env {XDG_STATE_HOME: $profile} {
    devenv shell -- ./out/redtide --local out/showcase
}
```

Choose **Keep everything local** before recording. Reuse the same `$profile` to capture a pickup from **Continue watching**. Use a fresh one to return to the opening shot. The demo needs no server, accounts or real folders.

Each 128-second MP4 holds its backdrop with silent audio. It can be played, paused and scrubbed. The clips are generated locally under `out/showcase` and stay out of version control. The recipe refreshes the sidecars and skips existing videos. If you replace an illustration, move the corresponding generated MP4 out of that directory before rebuilding it.

## Shots to try

- Start on **Afterlight** and let Home cycle through the eight picks. Each stays up for seven seconds. For a still shot, press pause between the arrows. On wide screens, select a neighboring poster to bring it into focus.
- Open the info icon beside **Play** to show the cast, rating and other films.
- Select the magnifying glass and search for **Iris Vale** to find both *Afterlight* and *Slow Burn*.
- Open **Shows → Coast** to see a season with two episodes.
- Seek into a film, leave the player and select the Redtide logo for **Continue watching**. Reopen the app with the same profile to resume it.
