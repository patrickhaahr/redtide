# Blood Playback

This source workspace contains two independent playback backends for Blood 0.0.28. It ships no codecs. Each host chooses its own UI, authentication, URLs and fallback policy.

| Target | Package | Runtime |
| --- | --- | --- |
| Linux and Android | `mpv` | libmpv with the software render API |
| Web | `html_video` and `browser` | Browser video, WebVTT and Emscripten's Emval bindings |

Run `blood check`, `blood lint` and `blood test` from the extracted directory. The native integration tests require Linux, libmpv and FFmpeg. To embed a backend, copy its package directories into the application's Blood workspace and list them in its members.

## Native

Add `Dep { name: "mpv", allow_ffi: true }`. Provide `mpv.Host` and open an absolute file path or HTTP URL with `mpv.Player.open`. Pass HTTP headers as individual strings. External subtitles must use the same origin. On Android the host supplies libmpv, a font directory and the trust roots for HTTPS. Poll events and render into a host-owned pixel buffer. Close each player exactly once.

For a fragmented stream with a known end time, supply `expected_duration_ms` to `mpv.Player.open`. Pass the duration of the stream being opened. For example, a 90-second movie served from 30 seconds has 60,000 ms remaining. This lets the player distinguish a truncated response from a completed stream.

## Web

Add `Dep { name: "html_video" }` and `Dep { name: "browser", allow_ffi: true }`. Build for `wasm32-unknown-unknown` with the Emscripten bindings used by the pinned Blood toolchain. Provide `browser.Host`, create a `browser.Scope` for temporary handles and open `html_video.Video` with a container, playback epoch, URL, timeline and event listener. Route events to the matching epoch, including rejected play promises. Close the video on replacement or teardown.
