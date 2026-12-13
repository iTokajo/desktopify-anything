---
name: desktopify-anything
description: Turn a website into a fully native, multiplatform desktop app in Rust (Slint UI, no webview, no Electron) for macOS, Linux and Windows, after one round of questions and a design approval. Use when the user wants a desktop app, desktop client, standalone app or native version of a website or web service ("make a desktop app for X", "desktopify X", "native client for X.com", "wrap this site as an app"), or invokes /desktopify-anything; also read it when working in a project made from it.
---

# desktopify-anything

Builds a native desktop client for a website: the app talks to the site's own
API (or its HTML) and draws everything itself with [Slint](https://slint.dev).
The result is one self-contained Rust app per platform, with no webview and no
bundled browser.

It is distilled from apps built this way: a video client and a music client
(Slint + ureq, the reference design), a messaging client that started as a
Tauri webview wrapper and was rewritten natively (which is why this skill
does not use a webview), and a meme-site client made with this skill.

**Paths in this skill are relative to the folder this file is in** (it may be
installed in `~/.claude/skills/desktopify-anything` or used from a checkout).

Files in this skill:
- `scripts/new-project.sh`: scaffolds a project from `template/` (placeholders, icon, build, test, first commit).
- `template/`: the starter app. Sidebar or top-tab navigation, search, back stack, paged lists (grid, shelf, list, full-width post feed), detail pages, lazy image loading with bounded memory, `--demo` mode, About dialog, macOS inline title bar, `scripts/dev-app.sh` for testing, and packaging scripts that build natively on each OS and bundle native libraries (declared in `packaging/bundle.env`), plus an Arch Linux PKGBUILD.
- `template/extras/`: tested optional modules; `mpv.rs` for video playback (see its README), and `github/release.yml`, the GitHub release workflow `--github` installs.
- `references/interview.md`: feature inventory, the questions to ask, the plan + mockups proposal, and the approval gate.
- `references/recon.md`: how to find a site's data, auth and terms (JSON APIs and HTML sites). **Read before writing `api.rs`.**
- `references/design.md`: how to capture the site's look (colors, type, layout, density) and carry it into the app. **Read before touching `ui/app.slint`.**
- `references/architecture.md`: threading, models, UI contract, image memory, Slint gotchas, and patterns that paid off.
- `references/libraries.md`: the crates that worked, with versions, and the ones to avoid.
- `references/recipes.md`: sign-in (OAuth device flow, form login, cookies), media keys, notifications, badges, tray, audio/video playback, SQLite cache, bundled helpers, build-time secrets, clipboard.
- `references/packaging.md`: bundling everything into the app, macOS bundle, Docker cross-builds for Linux and Windows, licenses, releases.

## Workflow

Four phases. Phases A and B take one round of questions and one approval
from the user. Phases C and D then run without stopping, to a working,
packaged app.

### A. Research (no questions yet)

1. **Read the request.** Get the website and anything the user already said
   about features, name or look. If they said "just build it" (or similar),
   use the defaults in `references/interview.md` and skip the questions in
   step 4, but still show the proposal in step 5.
   **Scaffold as soon as the name is known** (step 7), in the background
   while you research: it depends on nothing else.
2. **Recon the data and the rules** (`references/recon.md`):
   - find each screen's data: official API → the site's own JSON calls →
     server-rendered HTML. Settle "is there a JSON API?" with the checklist
     there (the site's JS bundle, `performance` resource entries, an `api.`
     subdomain, existing open-source clients on GitHub) before choosing HTML;
   - find the **real login request** in the site's JS before deciding how
     sign-in works (a captcha script on the page doesn't mean the login
     call needs it);
   - if the site has accounts, look at it **signed in too** (ask the user to
     sign in in the browser pane): menus and sections often differ;
   - **read the terms** (automated access, third-party clients, protected
     look);
   - build the **feature inventory**: every user-facing feature, marked
     native / native with sign-in / browser only / not possible (with the
     reason). Never quietly fall back to a webview.
3. **Capture the design** (`references/design.md`): dismiss cookie banners
   (most private option) and promos first; find the site's real class names,
   then take color/font/radius/density tokens and screenshots of the main
   screens, and note the layout shape (top tabs or sidebar, grid, list or
   post feed, light or dark).

### B. Decide with the user (`references/interview.md`)

4. **Interview.** One round of AskUserQuestion (two at most), built from the
   inventory and the design capture: which features (and which first), what
   should work differently from the site (hide, fix, add), layout
   (navigation, tabs/panes, density, theme), desktop integration, the
   app's name and icon, and **whether to create a GitHub repository**
   (public, private, or no) with its license. Yes means the project gets
   the release workflow; no means local build scripts only. If the user
   already chose a name, use it (mention the trademark risk once if it is
   close to the site's brand); otherwise offer 2–3 original names.
5. **Propose.** Write `docs/plan.md` (screens, navigation, look, differences
   from the site, desktop integration, what gets bundled, distribution, not
   included, milestones M1–M3) and render **mockups** of 2–3 key screens in the site's
   style as HTML files plus PNGs made with headless Chrome (command in
   interview.md), limited to what the template can render.
6. **Approval gate.** Ask once: approve, or what to change. Revise until
   approved. Nothing is built past the scaffold before approval; from here
   the plan is the build checklist.

### C. Build (no stopping until M1 works)

7. **Scaffold** (if not done in step 1):
   ```bash
   scripts/new-project.sh <dir> --name "<App Name>" --site-url https://<site> \
       [--site-name "<Site>"] [--color '#rrggbb'] [--description "<one line>"] \
       [--license MIT] [--github]
   ```
   `--github` only when the user said yes to a repository: it adds
   `.github/workflows/release.yml` (it does not create the repository).
   Scaffolded before the interview? Apply the answers afterwards: copy
   `template/extras/github/release.yml` to `.github/workflows/`, add the
   README's "Releases" section, and set the license in `Cargo.toml`,
   `packaging/arch/PKGBUILD` and `LICENSE` (`scripts/MIT-LICENSE.txt`).
   Default folder `~/Workspace/<NameWithoutSpaces>`. It refuses a non-empty
   folder, builds, tests, and commits. Put `docs/plan.md`, the mockups and
   the API notes into the project.
8. **Map the plan onto the model** (`references/architecture.md`): sidebar
   entries go in `api::NAV` (or are read from the site's own menus, with
   `NAV` as the fallback); each screen is a `Route` that returns a `Page` of
   `Section`s of `Item`s. Layouts: `Grid` for image-led cards, `Shelf` for
   horizontal rows on a home page, `List` for text-led rows (search
   results, comments), `Feed` for full-width posts with each image at its
   own shape (Reddit-, 9GAG-, forum-style sites). Set `Section.image_aspect`
   (or `Item.image_aspect` in feeds). Extend `Item`/`Page` with fields the
   site needs and render them in `ui/app.slint`.
   **If the site is something else** (chat, mail, reader, player, dashboard,
   posts mixing several media per post), keep the shell (window, navigation,
   threads, config, image loader, back stack) and write a dedicated view and
   model next to the page list. Expect that to replace most of `model.rs`,
   `api.rs`, `demo.rs` and the page part of `main.rs`/`app.slint`; plan for
   it in M1 rather than discovering it.
9. **Apply the design**: set `Theme` tokens, the widget style in `build.rs`,
   `top-nav`, fonts (embedded) and icons from step 3 and the approved
   mockups; add the site's signature components (vote column, price line,
   avatar header, chat bubbles) as row kinds or views. Every new clickable
   gets `accessible-role`, `accessible-label` and `accessible-action-default`.
10. **Implement `api.rs`** for the plan's screens. Keep `demo.rs` returning
    the same shapes so `--demo` still exercises every screen. Apply the
    approved differences from the site (filters, hidden sections, changed
    behavior) in `api.rs`/`main.rs`, not as UI hacks. Add a parser test with
    a trimmed real response (or HTML page) for each endpoint.
11. **Add sign-in** if the plan has it (`references/recipes.md`). Store
    session tokens/cookies in `Config.session` (0600 file), never passwords,
    never in the repo.
12. **Add the chosen desktop integration** (`references/recipes.md`): media
    keys, notifications and badge, tray, keyboard shortcuts. Video: copy
    `template/extras/mpv.rs`.
13. **Verify, every time:** `cargo build` (no warnings), `cargo test`, then
    run the app with `--demo` *and* live, and look at it. Check each screen,
    back navigation, search, paging (scroll to the end), images, a detail
    page, and the About dialog, and compare each screen with the site's
    screenshot and the approved mockups. Tick off finished items in
    `docs/plan.md`. Also:
    - **Memory:** scroll 20+ pages of the longest feed and watch the RSS
      (`ps -o rss= -p <pid>`); it must level off, not keep growing.
    - **Accessibility check:** every `TouchArea` in `app.slint` sits in an
      element with `accessible-role` and `accessible-action-default`
      (`grep -n "TouchArea\|accessible-role" ui/app.slint` and compare).
    How to look at it with computer use:
    - `scripts/dev-app.sh --demo` (or without `--demo` for live) builds and
      opens the app as a minimal `.app` with bundle id `<bundle-id>.dev`;
      request access to that id. `scripts/dev-app.sh --stop` closes it.
      Output goes to `target/dev/app.log`.
    - Background clicks arrive as accessibility actions, which plain Slint
      `TouchArea`s ignore; hence the accessibility rule above.
    - Element indices change after every navigation: take a fresh
      screenshot before each click, and don't batch clicks across page
      changes.
    - A very tall list row scrolled half out of view keeps accessibility
      bounds over the top bar, so background clicks there hit the row; test
      header controls before scrolling, or restart the app.
    - Real images: the demo uses `demo:` placeholders; to test the image
      path, point demo images at real URLs in a scratch copy.

### D. Ship

14. **Package** (`references/packaging.md`), natively on the OS you're on:
    macOS `scripts/bundle-macos.sh`; Linux `cargo build --release` +
    `scripts/collect-linux-libs.sh`; Windows `scripts/fetch-windows-libs.sh`
    + `cargo build --release`; then `scripts/package.sh`. Arch:
    `scripts/build-arch.sh` (on Arch, or in a container). Docker
    (`scripts/build-docker.sh`) is only the shortcut for Linux and Windows
    builds while developing on a Mac. Every native library the app loads is
    listed in `packaging/bundle.env` / `packaging/windows/libs.txt` and
    bundled, with licenses in `packaging/licenses/`. Run the packaged app
    and confirm it loads nothing from outside itself (macOS:
    `lsof -p <pid> | grep -E "homebrew|/usr/local"` is empty). Report which
    platforms were built and run, and which were only cross-compiled.
15. **Publish** (only if the user chose a GitHub repository): create it
    with the chosen visibility (`gh repo create <name> --private|--public
    --source . --push`), then tag the version (`git tag v0.1.0 && git push
    origin v0.1.0`). The release workflow builds every platform natively
    and publishes the release (about 18 minutes); watch it (`gh run watch`
    in the background) and fix failures, then download and check the
    release's files (packaging.md, "Releasing a version"). Without a repository,
    the packages in `dist/` are the deliverable.
16. **Hand over:** replace `__FEATURES__` in the README with the real
    features list; report the folder, how to run, what works, which plan
    items are done and which milestones are left, what's not native and
    why, what's bundled and under which licenses. Offer the next milestone.

## Rules for every app made with this skill

- **Native only.** Slint software renderer + winit; no webview, Tauri,
  Electron or embedded browser. Opening a page in the user's browser
  (`open::that_detached`) is fine for things the app doesn't cover. The one
  exception, only with the user's explicit OK, is a login-only system
  webview when sign-in truly can't work otherwise (recipes.md).
- **Bundle everything; prefer bundling over any run-time or system
  dependency.** The packaged app must run on a clean machine: native
  libraries go inside the package (`Contents/Frameworks`, `lib/`, next to
  the `.exe`), fonts and icons are compiled into the binary, and helper
  tools ship in the package instead of being downloaded on first run.
  Ask the system for something only when it can't be shipped (the OS's own
  libraries, GPU drivers, audio servers). Ship each bundled component's
  license.
