# desktopify-anything

A [Claude Code](https://claude.com/claude-code) skill that turns a website into a **fully native desktop app**
for macOS, Linux and Windows, written in Rust. There's no webview, no Electron and no bundled browser: the app
talks to the site's own API and draws its UI with [Slint](https://slint.dev).

Ask Claude for something like *"make a desktop app for Hacker News"* or *"desktopify example.com"*. The skill
walks it through:

1. **Recon.** Find the site's JSON endpoints and auth with the browser tools.
2. **Design capture.** Take the site's colors, fonts, density and layout, so the app looks like the site's own
   desktop app.
3. **Scaffold.** Generate a working app from `template/` (it builds, has tests, and runs a `--demo` mode).
4. **Map.** Turn the site's screens into the app's page model (sections of items in grids, shelves or lists).
5. **Build.** Implement the API client, sign-in, and desktop extras (media keys, notifications, badges).
6. **Verify.** Look at it running, then package for all three platforms.

## What a generated app has

- A UI themed after the site: design tokens for colors, fonts, radii and density, top-tab or sidebar
  navigation, and light or dark widget styles
- Native window with navigation, search, back stack with cached pages, and infinite scroll
- Grid, shelf and list layouts with per-section image shapes; text-only rows for posts and links
- Detail pages with an "Open in browser" fallback
- Image downloader that crops and scales to display size, with a disk cache
- Settings and sign-in stored locally (atomic writes, readable only by the user)
- `--demo` mode with sample data, for UI work and screenshots without network or account
- Transparent title bar on macOS, embedded icon on Windows, accessible controls
- Scripts for a macOS `.app`, Linux and Windows builds in Docker, and release archives

The stack is Rust (edition 2024), Slint 1.19 with the software renderer, blocking `ureq` on plain threads (no
async runtime), `serde_json`, `image` and `dirs`. See [references/libraries.md](references/libraries.md).

## Install

```sh
git clone https://github.com/iTokajo/desktopify-anything ~/.claude/skills/desktopify-anything
```

Or symlink a checkout there. Requirements: Rust (stable), Python 3 with Pillow for icons (optional), and
Docker for Linux/Windows builds (optional).

## Use without Claude

```sh
scripts/new-project.sh ~/Workspace/MyApp --name "My App" --site-url https://example.com
cd ~/Workspace/MyApp && cargo run -- --demo
```

Then fill in `src/api.rs` (see [references/recon.md](references/recon.md)).

## Layout

| Path | What |
|---|---|
| `SKILL.md` | The workflow and rules Claude follows |
| `scripts/new-project.sh` | Scaffolder |
| `template/` | The starter app |
| `references/` | Recon, design, architecture, libraries, recipes, packaging |

## Notes

Apps made with this are unofficial clients. Give them original names and icons, say they're not affiliated
with the site, respect the site's terms and rate limits, and keep users' tokens on their own machine.

The template's About dialog shows Slint's attribution, as Slint's royalty-free license requires.

## License

MIT
