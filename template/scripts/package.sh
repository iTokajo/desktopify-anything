#!/bin/sh
# Packages releases into dist/: macOS app zip, Windows zip, Linux tar.gz.
# Run scripts/bundle-macos.sh and scripts/build-docker.sh first; missing
# platforms are skipped. Everything the app needs ships inside the package:
# - Windows: every DLL in packaging/windows/ goes next to the .exe
# - Linux: target/docker/linux-libs/ goes to lib/ (found through the rpath)
# - all: packaging/licenses/ (third-party licenses) goes to licenses/
set -e
cd "$(dirname "$0")/.."
V=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -1)
N="__APP_NAME_NOSPACE__"
rm -rf dist && mkdir -p dist/stage
if [ -d "target/release/__APP_NAME__.app" ]; then
  if [ -d packaging/licenses ]; then
    rm -rf "target/release/__APP_NAME__.app/Contents/Resources/licenses"
    cp -R packaging/licenses "target/release/__APP_NAME__.app/Contents/Resources/licenses"
  fi
  ditto -c -k --keepParent "target/release/__APP_NAME__.app" "dist/$N-$V-macos.zip"
fi
WEXE=target/docker/x86_64-pc-windows-gnu/release/__CRATE__.exe
if [ -f "$WEXE" ]; then
  W="dist/stage/$N-$V-windows-x64"
  mkdir -p "$W"
  cp "$WEXE" "$W/__APP_NAME_NOSPACE__.exe"
  cp packaging/README.txt "$W/README.txt"
  for f in packaging/windows/*.dll; do [ -f "$f" ] && cp "$f" "$W/"; done
  [ -d packaging/licenses ] && cp -R packaging/licenses "$W/licenses"
  (cd dist/stage && zip -qr "../$N-$V-windows-x64.zip" "$(basename "$W")")
fi
LBIN=target/docker/x86_64-unknown-linux-gnu/release/__CRATE__
if [ -f "$LBIN" ]; then
  L="dist/stage/$N-$V-linux-x86_64"
  mkdir -p "$L"
  cp "$LBIN" "$L/__CRATE__"
  cp assets/icon/icon-256.png "$L/__CRATE__.png"
  cp packaging/linux/__CRATE__.desktop packaging/linux/install.sh "$L/"
  cp packaging/README.txt "$L/README.txt"
  if [ -d target/docker/linux-libs ] && [ -n "$(ls target/docker/linux-libs)" ]; then
    mkdir -p "$L/lib" && cp target/docker/linux-libs/* "$L/lib/"
  fi
  [ -d packaging/licenses ] && cp -R packaging/licenses "$L/licenses"
  tar -C dist/stage -czf "dist/$N-$V-linux-x86_64.tar.gz" "$(basename "$L")"
fi
rm -rf dist/stage
ls -la dist
