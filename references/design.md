# Design: make it look like the site

A desktopified app should feel like **the site's own desktop app**: someone
who uses the website recognizes it at once, by its colors, type, density,
navigation and the shape of its content. It should not look like the
template. This is a required part of every build, not polish for later.

"Inspired by" means the design language (palette, type, spacing, layout,
component shapes) adapted to a desktop window. Never copy the site's logo,
wordmark or illustrations, or make the app pass as official: the name and
icon stay original, and About says it is unofficial.

## 1. Capture (during recon)

With the browser tools, on the site's main screens (home or feed, an item
page, search), in both light and dark if the site has both. First dismiss
the cookie banner with the most private choice (often behind "more
options" → "reject") and close promos and pop-ups; note them as web-only
chrome the app leaves out.

1. **Screenshots** of each main screen at desktop width. The browser tool
   saves them in its own session folder: copy them from the path it
   reports into `docs/design/` in the project. They show the site's artwork,
   so add `docs/design/` to `.gitignore` if the repo is or may become public.
2. **Find the real class names first.** Generic selectors (`header`,
   `article`, `[class*=card]`) usually miss: sites use their own names
   (`.article`, `.article-title`, `nav.top`) and framework components. Use
   `read_page`/`find`, or the `outerHTML` of one feed item, to list the
   20–30 selectors that matter (page, header, nav link, active nav link,
   item, item title, meta, buttons, inputs, tags, counters). Read colors
   from the elements that draw them: a container's `color` is often just
   inherited.
3. **Design tokens** with `javascript_tool`, using a small helper over
   those selectors. The snippet below is a starting point to adapt, not a
   ready answer:

```js
(() => {
  const cs = (sel) => { const e = document.querySelector(sel); return e ? getComputedStyle(e) : null; };
  const pick = (sel, props) => { const c = cs(sel); return c ? Object.fromEntries(props.map(p => [p, c.getPropertyValue(p)])) : null; };
  const vars = {};
  for (const sheet of document.styleSheets) { try { for (const r of sheet.cssRules) {
    if (r.selectorText === ':root' || r.selectorText === 'html' || r.selectorText?.includes('[data-theme')) {
      for (const p of r.style) if (p.startsWith('--')) vars[p] = r.style.getPropertyValue(p).trim();
    } } } catch (e) {} }
  return {
    scheme: matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light',
    body: pick('body', ['background-color', 'color', 'font-family', 'font-size', 'line-height']),
    header: pick('header, [role=banner], nav', ['background-color', 'color', 'height', 'border-bottom']),
    link: pick('a', ['color', 'font-weight']),
    h1: pick('h1, h2', ['font-family', 'font-size', 'font-weight']),
    button: pick('button, [role=button]', ['background-color', 'color', 'border-radius', 'font-weight']),
    input: pick('input[type=search], input[type=text]', ['background-color', 'border', 'border-radius', 'height']),
    card: pick('article, [class*=card], li', ['background-color', 'border', 'border-radius', 'box-shadow', 'padding']),
    img: pick('main img', ['border-radius', 'aspect-ratio']),
    cssVars: Object.fromEntries(Object.entries(vars).slice(0, 120)),
  };
})()
```

   Replace the selectors with the ones found in step 2. CSS custom
   properties (`--color-*`, `--bg-*`, `--radius-*`) are often the cleanest
   source of the palette.
4. **Layout shape**, by looking:
   - Navigation: top bar with tabs, left sidebar, or both? Where is search?
   - Content: image cards in a grid, horizontal shelves, a dense text list,
     a two-pane list + detail, a chat, a reader?
   - Density: row heights, gaps, how much text per item, font sizes.
   - Image shapes: 16:9, square, round avatars, none.
   - The accent color and where it shows (links, selected tab, buttons).
5. Write the findings in `docs/api-notes.md` under "Design" (or a
   `docs/design.md`): the token values and the layout decisions.

## 2. Translate into the template

| Site | Template |
|---|---|
| page, header, surface, border, text, secondary-text, accent colors | `Theme.bg`, `bar-bg`/`bar-text`, `panel`, `border`, `text`, `dim`, `accent` (`ui/app.slint`) |
| light or dark | colors above + widget style in `build.rs` (`fluent-light` / `fluent-dark`) |
| body font | `Theme.font-family`, **embedded** in the binary (bundling rule): the site's font if its license allows (most Google Fonts are OFL; add the license to `packaging/licenses/`), otherwise an open font with the same feel. Put the `.ttf` files (regular + bold) in `ui/fonts/` and `import "fonts/Name-Regular.ttf";` at the top of `app.slint`; then the app looks the same on every machine. Use a system font only if nothing suitable may be shipped |
| base size, title size, heading weight | `font-size`, `title-size`, `heading-weight` |
| corner radius of cards/buttons, of images | `radius`, `image-radius` |
| bordered cards vs flat | `card-border`, `card-bg` |
| top tabs vs side menu | `top-nav`, `sidebar-width`, `bar-height` |
| density | `gap`, `card-width`, `list-row-height`, `text-row-height` |
| image shapes per section | `Section.image_aspect` in `api.rs` |
| icons | 24×24 SVG paths in `Icons` (and `api::NAV`): pick a set that matches the site's style (outlined vs filled, stroke weight). Material Symbols / Lucide paths are free; never trace the site's own logo |

Then go beyond tokens where the site's identity lives in its components:
a vote column on posts, a price/rating line on products, a round avatar
plus name header on profiles, a chat bubble view, a sticky player bar.
Add them as new row kinds or views (see architecture.md), styled with the
same tokens.

## 3. Adapt to the desktop

Keep the site's identity and use the window properly:
- Use the width: a sidebar or two panes (list + detail) where the mobile
  site would stack, and more columns in grids.
- Native conventions: keyboard shortcuts, the macOS inline title bar
  (leave room for the traffic lights), the system font when the site's own
  isn't available, scrollbars from the widget style.
- No web-only chrome: cookie banners, "open in app" prompts, sign-up nags,
  footers and ads are left out.

## 4. Check

Put a screenshot of the app (in `--demo` and live) next to the site's
screenshot of the same screen and compare colors, type, density and
layout. Fix the biggest differences, then check again. Do this for each
main screen before calling the app done.
