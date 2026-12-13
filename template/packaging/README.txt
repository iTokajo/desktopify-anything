__APP_NAME__

macOS
- Unzip, move "__APP_NAME__.app" to Applications.
- First open: right-click the app -> Open -> Open (the build is not notarized).

Windows
- Unzip anywhere and run "__APP_NAME_NOSPACE__.exe".
- If SmartScreen warns: More info -> Run anyway (the build is not signed).

Linux (x86_64, glibc 2.36+: Debian 12+, Ubuntu 22.10+, Fedora 37+)
- Extract, then run ./install.sh (or just run ./__CRATE__).
- Needs the usual desktop libraries: fontconfig, xkbcommon, D-Bus.

Arch Linux
- sudo pacman -U __CRATE__-<version>-1-x86_64.pkg.tar.zst

Not affiliated with or endorsed by the owner of __SITE_URL__.
