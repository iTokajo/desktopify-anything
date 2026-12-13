# Libraries

What the reference apps use, at the versions that worked together (Dec 2026,
Rust 1.99, edition 2024). Prefer the std library and these; add others only
when a feature needs them.

## Core (in the template)

| Crate | Version | Use | Notes |
|---|---|---|---|
| `slint` | 1.19 | UI | `default-features = false`, features: `std`, `compat-1-2`, `backend-winit`, `renderer-software`, `software-renderer-systemfonts`, `software-renderer-path`, `unstable-winit-030`, `image-default-formats`, `accessibility`. Software renderer = no GPU process, low memory, same pixels on every OS |
| `slint-build` | 1.19 | build.rs | `with_style("fluent-dark")` |
| `ureq` | 3 | HTTP | `features = ["json"]`; blocking, rustls; one shared `Agent` with timeouts; `http_status_as_error(false)` to read error bodies |
| `serde`, `serde_json` | 1 | JSON | `Value` + path helpers for site responses; derive for config |
| `dirs` | 7 | config/cache dirs | |
| `anyhow` | 1 | errors | `{e:#}` to show the chain in the UI |
| `image` | 0.25 | decode/crop/scale thumbnails | `default-features = false`, `jpeg`, `png`, `webp` (`gif` if needed) |
| `open` | 5 | open URLs in the browser | `that_detached` |
| `winresource` | 0.1 | Windows icon/version | build-dependency |

## Add when needed

| Need | Crate | Version | Notes |
|---|---|---|---|
| Media keys, Now Playing / SMTC / MPRIS | `souvlaki` | 0.9 | Needs the HWND on Windows (get it via `WinitWindowAccessor` after the window shows) |
| Video playback | libmpv via `libloading` | 0.8 | Load `libmpv` at run time (no link-time dep); software render API on its own thread → `Image::from_rgba8`. Template: `extras/mpv.rs`. Bundle libmpv on every platform (packaging.md) |
| Audio output | `cpal` | 0.18 | |
| Audio decoding | `symphonia` | 0.6 | `default-features = false`, pick codecs (`aac`, `isomp4`, `opt-simd`) |
| Resampling | `rubato` | 5 | |
| Gzip / zip of helpers | `flate2` | 1 | plus a tiny own `unzip.rs` |
| Notifications | `notify-rust` | 4 | macOS: call `set_application(bundle id)` once first, else a "Where is use_default?" dialog appears |
| Dock badge (macOS) | `objc2`, `objc2-app-kit`, `objc2-foundation` | 0.6 / 0.3 | `NSApplication.dockTile().setBadgeLabel` on the main thread |
| Local database | `rusqlite` | 0.32+ | `features = ["bundled"]`, WAL |
| Clipboard | `arboard` | 3 | Or shell out (`pbcopy`, `clip`, `wl-copy`/`xclip`) to avoid X11 deps |
| File dialogs | `rfd` | 0.15 | |
| Tray icon | `tray-icon` | 0.21 | Needs an event loop on the main thread; on Linux pulls GTK. Only for apps that must live in the background |
| Single instance | a lock file + local socket | | Or `single-instance` crate |
| Hashing / checksums | own `sha256.rs` (~85 lines) or `sha2` | 0.10 | |
| HTML scraping | `scraper` | 0.20+ | Only when no JSON exists |
| Dates | `chrono` | 0.4 | `default-features = false, features = ["clock"]` |

## Avoid

- **Webviews** (`wry`, Tauri, Electron): not native; the reason this skill exists.
- **tokio / reqwest / async**: unnecessary for a desktop client of this size; slower builds, bigger binaries.
- **GPU renderers** (`renderer-femtovg`, `renderer-skia`) by default: the software renderer was fast enough for video at display size and avoids driver issues. Switch only for heavy animation.
- Linking native libs at build time when they can be loaded at run time (`libloading`): it keeps cross-builds in Docker simple.
- `aws-lc-rs` TLS when cross-compiling to Windows from Docker; ureq's default rustls + ring is fine.

## Release profile

```toml
[profile.release]
opt-level = 3
lto = "thin"
codegen-units = 1
strip = true
panic = "abort"
```
