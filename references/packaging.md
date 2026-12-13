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

What gets bundled is declared once, in `packaging/bundle.env` (macOS and
Linux libraries and the packages providing them) and
`packaging/windows/libs.txt` (Windows DLLs with URLs and SHA-256). Local
builds and the release workflow both read them, so they produce the same
packages.

## Where builds run

Build each platform **natively on its own OS**; the scripts work on the OS
they run on:

| On | Build | Package |
|---|---|---|
| macOS | `scripts/bundle-macos.sh` | `scripts/package.sh` |
| Linux | `cargo build --release`, `scripts/collect-linux-libs.sh` | `scripts/package.sh` |
| Windows (Git Bash) | `scripts/fetch-windows-libs.sh`, `cargo build --release` (MSVC) | `scripts/package.sh` |
| Arch Linux | `scripts/build-arch.sh` | (makes the package itself) |

- **Developing on a Mac** (only then): `scripts/build-docker.sh`
  cross-compiles Linux and Windows in Docker, and `scripts/package.sh`
  packages them too. These are built but not run; say so when reporting.
- **With a GitHub repository**: `.github/workflows/release.yml` builds
  every platform natively on GitHub's runners on each `v*` tag (below).
  That is the way to get tested-on-their-OS builds for all platforms.

All packages are unsigned betas unless signing is set up.

## macOS

`scripts/bundle-macos.sh [--universal]` → `target/release/<App>.app`:
Info.plist (bundle id, version from Cargo.toml, `LSMinimumSystemVersion 11.0`,
`NSHighResolutionCapable`), `icon.icns`, ad-hoc `codesign -s -`.

Native libraries: with `BUNDLE_DYLIBS="libmpv.2.dylib"` (and
`BREW_PACKAGES="mpv"`) in `packaging/bundle.env`, `scripts/bundle-macos.sh`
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

## Linux

Native: install the dev packages (README) and `LINUX_PACKAGES`, then
`cargo build --release` and `scripts/collect-linux-libs.sh`. Build on the
oldest distribution you want to support: the glibc you build against is the
minimum. The release workflow and the Docker image both build on Debian 12
(glibc 2.36: runs on Debian 12+, Ubuntu 22.10+, Fedora 37+), so
`LINUX_PACKAGES` names are Debian 12's (e.g. `libmpv2`).

`scripts/collect-linux-libs.sh` copies each library in `BUNDLE_LINUX_LIBS`
plus its dependencies into `target/linux-libs/`, leaving out the base system
listed above, and sets each library's rpath to
`$ORIGIN` (`patchelf`): a library opened at run time finds its own
dependencies through its own rpath, not the executable's. `scripts/package.sh`
ships them in `lib/`; the binary finds linked ones through its `$ORIGIN/lib`
rpath, and `libloading` code looks in `lib/` first.

Size: a distro library brings its whole dependency tree. Debian's libmpv2
is about 180 libraries and 225 MB unpacked (~105 MB compressed), because
its ffmpeg is built with every codec and filter. That is fine for a first
release. For a smaller package, build a slim libmpv/ffmpeg with only the
codecs the site uses (mpv-build with `--disable-*` options) in the Docker
image, and bundle that instead. Check the result in a clean container (on a
Mac add `--platform linux/amd64`):

```bash
docker run --rm -v "$PWD/dist/<extracted-linux-folder>:/app" debian:bookworm-slim \
  sh -c 'ldd /app/lib/libmpv.so.2 | grep -v "/app/lib/"'   # only base-system libraries may remain
```

## Windows

Native: Rust with the MSVC toolchain (Visual Studio Build Tools), Git Bash
for the scripts. List the DLLs in `packaging/windows/libs.txt` (URL, SHA-256,
and the files to take from an archive, e.g. `libmpv-2.dll` from a pinned mpv
"dev" build); `scripts/fetch-windows-libs.sh` downloads and verifies them
into `packaging/windows/` (git-ignored), and every DLL there ships next to
the `.exe`. `winresource` embeds the icon.

## Linux and Windows from a Mac (Docker)

