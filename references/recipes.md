# Recipes

Add-ons the reference apps needed, in the shape that worked. Each recipe
is a module next to the template's (`src/<name>.rs`) plus a little wiring in
`main.rs` and `ui/app.slint`.

## Sign-in

Keep all sign-in state in `Config.session` (saved 0600). Refresh tokens on a
worker thread just before a request (`Ctx::token()` pattern: lock config,
clone the session, refresh without the lock, write back and save). Show the
user's name in the sidebar and a "Sign out" that clears the session.

### OAuth device flow (best when the provider has it)

The user types a short code at the provider's page in their own browser; the
app never sees their password. Used by the video and music apps with Google
("TVs and Limited Input devices" client).

1. `POST <device_code_url>` with `client_id`, `scope` → `device_code`,
   `user_code`, `verification_url` (Google spells it `verification_url`, the
   RFC `verification_uri`: accept both with `#[serde(alias)]`), `interval`,
   `expires_in`.
2. Show `user_code` large, a "Copy" and an "Open page" button (`open::that_detached`).
3. Poll `POST <token_url>` with `grant_type=urn:ietf:params:oauth:grant-type:device_code`
   every `interval` s; `authorization_pending` → keep waiting, `slow_down`
   → interval += 5, `access_denied`/`expired_token` → stop with a message.
   Read the body even on 4xx (`http_status_as_error(false)`).
4. Sleep in 250 ms steps checking a cancel `AtomicBool`, so "Cancel" is instant.
5. Refresh with `grant_type=refresh_token` when `now + 60 >= expires_at`.

### OAuth authorization code (loopback)

For official APIs without a device flow: bind `127.0.0.1:0`, open
`<authorize_url>?redirect_uri=http://127.0.0.1:<port>/cb&code_challenge=…`
(PKCE S256), accept one HTTP request with `std::net::TcpListener`, answer a
tiny "You can close this tab" page, exchange the code. No web framework needed.

### Cookie session

When the site has only cookie auth: document how the user copies the needed
cookies from their browser's dev tools into the app's sign-in dialog (one
field per cookie, or a pasted `name=value; …` header). Store them in
`Config.session`, send them as a `Cookie` header, and keep the cookie jar
updated from `Set-Cookie` if the site rotates them. Warn that signing out
in the browser may invalidate them. Never automate past captchas or 2FA.

### Build-time secrets (OAuth client ids, API keys)

Read them in `build.rs` from env vars (`<APP>_CLIENT_ID`) or a git-ignored
file (`oauth_client.json`, `secrets.json`), emit
`cargo:rustc-env=<APP>_EMBEDDED_CLIENT_ID=…`, read with `env!()`; warn (not
fail) when missing and let the app ask for one at run time. Add
`cargo:rerun-if-env-changed` / `rerun-if-changed`. For installed apps the
client secret is not confidential, but it still stays out of git.

## Media keys and "Now Playing" (souvlaki)

`media.rs` wraps `souvlaki::MediaControls`: `PlatformConfig { dbus_name: "<crate>",
display_name: "<App>", hwnd }`. On Windows the HWND is needed: get it a
moment after start (`Timer::single_shot(50 ms)`) through
`WinitWindowAccessor` + `raw_window_handle`. Events go to the UI thread via
`with_app`. Call `set_metadata` on track change and `set_playback` with the
position on play/pause/seek. Failures only log; the app works without it.

## Video playback (libmpv)

Load libmpv at run time with `libloading` (look next to the executable, in
`Contents/Frameworks` on macOS, then system paths), so the app still opens and
browses without it and says what's missing. Use mpv's software render API on
its own thread at the size the video is shown; hand frames to Slint as
`Image::from_rgba8` with the newest-frame-only slot described in
architecture.md. Stream URLs from sites that need it come from yt-dlp,
downloaded at run time (see "Run-time helpers").

## Audio playback (cpal + symphonia)

Decode with `symphonia` (only the codecs needed), resample with `rubato` to the
device rate, play with `cpal` through a lock-free ring buffer; an HTTP reader
thread feeds the decoder with range requests so seeking works. Volume and EQ
are applied in the output callback.

## Notifications

`notify-rust`. On macOS call `notify_rust::set_application(<bundle id>)` once
before the first notification (in a dev build without a bundle, borrow
`com.apple.Terminal`), or macOS shows "Where is use_default?". Sound names:
`"default"` (macOS), `"message-new-instant"` (Linux), `"Default"` (Windows).
Don't notify for the chat or item the user is looking at, or muted ones.

## Unread badge

- macOS: `NSApplication::sharedApplication(mtm).dockTile().setBadgeLabel(…)`
  via `objc2-app-kit`, on the main thread (`MainThreadMarker::new()`).
- Elsewhere: put the count in the window title (`(3) App`); Windows taskbar
  overlay and Linux launcher badges come with packaging.

## Tray / run in background

Only for apps that must keep running with the window closed (messaging). Use
`tray-icon` + `muda` menus; on close, hide the window instead of quitting when
the user chose "Keep running". Start with `--hidden` for login items.

## Local cache (SQLite)

For instant start-up with lots of data: `rusqlite` with `bundled`, file 0600,
`journal_mode=WAL`, `synchronous=NORMAL`, a `schema_version` and a
`format_version` (bump to drop data parsed the old way). A dedicated writer
thread receives snapshots over `mpsc`; the UI never waits for it. Bound it
(e.g. 150 chats × 40 messages). Never store cookies or keys there.

## Run-time helpers (yt-dlp and similar)

When a site needs a big external tool, don't bundle it: download it on first
use from its official GitHub release into `app_dir()/bin`, verify the SHA-256
published with the release, unpack (`flate2` + a small `unzip.rs`), mark
executable, check for updates in the background at most daily, and report
progress in the status line.

## Clipboard

Shell out: `pbcopy` (macOS), `clip` (Windows), `wl-copy` → `xclip -selection
clipboard` → `xsel -b -i` (Linux), writing to stdin. Or `arboard` if images
are needed.

## Keyboard shortcuts

Handle them in the root `FocusScope` in `app.slint`: Ctrl on Linux/Windows
and Cmd (`meta`) on macOS both count. Return `reject` for anything
unhandled so text fields still get keys. Re-focus the scope after dialogs
close (`changed show-x => { keys.focus(); }`).

## Tabs

Each tab is a `Vec<View>` back stack; `App` holds `tabs` + `active`. Restore
open tabs (and positions) from `Config` on start. Ctrl/Cmd+T/W, Ctrl+Tab,
middle-click to open in a new tab.
