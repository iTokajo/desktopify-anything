# desktopify-anything

A [Claude Code](https://claude.com/claude-code) skill that turns a website into a **fully native desktop app**
for macOS, Linux and Windows, written in Rust. There's no webview, no Electron and no bundled browser: the app
talks to the site's own API and draws its UI with [Slint](https://slint.dev).

Ask Claude for something like *"make a desktop app for Hacker News"* or *"desktopify example.com"*. The skill
walks it through:

1. **Research.** Find the site's data endpoints and sign-in, list its features (what can be native, what
   can't), and capture its design: colors, fonts, density and layout.
2. **Interview.** One round of questions: which features you want, what should work differently from the
   site, layout and theme, desktop extras, and the app's name.
3. **Proposal.** A plan (`docs/plan.md`: screens, look, differences, milestones) plus mockups of the key
   screens in the site's style, for your approval.
4. **Build.** Generate the app from `template/`, theme it after the site, connect the data, sign-in and
   desktop extras, then verify every screen by running it.
5. **Ship.** Package for macOS, Linux and Windows.

Say "just build it" to skip the questions; you still get the proposal to approve.

## What a generated app has

- A UI themed after the site: design tokens for colors, fonts, radii and density, top-tab or sidebar
  navigation, and light or dark widget styles
- Native window with navigation, search, back stack with cached pages, and infinite scroll
- Grid, shelf, list and full-width post-feed layouts; images at each item's own shape; text-only rows
- Images load when their row appears and are released far off screen, so memory levels off on endless feeds
- Detail pages with an "Open in browser" fallback
- Image downloader that crops and scales to display size, with a disk cache
- Settings and sign-in stored locally (atomic writes, readable only by the user)
- `--demo` mode with sample data, for UI work and screenshots without network or account
- Transparent title bar on macOS, embedded icon on Windows, accessible controls
- Self-contained packages: native libraries (e.g. libmpv for video) bundled into the macOS `.app`, the Linux
  `lib/` folder and next to the Windows `.exe`, fonts compiled in, third-party licenses included
- Scripts for a macOS `.app`, Linux and Windows builds in Docker, release archives, and a dev wrapper app for
  automated UI testing
- An optional, tested video module (`template/extras/mpv.rs`)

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
| `references/` | Interview, recon, design, architecture, libraries, recipes, packaging |

## Notes

Apps made with this are unofficial clients. Give them original names and icons, say they're not affiliated
with the site, respect the site's terms and rate limits, and keep users' tokens on their own machine.

The template's About dialog shows Slint's attribution, as Slint's royalty-free license requires.

## License

MIT