`scripts/build-docker.sh` builds an image from `docker/Dockerfile`
(`rust:1-bookworm` + X11/Wayland/fontconfig/dbus dev packages + `mingw-w64`
+ `LINUX_PACKAGES`), runs `cargo build --release` for
`x86_64-unknown-linux-gnu` and `x86_64-pc-windows-gnu` with output in
`target/docker/`, and runs `scripts/collect-linux-libs.sh` inside it. The GNU
Windows target avoids the MSVC SDK (`winresource` uses mingw's windres). If
a dependency needs MSVC, use `cargo-xwin` with `x86_64-pc-windows-msvc`
instead (it downloads the MSVC CRT and SDK; the user accepts Microsoft's
license by using it). Run `scripts/fetch-windows-libs.sh` before packaging
so the Windows zip has its DLLs.

## Arch Linux

`packaging/arch/PKGBUILD` builds the app from a source tarball and installs
the binary, `.desktop` file, icons and licenses under `/usr`. Arch packages
follow Arch's rules instead of the bundling rule: they **depend on system
packages** (add e.g. `'mpv'` to `depends` for every library in
`bundle.env`) and build from source with `makepkg`.

`scripts/build-arch.sh` makes the source tarball from the current commit
(`git archive`), fills `pkgver` and the checksum into `dist/arch/PKGBUILD`,
and runs `makepkg` (natively on Arch with `base-devel`, otherwise in an
`archlinux:base-devel` container), writing the `.pkg.tar.zst` and
`.SRCINFO`. makepkg's "Package contains reference to $srcdir" warning is
normal for Rust binaries (build paths in panic messages) and harmless.
Verified: the package builds this way in an `archlinux:base-devel`
container, with the version and checksum filled in. With a GitHub repository the release workflow does the same and
attaches the source tarball, so the PKGBUILD's `source` URL works for
anyone; publishing to the AUR is then pushing `PKGBUILD` and `.SRCINFO` to
`ssh://aur@aur.archlinux.org/<name>.git` (the user's AUR account, only on
their request).

## GitHub release workflow

Only when the user chose a GitHub repository (scaffold with `--github`).
`.github/workflows/release.yml` runs on each `v*` tag, and by hand from the
Actions tab ("Run workflow" builds without publishing):

- `build` matrix, native: `macos-latest` (Apple Silicon; `bundle-macos.sh`
  with `BREW_PACKAGES`) and `windows-latest` (MSVC,
  `fetch-windows-libs.sh`); each runs `package.sh` and uploads its package.
- `linux`: a `debian:bookworm` container (dev packages + `LINUX_PACKAGES`,
  `collect-linux-libs.sh`, `package.sh`).
- `arch`: `scripts/build-arch.sh` in an `archlinux:base-devel` container.
- `release`: collects everything, writes `SHA256SUMS.txt`, and publishes the
  release with `gh release create --generate-notes`.

Releasing a version:

1. Set `version` in `Cargo.toml`, then `cargo update -p <crate>` so
   `Cargo.lock` matches (the workflow builds with `--locked`; never edit
   versions in the lockfile with a text replace, it changes other crates
   with the same version too).
2. Commit and push, then `git tag v<version> && git push origin v<version>`.
3. Watch the run (`gh run watch <id> --exit-status` in the background), then
   download the release (`gh release download v<version>`) and check it:
   `shasum -a 256 -c SHA256SUMS.txt`, the macOS bundle has its libraries
   and no Homebrew paths, the Linux tarball has `lib/`, the PKGBUILD's
   checksum matches the source tarball.

Tested end to end on a private repository: all jobs pass (about 18 minutes;
the Arch and Windows jobs are the slowest) and the release holds the macOS,
Linux and Windows packages, the Arch package, PKGBUILD, SRCINFO, source
tarball and checksums. Keep the actions on their current major versions
(GitHub deprecates old Node runtimes; `actionlint` and the run's
annotations say when).

Intel Macs need an extra job on an Intel macOS runner (GitHub's labels
change; check the current one) or a `--universal` build when nothing is
bundled. Check a new workflow with `actionlint` before pushing, then push a
tag and watch the run (`gh run watch <id>` in the background); a failed job
is fixed and the tag re-pushed (`git tag -f`, `git push -f origin <tag>`,
after deleting the draft or failed release).

## Release archives

`scripts/package.sh` → `dist/` (names carry the version, OS and
architecture), plus `SHA256SUMS.txt`: macOS `.app` zipped with `ditto`,
Windows folder with the `.exe`, DLLs, `README.txt` and `licenses/` zipped,
Linux tarball with the binary, `lib/`, icon, `.desktop` file, a per-user
`install.sh` and `licenses/`. Without the workflow, publishing by hand is
`gh release create v<version> dist/*`, only when the user asks.

## Icons

`scripts/make-icons.py --from art.png` (Pillow) writes `assets/icon/`:
PNGs (64–1024), `icon.ico`, `icon.icns`. The window icon is `icon-256.png`
(referenced from `app.slint`). Design an original icon: never the site's logo.

## Home page (optional)

The reference apps keep `docs/index.html`, `docs/privacy.html` and a
screenshot (taken in `--demo`) for GitHub Pages; a privacy page is required
when registering OAuth clients with most providers.
