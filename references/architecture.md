# Architecture

The template's shape, why it is that way, and the patterns from the
reference apps worth repeating.

## Modules

| File | Role |
|---|---|
| `main.rs` | `App` (UI thread) + `Ctx` (shared), back stack, building rows, callbacks |
| `api.rs` | The only code that knows the site. Returns `model` types |
| `model.rs` | `Route`, `Page`, `Section`, `Item`, `Layout` |
| `demo.rs` | Sample data in the same shapes, for `--demo` |
| `thumbs.rs` | Image download → crop/scale to display size → disk cache, 4 workers, newest first |
| `config.rs` | JSON config in the OS config dir, atomic write, 0600 |
| `ui/app.slint` | All UI: properties in, callbacks out |

Grow by adding modules next to these (`auth.rs`, `media.rs`, `player.rs`,
`notify.rs`, `cache.rs`), as the reference apps did. When `main.rs` passes
~2,000 lines, move screen-specific logic into its own module.

## Threads

- **UI thread** owns `App` (`Rc`, `RefCell`, `Cell`; no locks) and all Slint
  handles. `thread_local! APP` lets any thread reach it via `with_app`.
- **Workers** are plain `std::thread::spawn` closures holding `Arc<Ctx>`
  (ureq `Agent`, API client, image loader, `Mutex<Config>`).
- **Back to the UI**: `with_app(move |app| ...)` = `slint::invoke_from_event_loop`.
- **Stale results**: `App.epoch` is bumped on every navigation; workers capture
  it, and the UI-side handler returns early if it changed.
- **High-rate producers** (video frames, audio levels): keep only the newest
  value in an `Arc<Mutex<Option<T>>>` plus an `AtomicBool` "pending" flag, and
  schedule one `invoke_from_event_loop` at a time, so a slow redraw never
  builds a backlog.
- Long-lived services (image loader, player, downloader) own their threads and
  take callbacks (`impl Fn(Event) + Send + 'static`) that call `with_app`.

No tokio/async: every reference app is faster to build, smaller, and simpler
without it. ureq timeouts (connect 10 s, body 30 s) bound every call.

## UI contract (Slint)

- Rust pushes data via `set_*` properties and `VecModel`s; Slint reports
  user actions with callbacks taking plain ints/strings (`open(section, index)`),
  never Rust objects.
- The page is one `ListView` of `RowData` with a `kind` (header, shelf, grid,
  list row, detail header, message, loading). Row heights are explicit per
  kind; a new kind needs a branch in `ContentRow` and a builder in `main.rs`.
- To update one image, `set_row_data` on that item's model (section models
  for grids/shelves, the rows model for list rows); never rebuild the page,
  which would reset scrolling.
- Infinite scroll: `changed content-y` on the ListView calls `load-more`
  when within ~1.5 screens of the end; Rust ignores it while loading.
- Wire callbacks with the `cb!` macro (weak ref to `App`).
- Theme colors, sizes and icon paths live in `Theme` and `Icons` globals.
  Icons are 24×24 SVG path strings (Material-style) drawn with `Path`.
- Style is `fluent-dark` (set in `build.rs`); custom components for
  everything visible, std-widgets only for `LineEdit`, `Button`, `ListView`,
  `Slider`, `Switch`.
- `--demo` and a fake slow network (250 ms) keep loading states honest.

Slint 1.19 notes: `ScrollView`/`ListView`/`Flickable` use `content-x/y`,
`content-width/height` (`viewport-*` is deprecated). A wrapped `Text` that
isn't in a layout sizes its height to its width, so the row can measure it.
Children referenced by id can't be inside `if`. Edition 2024 reserves `gen`
as a keyword (the template's counter is `epoch`). The ListView also checks for
paging on `content-height`/`visible-height` changes, so a short first page that
fits the window still loads the next part.

## Window

- macOS: transparent title bar + full-size content view (winit hook before
  creating the window). The UI then leaves 80 px (tab bar) or ~44 px (sidebar
  top) for the traffic lights, and empty areas call `drag-window` /
  `toggle-maximize` through `WinitWindowAccessor`.
- Window size is saved on exit and restored on start.
- Windows: `#![cfg_attr(windows, windows_subsystem = "windows")]` (no console),
  icon + version info via `winresource` in `build.rs`.

## State and storage

- `Config` (settings, session tokens, window, last screen, restorable tabs)
  in `dirs::config_dir()/<crate>/config.json`; caches in `dirs::cache_dir()`.
- `#[serde(default)]` on config structs so old files keep loading.
- Save on change for important things (sign-in), on a 15 s timer for
  positions, and on exit.
- Larger offline caches (chat history, libraries): SQLite via `rusqlite`
  (bundled), WAL mode, a writer thread fed snapshots, bounded size, schema and
  format version numbers that drop stale data.

## Patterns that paid off

- **One generic page model** (sections of items) covered home feeds,
  channels, playlists, search, libraries and detail pages in both media apps.
- **Back stack with cached pages**: going back is instant and keeps the data.
- **Tabs** (video app): each tab is a stack of views; restore open tabs and
  positions on the next start.
- **Images at display size**: the loader crops to the target aspect ratio and
  scales to physical pixels; the UI never holds more pixels than it draws.
  Decoded `Image`s are also kept in a `HashMap` for instant back navigation.
- **Helpers downloaded at run time** (yt-dlp, Deno) into the data dir,
  checksum-verified (`sha256.rs`, `unzip.rs`), updated in the background.
- **Shared player across tabs/views**, owned by `App`, with the "now playing"
  view separate from the page stack.
- **Status line** for background work ("Downloading helpers…").
- **Demo mode** used for screenshots (`docs/screenshot.png`) and UI work.

## Retrofits that hurt

- Starting with a webview wrapper and rewriting natively later: the native
  client needed its own model, cache and UI anyway. Start native.
- A non-Rust protocol core (Go, linked as a C archive) made cross-builds
  need two toolchains; keep the core in Rust.
- Making the UI wait on network for things it could show from cache.
