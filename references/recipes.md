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

### Form login (site's own login call)

When recon found a plain login request (login + password, no captcha
token): a native dialog with the site's own wording, which POSTs exactly what
the site's JS sends (same headers, CSRF token from the page if it uses one)
and keeps only the session cookies from `Set-Cookie`. Handle the steps the
site has: a 2FA code step, a "new device, check your e-mail" notice, and the
site's own error text (wrong password, rate limit) shown in the dialog. The
password lives only in the dialog's field and the one request; never save
or log it. Test it with the user's real account, and give a `--demo` path
(any login works; a magic password shows the 2FA step) for UI work.

### Cookie session

When the site has only cookie auth: document how the user copies the needed
cookies from their browser's dev tools into the app's sign-in dialog (one
field per cookie, or a pasted `name=value; …` header). Store them in
`Config.session`, send them as a `Cookie` header, and keep the cookie jar
updated from `Set-Cookie` if the site rotates them. Warn that signing out
in the browser may invalidate them. Never automate past captchas or 2FA.

### When sign-in seems to need a browser

If the login call truly needs a captcha token or a JS challenge, the options
in order are: (1) cookie paste (above); (2) the site's OAuth with the
system-browser loopback flow, if it has OAuth; (3) only with the user's
explicit OK, a **login-only** system webview (`WKWebView` via `objc2` on
macOS, WebView2 on Windows, WebKitGTK on Linux) that shows the site's login
page, reads the session cookies once signed in, and closes. It is the one
exception to "no webview": never for browsing, and say so plainly when
offering it.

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

Copy `template/extras/mpv.rs` and follow `template/extras/README.md` (about
150 lines of wiring in a shipped app). It loads libmpv at run time with
`libloading`, from the package first (`Contents/Frameworks`, `lib/`, next to
the `.exe`), renders with mpv's software render API on its own thread at the
size the video is shown, and hands frames to Slint with the newest-frame-only
slot. **Bundle libmpv** on every platform (packaging.md); a system copy is
only the fallback for development. Stream URLs that need resolving come
from yt-dlp (see "Bundled helpers").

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
`tray-icon` + `muda` menus (tray icons compiled in with `include_bytes!`); on close, hide the window instead of quitting when
the user chose "Keep running". Start with `--hidden` for login items.

## Local cache (SQLite)

For instant start-up with lots of data: `rusqlite` with `bundled`, file 0600,
`journal_mode=WAL`, `synchronous=NORMAL`, a `schema_version` and a
`format_version` (bump to drop data parsed the old way). A dedicated writer
thread receives snapshots over `mpsc`; the UI never waits for it. Bound it
(e.g. 150 chats × 40 messages). Never store cookies or keys there.

## Bundled helpers (yt-dlp and similar)

When a site needs an external tool, **ship it in the package** (bundling
rule): download the platform's build from its official release at package
time, verify the SHA-256 published with the release, and put it next to the
binary (`Contents/MacOS`, the Windows folder, Linux `bin/`), with its
license in `packaging/licenses/`. The app finds it with
`std::env::current_exe()`. Tools that the site keeps breaking (yt-dlp) may
also update themselves at run time into `app_dir()/bin` (checksum-verified,
at most daily, progress in the status line), but the bundled copy is what
the app starts with, so it works offline and on first launch.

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