- **Rust only** in the app's own code. No Go/Node sidecars; external helper
  tools (like yt-dlp) are bundled, checksum-verified copies of their
  official releases, and only when unavoidable.
- **No async runtime.** Blocking `ureq` on `std::thread`s; results go back to
  the UI thread through `slint::invoke_from_event_loop` (`with_app`).
- **The UI thread never blocks**; every async result checks the epoch of
  whatever owns it (the page, a pane) so stale responses are dropped.
- **Stay light:** images load when their row appears, are cropped and scaled
  to the size they're shown at, cached on disk, and released when far off
  screen; the decoded-image cache has a byte budget; release builds are
  stripped, LTO, abort on panic.
- **Respect the user and the site:** tokens and cookies stay on the user's
  machine (0600), passwords are never stored, no telemetry, no secrets in
  git (`.gitignore` covers the usual files), modest request rates. The
  User-Agent is the app's name and version only (`app/0.1.0`): no URLs,
  user names or repo links.
- **The UI is inspired by the website. This matters most.** Its colors,
  type, density, navigation shape and content shapes come from the site
  (references/design.md); the template's neutral dark look is only a
  starting point, and leaving it unchanged is a failed build. Add the
  site's own screen types (reader, chat, player, board) instead of forcing
  everything into cards. Inspired by, not copied: no logos, wordmarks or
  artwork.
- **Keep `--demo` working.** It is how the UI is built and checked without
  an account or network.
- Keep Slint's `AboutSlint` attribution in the About dialog (required by
  Slint's royalty-free license), or use Slint under GPLv3 / a paid license.
