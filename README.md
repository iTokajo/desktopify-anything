<div align="center">

<img src="template/assets/icon/icon-128.png" width="96" alt="">

# desktopify-anything

**Turn any website into a fast, fully native desktop app, built by Claude.**

Rust · [Slint](https://slint.dev) · macOS · Linux · Windows<br>
No webview. No Electron. No bundled browser.

[![Claude Code skill](https://img.shields.io/badge/Claude_Code-skill-D97757?style=for-the-badge&logo=claude&logoColor=white)](https://claude.com/claude-code)
[![Rust](https://img.shields.io/badge/Rust-2024-000000?style=for-the-badge&logo=rust&logoColor=white)](https://www.rust-lang.org)
[![Slint](https://img.shields.io/badge/Slint-1.19-2379F4?style=for-the-badge&logo=slint&logoColor=white)](https://slint.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-22C55E?style=for-the-badge)](LICENSE)

<br>

<img src="docs/showcase/hero.jpg" alt="Four desktop apps made with desktopify-anything: Framebox, jbzdesktop, Tunebox and Chatbox" width="100%">

<sub><a href="#-showcase">Showcase</a> · <a href="#-how-it-works">How it works</a> · <a href="#-what-you-get">What you get</a> · <a href="#-install">Install</a> · <a href="#-use-without-claude">Use without Claude</a></sub>

</div>

<br>

Ask Claude for *"make a desktop app for Hacker News"* or *"desktopify example.com"*. The skill researches the
site, asks you one round of questions, shows you a plan with mockups, then builds a real native app that talks
to the site's own API and draws its UI with Slint. Every screen is verified by running it, and the result ships
as self-contained packages for all three platforms.

## ✨ Showcase

Real apps built with this skill. Each one started as a single prompt.

<table>
<tr>
<td width="50%" valign="top">

<h3><img src="docs/showcase/tunebox-icon.png" width="28" align="top" alt=""> Tunebox</h3>

<a href="https://github.com/iTokajo/tunebox"><img src="docs/showcase/tunebox.jpg" alt="Tunebox home screen with new releases and album art"></a>

**A small, fast music player.** Gapless playback, a 10-band equalizer, queue, shuffle and repeat, Google
sign-in and system media keys, at around 90 MB of memory while playing.

<sub>🎵 Rust · Slint · symphonia · cpal</sub> &nbsp; [**→ repo**](https://github.com/iTokajo/tunebox)

</td>
<td width="50%" valign="top">

<h3><img src="docs/showcase/framebox-icon.png" width="28" align="top" alt=""> Framebox</h3>

<a href="https://github.com/iTokajo/framebox"><img src="docs/showcase/framebox.jpg" alt="Framebox home screen with a video grid and tabs"></a>

**A video player with tabs.** Open any video, channel or playlist in its own tab, with a mini player,
picture-in-picture, full screen, restored sessions and an AI-content filter.

<sub>🎬 Rust · Slint · libmpv</sub> &nbsp; [**→ repo**](https://github.com/iTokajo/framebox)

</td>
</tr>
<tr>
<td width="50%" valign="top">

<h3><img src="docs/showcase/chatbox-icon.png" width="28" align="top" alt=""> Chatbox</h3>

<a href="https://github.com/iTokajo/chatbox"><img src="docs/showcase/chatbox.jpg" alt="Chatbox showing a demo chat with a link card, a photo and replies"></a>

**An unofficial Messenger client.** Encrypted chats, photos, GIFs and in-app video, reactions and replies,
pinned chats, notifications and floating chat heads.

<sub>💬 Rust · Slint · Go core</sub> &nbsp; [**→ repo**](https://github.com/iTokajo/chatbox)

</td>
<td width="50%" valign="top">

<h3><img src="docs/showcase/jbzdesktop-icon.png" width="28" align="top" alt=""> jbzdesktop</h3>

<a href="https://github.com/iTokajo/jbzdesktop"><img src="docs/showcase/jbzdesktop.jpg" alt="jbzdesktop with the category sidebar, the feed and the post pane with comments"></a>

**A meme-site client in the site's own look.** Category tree, infinite scroll, a post pane with full comment
threads, filters, inline video and native sign-in, with no ads or cookie walls.

<sub>🖼️ Rust · Slint · libmpv</sub> &nbsp; [**→ repo**](https://github.com/iTokajo/jbzdesktop)

</td>
</tr>
</table>

<sub>Chatbox and jbzdesktop screenshots use each app's built-in `--demo` data.</sub>

## 🧭 How it works

```mermaid
flowchart LR
    A["🔎 Research"] --> B["💬 Interview"] --> C["📐 Proposal"] --> D["🛠️ Build"] --> E["📦 Ship"]
```

| | Step | What happens |
|:-:|---|---|
| 🔎 | **Research** | Find the site's data endpoints and sign-in, list its features (what can be native, what can't), and capture its design: colors, fonts, density and layout. |
| 💬 | **Interview** | One round of questions: which features you want, what should work differently from the site, layout and theme, desktop extras, and the app's name. |
| 📐 | **Proposal** | A plan (`docs/plan.md`: screens, look, differences, milestones) plus mockups of the key screens in the site's style, for your approval. |
| 🛠️ | **Build** | Generate the app from `template/`, theme it after the site, connect the data, sign-in and desktop extras, then verify every screen by running it. |
| 📦 | **Ship** | Package for macOS, Linux and Windows. |

> [!TIP]
> Say **"just build it"** to skip the questions. You still get the proposal to approve.

## 🎁 What you get

<table>
<tr>
<td width="50%" valign="top">

#### 🎨 Looks like the site
- Design tokens for colors, fonts, radii and density
- Top-tab or sidebar navigation, light or dark widget styles
- Grid, shelf, list and full-width post-feed layouts
- Images at each item's own shape; text-only rows

#### 🪟 Feels like a desktop app
- Native window, navigation, search, back stack with cached pages
- Infinite scroll, detail pages with an "Open in browser" fallback
- Transparent title bar on macOS, embedded icon on Windows
- Accessible controls

</td>
<td width="50%" valign="top">

#### ⚡ Stays light
- Images load when their row appears and are released far off screen, so memory levels off on endless feeds
- Image downloader that crops and scales to display size, with a disk cache
- Software renderer: no GPU process

#### 📦 Ships complete
- Self-contained packages: native libraries (e.g. libmpv) bundled into the macOS `.app`, the Linux `lib/` folder and next to the Windows `.exe`
- Fonts compiled in, third-party licenses included
- Settings and sign-in stored locally (atomic writes, readable only by the user)
- `--demo` mode with sample data for UI work and screenshots
- Scripts for macOS `.app`, Linux and Windows builds in Docker, release archives, and a dev wrapper app for automated UI testing
- An optional, tested video module (`template/extras/mpv.rs`)

</td>
</tr>
</table>

**Stack:** Rust (edition 2024), Slint 1.19 with the software renderer, blocking `ureq` on plain threads (no
async runtime), `serde_json`, `image` and `dirs`. See [references/libraries.md](references/libraries.md).

## 🚀 Install

```sh
git clone https://github.com/iTokajo/desktopify-anything ~/.claude/skills/desktopify-anything
```

Or symlink a checkout there. Then just ask Claude Code:

```text
desktopify news.ycombinator.com
```

**Requirements:** Rust (stable). Optional: Python 3 with Pillow for icons, Docker for Linux/Windows builds.

## 🧰 Use without Claude

```sh
scripts/new-project.sh ~/Workspace/MyApp --name "My App" --site-url https://example.com
cd ~/Workspace/MyApp && cargo run -- --demo
```

Then fill in `src/api.rs` (see [references/recon.md](references/recon.md)).

## 🗂️ Layout

| Path | What |
|---|---|
| `SKILL.md` | The workflow and rules Claude follows |
| `scripts/new-project.sh` | Scaffolder |
| `template/` | The starter app |
| `references/` | Interview, recon, design, architecture, libraries, recipes, packaging |

## ⚖️ Notes

> [!IMPORTANT]
> Apps made with this are unofficial clients. Give them original names and icons, say they're not affiliated
> with the site, respect the site's terms and rate limits, and keep users' tokens on their own machine.

The template's About dialog shows Slint's attribution, as Slint's royalty-free license requires.

## 📄 License

[MIT](LICENSE)
