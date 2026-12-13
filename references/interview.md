# Interview and proposal

Between research and building, the user decides what the app is: which of the
site's features it has, what works differently from the site, and how it is
laid out. Claude then proposes a design (plan plus mockups) and builds only
after the user approves it.

Do this **after** recon (recon.md) and design capture (design.md): concrete
questions about what the site really offers get better answers than generic
ones, and the proposal can only promise what is feasible.

## 1. Feature inventory

From recon, list every user-facing feature of the site, grouped by area, and
mark each:

- **native**: the data and actions are available; the app can do it.
- **native, needs sign-in**: same, behind the account.
- **browser**: possible only through "Open in browser" (e.g. checkout,
  account settings, editors), or not worth rebuilding.
- **not possible**: DRM, canvas-only, blocked by bot protection. Give the reason.

Show it as a compact table. It is the menu the user picks from.

## 2. Questions (one round, two at most)

Use AskUserQuestion: at most 4 questions per call, 2–4 options each,
`multiSelect` for feature picks, and a recommended option first, marked
"(Recommended)". The user can always answer "Other" in free text. With more
than four features in an area, group them ("Core reading", "Account
features", "Social") or list them in text and ask for the picks in a free-text
answer. Ask only what changes the build; use the defaults below for the rest
and say which defaults you used.

**Features**
- Which areas or features from the inventory should the app have? (multi-select)
- Which should the first version have, and which can wait?
- Sign in: required, optional (browse signed out), or not at all?

**What should work differently from the site**
- Anything to hide or filter? (ads, sponsored items, recommendations,
  short-form video, "trending", sections the user never uses)
- Annoyances to fix? (infinite feed → paged or "caught up", autoplay off,
  no read receipts, chronological order instead of algorithmic)
- Anything the site can't do that the app should? (offline/saved copies,
  local history, bulk actions, keyboard-first navigation, multiple accounts,
  tabs, download)

**Layout**
- Navigation: like the site (top tabs or sidebar), or the other one?
- One window, tabs, or list + detail panes side by side?
- Density: as on the site, more compact, or roomier?
- Theme: the site's light/dark, follow the system, or a fixed one?

**Desktop integration** (offer only what fits the site)
- Notifications and dock badge, tray icon / keep running in the background,
  start at login, media keys and Now Playing, global shortcut, open the
  site's links in the app.

**Repository and releases**
- Create a GitHub repository? Options: public, private, or no. Recommend
  "No" unless the user wants to share the app or download it on other
  machines; they can add one later.
  - **Yes:** the project gets `.github/workflows/release.yml` (scaffold
    with `--github`). Every `v*` tag then builds macOS, Linux, Windows and
    the Arch package natively on GitHub's runners and publishes a release
    with the downloads and SHA-256 sums. Creating the repository
    (`gh repo create`, with the chosen visibility) and pushing happen in
    the ship phase, with the answer here as the user's go-ahead.
  - **No:** no workflow; the build scripts (`scripts/`) package everything
    locally, natively on each OS (and Linux/Windows through Docker when
    developing on a Mac).
- License (ask with the repository question): MIT for a public repository
  unless the user picks another; otherwise none ("all rights reserved",
  `LicenseRef-Proprietary`). Passed to the scaffold as `--license`.

**Identity**
- App name: if the user already chose one, use it; if it is close to the
  site's brand, mention the trademark risk once and move on. Otherwise
  offer 2–3 original names (not the site's trademark), plus "Other".
- Icon: a monogram in the accent color, or a described motif.

Defaults when the user doesn't care (or said "just build it"): the site's
features marked native, signed-out browsing if the site allows it, the
site's navigation shape and scheme, no ads or sponsored items, notifications
only for messaging-type sites, media keys only for players, a monogram
icon, and no GitHub repository (local build scripts only; never create a
repository without the user's yes).

## 3. Proposal

Write `docs/plan.md` in the project folder. Scaffold as soon as the name is
known (it doesn't depend on any other decision), so the plan, mockups and
notes live in the project from the start. It contains:

1. **Summary**: one paragraph on what the app is and who it is for.
2. **Screens**: each screen with its route, layout (grid, shelf, list,
   reader, chat, player), data source, and the actions on it.
3. **Navigation**: sidebar or top tabs and its entries; tabs/panes; search
   scope; keyboard shortcuts.
4. **Look**: the design tokens from design.md (palette, fonts, radius,
   density, light/dark) and the site components carried over.
5. **Differences from the site**: what's hidden, what's changed, what's
   added.
6. **Desktop integration** chosen, and **what gets bundled** (libraries,
   fonts, helper tools) with their licenses.
7. **Distribution**: GitHub repository (public/private) with the release
   workflow, or local builds only; the license; which packages (macOS,
   Linux tarball, Windows zip, Arch package).
8. **Not included**: with reasons (browser-only, not possible, later).
9. **Milestones**: M1 = the smallest app worth using (usually browse +
   item page + search, themed); M2 = sign-in and personal sections; M3 =
   desktop integration and extras. Each milestone is a checklist.

### Mockups

Show 2–3 key screens (the main screen, an item page, and the most
distinctive one) as low-fidelity mockups in the site's style: the captured
palette and fonts, real-looking sample content, the chosen navigation, at
desktop size (about 1200×780). Build them only from what the template can
render (sidebar or top tabs, top bar, rows of grids, shelves, lists, detail
header, plus any custom view the plan adds), so the approved design is one
the app can match.

Write one HTML file per screen in `docs/mockups/` (fixed 1280×800 body,
the captured palette and fonts) and render each to a PNG next to it with
headless Chrome:

```bash
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new \
  --hide-scrollbars --window-size=1280,800 \
  --screenshot="$PWD/docs/mockups/1-feed.png" "file://$PWD/docs/mockups/1-feed.html"
```

(On Linux: `google-chrome` or `chromium`.) Show the user the PNG paths (and
look at them yourself with Read before showing). Inline chat widgets are too
narrow and are themed by the host, and the built-in browser pane refuses
page tools on `file://` tabs. Without Chrome, serve the folder with
`python3 -m http.server` and screenshot `http://localhost:<port>/…` in the
browser pane.

Keep the HTML mockups in the repo: they are the reference the finished app is
compared against (with the site's screenshots).

## 4. Approval

Present the plan's summary, the screens list and the mockups, then ask once:
approve, or what to change. Revise and show again until it is approved.
Nothing past scaffolding is built before approval; the approved plan is the
build checklist, and milestones are ticked off in `docs/plan.md` as they
are done. Later changes of mind update the plan first.
