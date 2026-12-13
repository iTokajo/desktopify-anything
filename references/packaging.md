# Packaging

## Bundle everything

The packaged app must run on a clean machine with nothing installed: no
Homebrew, no apt packages, no first-run downloads. Prefer bundling every
time there's a choice:

| What | Where it goes |
|---|---|
| Native libraries loaded at run time (libmpv, …) | macOS `Contents/Frameworks/`, Linux `lib/` next to the binary (rpath `$ORIGIN/lib`, set in `build.rs`), Windows next to the `.exe` |
| Fonts | compiled into the binary (`import "fonts/X.ttf";` in `app.slint`) |
| Icons, tray icons, sounds, small data | compiled in (`@image-url`, `include_bytes!`) |
| Helper tools (yt-dlp, …) | in the package next to the binary, checksum-verified at package time |
| Licenses of everything above | `packaging/licenses/` → shipped in every package |

Only the base system stays outside: the OS's own libraries (libc, Cocoa,
Win32), the display and GPU stack (X11/Wayland, GL/Vulkan drivers), audio
servers (ALSA/PulseAudio/PipeWire), fontconfig and D-Bus on Linux.

Mind the licenses: mpv and ffmpeg builds (Homebrew's, distro packages) are
often GPL. Shipping them is fine for a free app, but the package must carry
their license texts and say where their source is; tell the user when the
app bundles GPL components, since it matters if they distribute it.

The scripts below produce unsigned betas for all three platforms from a Mac.
Linux and Windows builds made in Docker are cross-compiled and not run; say
so when reporting, unless you tested them on those systems.

## macOS

`scripts/bundle-macos.sh [--universal]` → `target/release/<App>.app`:
Info.plist (bundle id, version from Cargo.toml, `LSMinimumSystemVersion 11.0`,
`NSHighResolutionCapable`), `icon.icns`, ad-hoc `codesign -s -`.

Native libraries: `BUNDLE_DYLIBS="libmpv.2.dylib" scripts/bundle-macos.sh`
copies each named library from Homebrew's lib folders into
`Contents/Frameworks` with all its dependencies (`dylibbundler`, installed
with `brew install dylibbundler`, which counts as installing software: ask
first), removes the duplicate `LC_RPATH` entries dylibbundler leaves (current
dyld refuses such libraries and the app would silently load Homebrew's copy
instead), sets bundle-relative install names, re-signs, and **fails if
anything in the bundle still points to `/opt/homebrew`, `/usr/local` or
`/opt/local`**. Then run the bundled app and check the libraries it actually
loaded:

```bash
open "target/release/<App>.app"; sleep 3
lsof -p "$(pgrep -f '<App>.app/Contents/MacOS')" | grep -E "homebrew|/usr/local|/opt/local"   # must print nothing
```

(Exercise the feature that loads the library first, e.g. play a video.) To
test what a user without Homebrew sees, temporarily rename the Homebrew
library and run the bundle.

Users open an ad-hoc signed app the first time with right-click → Open. For
distribution: Developer ID signing + `notarytool` + `stapler`.

## Linux and Windows (Docker)

`scripts/build-docker.sh` builds an image from `docker/Dockerfile`
(`rust:1-bookworm` + X11/Wayland/fontconfig/dbus dev packages + `mingw-w64`)
and runs `cargo build --release` for `x86_64-unknown-linux-gnu` and
`x86_64-pc-windows-gnu`, sharing `~/.cargo/registry`, output in
`target/docker/`. glibc of bookworm (2.36) is the minimum on Linux.

Linux libraries: `LINUX_PACKAGES="libmpv2" BUNDLE_LINUX_LIBS="libmpv.so.2"
scripts/build-docker.sh` installs the packages in the image and collects
each library plus its dependencies into `target/docker/linux-libs/`, leaving
out the base system listed above. `scripts/package.sh` ships them in `lib/`;
the binary finds them through its `$ORIGIN/lib` rpath (or, for libraries
loaded with `libloading`, because the loader code looks in `lib/` first).

Windows libraries: put the DLLs in `packaging/windows/` (e.g.
`libmpv-2.dll` from an mpv "dev" build), with their source, version and
SHA-256 in that folder's README; every DLL there ships next to the `.exe`.
The GNU target avoids the MSVC SDK; `winresource` embeds the icon (needs
`x86_64-w64-mingw32-windres`, which mingw-w64 provides). If a dependency
needs MSVC, use `cargo-xwin` with `x86_64-pc-windows-msvc` instead (it
downloads the MSVC CRT and SDK; the user accepts Microsoft's license by
using it).

## Release archives

`scripts/package.sh` → `dist/`: macOS `.app` zipped with `ditto`, Windows
folder with the `.exe`, DLLs, `README.txt` and `licenses/` zipped, Linux
tarball with the binary, `lib/`, icon, `.desktop` file, a per-user
`install.sh` and `licenses/`. Publish with `gh release create v<version>
dist/*` once the user agrees.

## Icons

`scripts/make-icons.py --from art.png` (Pillow) writes `assets/icon/`:
PNGs (64–1024), `icon.ico`, `icon.icns`. The window icon is `icon-256.png`
(referenced from `app.slint`). Design an original icon: never the site's logo.

## Home page (optional)

The reference apps keep `docs/index.html`, `docs/privacy.html` and a
screenshot (taken in `--demo`) for GitHub Pages; a privacy page is required
when registering OAuth clients with most providers.
