# Publish Redtide

Build on x86-64 Linux with [Nix](nix.md), the [Android SDK and NDK](android.md), jq and GitHub CLI. Use the existing signing identity in `~/.local/share/redtide-release/` on the release machine. Back up both `release.p12` and `password` privately. Losing the signing key prevents Android updates. Never put either file in Git or a release.

1. Set the same version in [the TV package](../server/webos/webos.blood) and [the Android manifest](../mobile/android/AndroidManifest.xml). Increment the Android version code. Commit and push the verified changes to master.
2. With `ANDROID_HOME` and `ANDROID_NDK_HOME` set, run the following from the clean repository root.

```nu
devenv shell -- bash deploy/release.sh
```

3. Open the AppImage with a disposable profile. Install the APK on an emulator. Check that the APK and IPK ask for a server and can reconnect. Follow the [verification guide](../.agents/skills/verify-redtide/SKILL.md) with a test library.
4. Replace the example tag below with the version you built. Review the draft, then publish it on GitHub.

```nu
cd out/release
let tag = 'v1.0.5'
let revision = (open --raw revision | str trim)
^sha256sum --check SHA256SUMS
gh release create $tag --draft --target $revision --title $"Redtide ($tag)" --generate-notes Redtide-arm64.apk Redtide-x86_64.AppImage webos.ipk webos.json icon-192.png Linux-sources.tsv SHA256SUMS
```

Publishing a stable release runs [Update Homebrew Channel](../.github/workflows/webos.yml). It checks the latest IPK against its manifest before committing the feed to master. If it fails, fix the release and rerun the workflow. Check the [public feed](webos.md) and download the IPK from its versioned URL to verify the hash. Fast-forward your local master before the next change.
