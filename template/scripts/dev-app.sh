#!/bin/sh
# Runs a debug build as a minimal macOS app (bundle id __BUNDLE_ID__.dev), so
# computer-use tools can see, screenshot and click it. Extra arguments go to
# the app (e.g. --demo). Output goes to target/dev/app.log.
#
#   scripts/dev-app.sh --demo
#   scripts/dev-app.sh --stop
set -e
cd "$(dirname "$0")/.."
APP="target/dev/__APP_NAME__ Dev.app"
pkill -f "$APP/Contents/MacOS/" 2>/dev/null || true
[ "$1" = "--stop" ] && exit 0
cargo build
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp target/debug/__CRATE__ "$APP/Contents/MacOS/__CRATE__-bin"
cp assets/icon/icon.icns "$APP/Contents/Resources/icon.icns"
LOG="$PWD/target/dev/app.log"
cat > "$APP/Contents/MacOS/__CRATE__" <<SH
#!/bin/sh
exec "\$(dirname "\$0")/__CRATE__-bin" "\$@" >>"$LOG" 2>&1
SH
chmod +x "$APP/Contents/MacOS/__CRATE__"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>__APP_NAME__ Dev</string>
  <key>CFBundleIdentifier</key><string>__BUNDLE_ID__.dev</string>
  <key>CFBundleExecutable</key><string>__CRATE__</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleIconFile</key><string>icon</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
: > "$LOG"
open -g "$APP" --args "$@"
echo "Running $APP (bundle id __BUNDLE_ID__.dev); log: target/dev/app.log"
