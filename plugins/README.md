# Metadata plugins

A plugin adds descriptions to library entries. It runs on scans and when an administrator changes a plugin setting. Redtide keeps the results in memory until the next refresh. Existing NFO descriptions take precedence. When several plugins return a description for the same entry, the first nonempty value in plugin ID order wins.

## Install and enable

The server includes **Release details**. Its [Blood source](release_info/main.blood) recognizes release tags in filenames. For example, `Comet 1080p x265.mkv` gets the description **1080p · HEVC**.

1. For a local plugin, put a regular `name.wasm` file in the `plugins` directory beside the database. Keep that directory private to the server user. In Compose this is `/data/plugins`.
2. Select **Settings → Server → Scan now**. Under **Metadata plugins**, enable the plugin and confirm. Only administrators can change this. New plugins start disabled.
3. Refresh the library on other devices. The match count includes candidate descriptions even when an NFO supplies the displayed plot.

Redtide remembers enabled IDs in SQLite. To remove a plugin, disable it and remove its local file. A missing or failed module contributes no text. Restore or replace it and scan again. The server discovers up to 16 files, with bundled IDs taking priority. IDs contain 1–48 lowercase ASCII letters, digits or interior hyphens.

## Build and run the example

Use the pinned [Blood WASI toolchain](https://github.com/anomalyco/blood/blob/427981f4d5a53da52eaa1f70b75170bd23c2de46/docs/guide/ffi.md#webassembly). These commands run from the project root.

```nu
devenv shell -- just plugins
'{"version":1,"names":["Comet 1080p x265","Coast S01E01"]}' | devenv shell -- wasmtime run out/plugins/release-details.wasm
```

The input is one UTF-8 JSON object on standard input, with up to 4,096 filename stems per invocation. Return one UTF-8 JSON object on standard output and exit successfully.

```json
{"version":1,"descriptions":["1080p · HEVC",""]}
```

Return one description per input name in order. Use an empty string to skip an entry. Each description may contain up to 256 bytes with no control characters or line separators. Each input and output is limited to 2 MiB. An invalid batch discards the module’s results for that refresh.

The host runs core `wasm32-wasip1` modules using [Wasmtime](https://docs.wasmtime.dev/security.html). It supplies filename stems only. It grants no directory, inherited environment or network access to the guest. The host checks a 4 MiB module limit and sets [execution limits](https://docs.wasmtime.dev/cli-options.html) including 64 MiB linear memory, fuel and timeouts. All modules share a five-second refresh budget. Use trusted local files and keep Wasmtime updated.
