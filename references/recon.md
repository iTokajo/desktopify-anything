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

Many sites are mixed: server-rendered HTML pages with small JSON calls for
the interactive parts (comments, search, votes). Use JSON where it exists and
parse HTML for the rest; that's normal, not a failure.

## Is there a JSON API? (settle it before parsing HTML)

Users often assume one exists. Check, in this order, and write down what
each check found:

1. **Network traffic** of the page (below), including lazy parts: scroll
   comments and infinite lists into view first.
2. **The site's JS bundle**: fetch the main `app.js`/chunks and grep for
   quoted paths and parameter objects: `"/api/`, `"/v1/`, `"/ajax/`,
   `fetch(`, `axios.`, `params:{`, `per_page`, `cursor`. This found search,
   sort values and filters on an HTML-first site in minutes.
3. **`api.` / `m.` subdomains and app APIs**: request a few paths; error
   messages that differ per prefix reveal the route table. A mobile app's
   private API that needs the app's own keys or signatures is out of reach;
   say so.
4. **JSON on HTML routes**: try the same page URL with
   `Accept: application/json` and `X-Requested-With: XMLHttpRequest`.
5. **Existing open-source clients**: `gh search repos <site>` and
   `gh search code <site-domain>`, then grep their code for URLs. If they
   all scrape HTML, there likely is no public JSON for that data.

## HTML sites

- Find one feed item's markup first (`javascript_tool`:
  `document.querySelector('<item selector>').outerHTML`), then write the
  parser against real pages saved as test fixtures (`tests/fixtures/*.html`).
- Hand parsing with `str::find` between stable markers works for simple,
  regular markup; the `scraper` crate (CSS selectors) is better when the
  markup is nested or irregular. Decode HTML entities either way.
- Look for data in attributes the site's own JS reads (`data-*`, inline
  `<script>` JSON, Vue/React props); they are often cleaner than the text.
- Pagination is usually a "next page" link or `?page=N`: follow the link
  the page gives rather than guessing the pattern.

## Doing the recon with the browser tools

Use the built-in browser (`mcp__Claude_Browser__*`) or Claude in Chrome.

1. Open the site; let the user sign in themselves if screens need an account
   (never type their password).
2. For each screen: navigate to it, then `read_network_requests` with a
   `urlPattern` like `api`, `graphql`, `json`, `/v1/`, `youtubei`, `ajax`.
   Fetch the response body of the promising request by its `requestId`.
   `read_network_requests` only shows what was fetched since the page
   loaded and filters by URL text; to see everything, scroll lazy sections
   into view and list
   `performance.getEntriesByType('resource').map(e => e.name)` with
   `javascript_tool`.
3. Note: method, URL, query/body, the headers that matter (client name and
   version headers, `x-*` headers, `Authorization`, CSRF tokens), and which
   cookies are sent.
4. Scroll to the end of a list to catch the **pagination** request (a
   `cursor`, `continuation`, `after`, `page`, or `offset`).
5. Try the search box to catch the **search** request.
6. Open one item to catch the **detail** request.
7. Replay a request outside the browser (`curl` with the same headers) to see
   which headers and cookies are truly required. Do it carefully, because
   sites answer validation errors with bare 404s and edges are flaky:
   - start from the **exact** request the site sends (same query, page
     sizes, `Accept`, `X-Requested-With`), and change **one thing at a time**;
   - repeat each replay 2–3 times before concluding anything (the same URL
     can 404, then 200 a second later; the app then needs a retry);
   - don't conclude "the User-Agent is blocked" until the exact browser
     request also fails from `curl`.
   Never put the user's cookies or tokens in a URL, a log, a commit or chat.
8. **Read what a flag does before acting on its name.** A page variable like
   `tfa.prompt` may be a "turn on 2FA" reminder, not a login step: find the
   code that reads it (often a lazy JS chunk) first.
9. **Look at the site signed in as well as signed out** when it has
   accounts: menus, categories and sections often differ (more categories,
   adult sections, personal feeds). Ask the user to sign in in the browser
   pane during recon. In the app, read menus from the pages it already
   loads, with the recon list as a fallback, instead of hard-coding them.

`javascript_tool` helps to inspect embedded state:
`Object.keys(window).filter(k => k.startsWith('__'))`, or
`document.querySelector('#__NEXT_DATA__')?.textContent.slice(0, 2000)`.

## Auth: what kind is it?

First find the **actual login request**: grep the JS bundle for `/login`,
`/auth/`, `password`, `signin`, and note the URL and the fields it sends.
A credential-free probe (an empty POST) often returns a validation error that
lists the required fields; that's enough, and it never tries a password.
A reCAPTCHA script on the login page doesn't mean the login call needs a
captcha token (it may guard only registration or password reset): check the
fields. Note 2FA and "new device" e-mail steps too.

| What you see | What the app does (see recipes.md) |
|---|---|
| Public data, no auth | Nothing; maybe a static client key the site's JS sends |
| OAuth with a device-code / "TV" flow | Device flow: user enters a code in their own browser. Best option when available |
| Official API with OAuth (auth-code) | Loopback redirect: listen on `127.0.0.1:<port>`, open the browser, catch the code |
| Personal API token / app password | A field in the app's settings, saved in `Config.session` |
| Cookie session only | User pastes cookies once (documented), or the app does the site's own login form if it is a plain POST without captcha. Never automate around captchas or 2FA |
| Form login (POST of login + password, no captcha token) | Native sign-in dialog (with the 2FA step if the site has one); store only the session cookies (recipes.md). The user types their own password; never automate around captchas or 2FA |

## Terms

Find and read the site's terms of service (footer: "Regulamin", "Terms",
"ToS"; often a PDF) and note what they say about automated access,
third-party clients or apps, scraping, ads, and their protected look and
content. Report it in the proposal. If they forbid automated access or
third-party clients, tell the user before building; it's their call and
their account. PDFs on macOS without extra tools: a few lines of Swift with
PDFKit (`PDFDocument(url:)?.string`) run with `swift file.swift`; `textutil`
doesn't read PDF.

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
- Add a unit test with a trimmed real response or HTML page (saved under
  `tests/fixtures/` or inline) for each parser, so site changes show up as
  test failures.
- Retry once on a failed request for endpoints you saw being flaky; show the
  site's own error text when it gives one.

## When something can't be native

Say so plainly and offer the nearest native option:
- DRM video (Widevine/FairPlay): can't be played natively; open in browser.
- Canvas/WebGL-only apps (editors, maps, games): native only for the
  surrounding data (lists, files, settings); the canvas stays on the web.
- Heavy bot protection or request signing in obfuscated JS: may need a
  run-time helper (like yt-dlp for video URLs) or isn't feasible.
