# Packaging

The template's `scripts/` produce unsigned betas for all three platforms
from a Mac. Linux and Windows builds made in Docker are cross-compiled and not
run; say so when reporting, unless you tested them on those systems.

## macOS

`scripts/bundle-macos.sh [--universal]` → `target/release/<App>.app`:
Info.plist (bundle id, version from Cargo.toml, `LSMinimumSystemVersion 11.0`,
`NSHighResolutionCapable`), `icon.icns`, ad-hoc `codesign -s -`. Users open
it the first time with right-click → Open. For distribution: Developer ID
signing + `notarytool` + `stapler`. Bundling native libraries (libmpv):
copy into `Contents/Frameworks` and fix paths with `dylibbundler -of -b -x … -p @loader_path/`.

## Linux and Windows (Docker)

`scripts/build-docker.sh` builds an image from `docker/Dockerfile`
(`rust:1-bookworm` + X11/Wayland/fontconfig/dbus dev packages + `mingw-w64`)
and runs `cargo build --release` for `x86_64-unknown-linux-gnu` and
`x86_64-pc-windows-gnu`, sharing `~/.cargo/registry`, output in
`target/docker/`. glibc of bookworm (2.36) is the minimum on Linux.

Windows: the GNU target avoids the MSVC SDK; `winresource` embeds the icon
(needs `x86_64-w64-mingw32-windres`, which mingw-w64 provides). If a
dependency needs MSVC, use `cargo-xwin` with `x86_64-pc-windows-msvc`
instead (it downloads the MSVC CRT and SDK; the user accepts Microsoft's
license by using it).

## Release archives

`scripts/package.sh` → `dist/`: macOS `.app` zipped with `ditto`, Windows
folder with the `.exe` and `README.txt` zipped, Linux tarball with the binary,
icon, `.desktop` file and a per-user `install.sh`. Publish with
`gh release create v<version> dist/*` once the user agrees.

## Icons

`scripts/make-icons.py --from art.png` (Pillow) writes `assets/icon/`:
PNGs (64–1024), `icon.ico`, `icon.icns`. The window icon is `icon-256.png`
(referenced from `app.slint`). Design an original icon: never the site's logo.

## Home page (optional)

The reference apps keep `docs/index.html`, `docs/privacy.html` and a
screenshot (taken in `--demo`) for GitHub Pages; a privacy page is required
when registering OAuth clients with most providers.
