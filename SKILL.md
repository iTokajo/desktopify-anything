---
name: desktopify-anything
description: Turn a website into a fully native, multiplatform desktop app in Rust (Slint UI, no webview, no Electron) for macOS, Linux and Windows, in one shot. Use when the user wants a desktop app, desktop client, standalone app or native version of a website or web service ("make a desktop app for X", "desktopify X", "native client for X.com", "wrap this site as an app"), or invokes /desktopify-anything; also read it when working in a project made from it.
---

# desktopify-anything

Builds a native desktop client for a website: the app talks to the site's own
API (or its HTML) and draws everything itself with [Slint](https://slint.dev).
The result is one small Rust binary per platform, with no webview and no
bundled browser.

It is distilled from three apps built this way: a video client and a music
client (Slint + ureq, the reference design) and a messaging client that started
as a Tauri webview wrapper and was rewritten natively, which is why this skill
does not use a webview.

Files in this skill:
- `scripts/new-project.sh`: scaffolds a project from `template/` (placeholders, icon, build, test, first commit).
- `template/`: the starter app. Sidebar navigation, search, back stack, paged lists (grid, shelf, list), detail pages, image cache, `--demo` mode, About dialog, macOS inline title bar, packaging scripts for all three OSes.
- `references/recon.md`: how to find a site's API and auth. **Read before writing `api.rs`.**
- `references/architecture.md`: threading, models, UI contract, and patterns that paid off.
- `references/libraries.md`: the crates that worked, with versions, and the ones to avoid.
- `references/recipes.md`: sign-in (OAuth device flow, cookies, tokens), media keys, notifications, badges, tray, audio/video playback, SQLite cache, build-time secrets, clipboard.
- `references/packaging.md`: macOS bundle, Docker cross-builds for Linux and Windows, releases.

## One-shot workflow

1. **Settle the brief.** From the user's words, get: the website, an app name,
   and the 3–6 screens that matter (e.g. feed, search, item page, profile,
   saved). Ask in one round only for what you cannot infer. Defaults:
   - **Name: a neutral, original name** (e.g. "Newsdesk", "Shelfie", "Postbox"). Never
     the site's trademark or logo; the app says "Not affiliated with or
     endorsed by …".
   - Folder `~/Workspace/<NameWithoutSpaces>`; crate = lowercase name.
2. **Recon the site** (`references/recon.md`): use the browser tools to watch
   its network traffic, find the JSON endpoints for each screen and how it
   authenticates. Prefer, in order: official public API → the JSON endpoints
   the site's own front end calls → server-rendered HTML. Write down each
   screen → endpoint → fields in the project's `docs/api-notes.md`.
   If a screen needs something no endpoint gives (DRM video, a canvas-only
   app, heavy anti-bot), tell the user what can't be native and why; do not
   quietly fall back to a webview.
3. **Scaffold:**
   ```bash
   ~/.claude/skills/desktopify-anything/scripts/new-project.sh <dir> \
       --name "<App Name>" --site-url https://<site> [--site-name "<Site>"] \
       [--color '#rrggbb'] [--description "<one line>"]
   ```
   It refuses a non-empty folder, builds, tests, and commits. If the skill is
   not installed at that path, run the script from wherever this file is.
4. **Map the site onto the model** (`references/architecture.md`): sidebar
   entries go in `api::NAV`; each screen is a `Route` that returns a `Page`
   of `Section`s of `Item`s. Pick `Layout::Grid` for image-led content,
   `Shelf` for horizontal rows on a home page, `List` for text-led content
   (posts, search results, comments). Set `Section.image_aspect` to the
   site's image shape (1.0 products/avatars/albums, 0.5625 video, 0.75
   photos); items without an image draw as text-only rows. Extend `Item`/`Page` with fields the
   site needs and render them in `ui/app.slint`.
5. **Implement `api.rs`** with the endpoints from step 2. Keep `demo.rs`
   returning the same shapes so `--demo` still exercises every screen.
6. **Add sign-in** if the useful parts need an account (`references/recipes.md`).
   Store tokens in `Config.session` (0600 file), never in the repo.
7. **Add what makes it a real desktop app**, as the site calls for: media
   keys and Now Playing for players, notifications + dock badge for
   messaging, a tray icon for things that run in the background, keyboard
   shortcuts for everything common.
8. **Verify, every time:** `cargo build`, `cargo test`, then run the app
   with `--demo` *and* live, and look at it (screenshot with computer use or
   the user). Check each screen, back navigation, search, paging, a detail
   page, and the About dialog. Fix warnings.
9. **Package** (`references/packaging.md`): `scripts/bundle-macos.sh`, then
   `scripts/build-docker.sh` and `scripts/package.sh` if Docker is running.
   Report which platforms were built and which were only cross-compiled
   (not run).
10. **Hand over:** replace `__FEATURES__` in the README with the real features list; report the folder, how to run,
    what works, what's not native and why, and next steps.

## Rules for every app made with this skill

- **Native only.** Slint software renderer + winit; no webview, Tauri,
  Electron or embedded browser. Opening a page in the user's browser
  (`open::that_detached`) is fine for things the app doesn't cover.
- **Rust only** in the shipped binary. No Go/Node sidecars; external
  helpers (like yt-dlp in the video app) are downloaded at run time,
  checksum-verified, from their official releases, and only when unavoidable.
- **No async runtime.** Blocking `ureq` on `std::thread`s; results go back to
  the UI thread through `slint::invoke_from_event_loop` (`with_app`).
- **The UI thread never blocks**; every async result checks the `gen`
  counter so stale responses are dropped.
- **Stay light:** images are downloaded once, cropped and scaled to the size
  they're shown at, cached on disk; release builds are stripped, LTO, abort
  on panic.
- **Respect the user and the site:** tokens and cookies stay on the user's
  machine (0600), no telemetry, no secrets in git (`.gitignore` covers the
  usual files), honest User-Agent unless the site requires its own client's,
  and modest request rates.
- **Make it look like the site's kind of content, not like the template.**
  The template is deliberately neutral (sidebar, cards, lists). Restyle
  `Theme` (colors, sizes), choose layouts and image shapes, and add the
  site's own screen types (a reader view, a chat view, a player, a board)
  instead of forcing everything into cards.
- **Keep `--demo` working.** It is how the UI is built and checked without
  an account or network.
- Keep Slint's `AboutSlint` attribution in the About dialog (required by
  Slint's royalty-free license), or use Slint under GPLv3 / a paid license.
