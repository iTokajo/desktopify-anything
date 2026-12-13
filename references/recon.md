# Recon: finding a website's API

Goal: for every screen the app will have, know the request that returns its
data, the fields to read, how paging works, and what auth it needs. Write it
in the project's `docs/api-notes.md`. One good recon pass is what makes a
one-shot build possible; guessing endpoints is what makes it fail.

## Order of preference

1. **Official public API** (documented, versioned, with keys or OAuth).
   Stable, but often limited or rate-limited. Check `<site>/developers`,
   `api.<site>`, and the site's docs.
2. **The JSON endpoints the site's own front end calls.** Most modern sites
   are single-page apps backed by JSON (REST, GraphQL, or an internal RPC like
   YouTube's innertube). This is what the reference apps use: the data is
   complete and it's what the website shows.
3. **Server-rendered HTML**, when there is no JSON. Look first for data
   embedded in the page (`<script id="__NEXT_DATA__">`, `window.__INITIAL_STATE__`,
   `application/ld+json`); parse that as JSON. Only scrape markup as a last
   resort (add the `scraper` crate then).
4. **RSS/Atom/oEmbed** feeds are a cheap extra for lists on blogs and news sites.

## Doing the recon with the browser tools

Use the built-in browser (`mcp__Claude_Browser__*`) or Claude in Chrome.

1. Open the site; let the user sign in themselves if screens need an account
   (never type their password).
2. For each screen: navigate to it, then `read_network_requests` with a
   `urlPattern` like `api`, `graphql`, `json`, `/v1/`, `youtubei`, `ajax`.
   Fetch the response body of the promising request by its `requestId`.
3. Note: method, URL, query/body, the headers that matter (client name and
   version headers, `x-*` headers, `Authorization`, CSRF tokens), and which
   cookies are sent.
4. Scroll to the end of a list to catch the **pagination** request (a
   `cursor`, `continuation`, `after`, `page`, or `offset`).
5. Try the search box to catch the **search** request.
6. Open one item to catch the **detail** request.
7. Replay a request outside the browser (`curl` with the same headers) to see
   which headers and cookies are truly required. Strip until it breaks.
   Never put the user's cookies or tokens in a URL, a log, a commit or chat.

`javascript_tool` helps to inspect embedded state:
`Object.keys(window).filter(k => k.startsWith('__'))`, or
`document.querySelector('#__NEXT_DATA__')?.textContent.slice(0, 2000)`.

## Auth: what kind is it?

| What you see | What the app does (see recipes.md) |
|---|---|
| Public data, no auth | Nothing; maybe a static client key the site's JS sends |
| OAuth with a device-code / "TV" flow | Device flow: user enters a code in their own browser. Best option when available |
| Official API with OAuth (auth-code) | Loopback redirect: listen on `127.0.0.1:<port>`, open the browser, catch the code |
| Personal API token / app password | A field in the app's settings, saved in `Config.session` |
| Cookie session only | User pastes cookies once (documented), or the app does the site's own login form if it is a plain POST without captcha. Never automate around captchas or 2FA |

If the site's terms forbid automated access or third-party clients, tell the
user before building; it's their call and their account.

## Mapping onto the model

- Each sidebar entry → `Route::Nav(key)` → one endpoint.
- Search → `Route::Search(q)`; item pages → `Route::Item(id)`. Make `id`
  whatever the detail endpoint needs (you can pack two values: `"kind:id"`).
- Pagination token → `Page.continuation`; the next call returns an untitled
  first section that `main.rs` appends to the last one.
- `web_url` on pages and items keeps "Open in browser" working for anything
  the app doesn't do natively.

## Parsing rules

- Parse into `serde_json::Value` and read with `api::at` / `api::s` /
  `api::find_all`; skip items missing required fields instead of failing.
- Strip HTML from text fields (a tiny tag stripper is enough) and decode
  entities; format numbers and dates the way the site does.
- Keep raw field names out of `main.rs` and the UI.
- Add a unit test with a trimmed real response (saved under `tests/` or
  inline) for each parser, so site changes show up as test failures.

## When something can't be native

Say so plainly and offer the nearest native option:
- DRM video (Widevine/FairPlay): can't be played natively; open in browser.
- Canvas/WebGL-only apps (editors, maps, games): native only for the
  surrounding data (lists, files, settings); the canvas stays on the web.
- Heavy bot protection or request signing in obfuscated JS: may need a
  run-time helper (like yt-dlp for video URLs) or isn't feasible.
