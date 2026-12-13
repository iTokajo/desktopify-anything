#!/bin/sh
# Scaffolds a new native desktop app from the desktopify-anything template.
#
#   new-project.sh <target-dir> --name "App Name" --site-url https://example.com \
#       [--site-name "Example"] [--crate appname] [--bundle-id dev.appname] \
#       [--description "..."] [--color '#6e8bff'] [--license MIT] \
#       [--github [--project-url https://github.com/owner/repo]] [--no-git] [--no-build]
#
# Fills the placeholders, makes a monogram icon (if Pillow is installed),
# runs `cargo build` and `cargo test`, and makes the first git commit.
# --github adds .github/workflows/release.yml (native builds of every
# platform + a GitHub release on each `v*` tag); it does not create the
# repository. --license takes an SPDX id (default: LicenseRef-Proprietary,
# i.e. all rights reserved); MIT also writes the LICENSE file.
set -e
SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TEMPLATE="$SKILL_DIR/template"

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
[ $# -ge 1 ] || usage
TARGET="$1"; shift
NAME=""; SITE_URL=""; SITE_NAME=""; CRATE=""; BUNDLE_ID=""; DESCRIPTION=""; COLOR="#6e8bff"; GIT=1; BUILD=1; GITHUB=0; LICENSE_ID="LicenseRef-Proprietary"; PROJECT_URL=""
while [ $# -gt 0 ]; do
  case "$1" in
    --name) NAME="$2"; shift 2 ;;
    --site-url) SITE_URL="$2"; shift 2 ;;
    --site-name) SITE_NAME="$2"; shift 2 ;;
    --crate) CRATE="$2"; shift 2 ;;
    --bundle-id) BUNDLE_ID="$2"; shift 2 ;;
    --description) DESCRIPTION="$2"; shift 2 ;;
    --color) COLOR="$2"; shift 2 ;;
    --github) GITHUB=1; shift ;;
    --license) LICENSE_ID="$2"; shift 2 ;;
    --project-url) PROJECT_URL="$2"; shift 2 ;;
    --no-git) GIT=0; shift ;;
    --no-build) BUILD=0; shift ;;
    *) echo "unknown option: $1"; usage ;;
  esac
done
[ -n "$NAME" ] && [ -n "$SITE_URL" ] || { echo "--name and --site-url are required"; usage; }
SITE_URL="${SITE_URL%/}"
NAME_NOSPACE=$(printf '%s' "$NAME" | tr -d ' ')
[ -n "$CRATE" ] || CRATE=$(printf '%s' "$NAME" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9\n' '-' | sed 's/--*/-/g; s/^-//; s/-$//')
[ -n "$SITE_NAME" ] || SITE_NAME=$(printf '%s' "$SITE_URL" | sed -E 's#^[a-z]+://(www\.)?##; s#/.*##')
[ -n "$BUNDLE_ID" ] || BUNDLE_ID="dev.$(printf '%s' "$CRATE" | tr -d '-')"
[ -n "$DESCRIPTION" ] || DESCRIPTION="Native desktop app for $SITE_NAME"
if [ -z "$PROJECT_URL" ]; then
  OWNER=""
  [ "$GITHUB" = 1 ] && command -v gh >/dev/null && OWNER=$(gh api user -q .login 2>/dev/null || true)
  if [ -n "$OWNER" ]; then PROJECT_URL="https://github.com/$OWNER/$CRATE"; else PROJECT_URL="$SITE_URL"; fi
fi

if [ -e "$TARGET" ] && [ -n "$(ls -A "$TARGET" 2>/dev/null)" ]; then
  echo "refusing: $TARGET exists and is not empty"; exit 1
fi
mkdir -p "$TARGET"
TARGET="$(cd "$TARGET" && pwd)"
cp -R "$TEMPLATE/." "$TARGET/"
mv "$TARGET/packaging/linux/__CRATE__.desktop" "$TARGET/packaging/linux/$CRATE.desktop"
if [ "$GITHUB" = 1 ]; then
  mkdir -p "$TARGET/.github/workflows"
  mv "$TARGET/extras/github/release.yml" "$TARGET/.github/workflows/release.yml"
  sed -i.bak -e '/<!-- github -->/d' -e '/<!-- \/github -->/d' "$TARGET/README.md"
else
  sed -i.bak -e '/<!-- github -->/,/<!-- \/github -->/d' "$TARGET/README.md"
fi
rm -rf "$TARGET/extras/github" "$TARGET/README.md.bak"

# Escape for sed replacement (| is the delimiter).
esc() { printf '%s' "$1" | sed -e 's/[\\|&]/\\&/g'; }
find "$TARGET" -type f \( -name '*.rs' -o -name '*.toml' -o -name '*.slint' -o -name '*.sh' -o -name '*.md' \
    -o -name '*.txt' -o -name '*.desktop' -o -name 'Dockerfile' -o -name '.gitignore' -o -name '*.py' -o -name 'Cargo.lock' \
    -o -name 'PKGBUILD' -o -name '*.yml' -o -name '*.env' \) | while read -r f; do
  sed -i.bak \
    -e "s|__APP_NAME_NOSPACE__|$(esc "$NAME_NOSPACE")|g" \
    -e "s|__APP_NAME__|$(esc "$NAME")|g" \
    -e "s|__CRATE__|$(esc "$CRATE")|g" \
    -e "s|__BUNDLE_ID__|$(esc "$BUNDLE_ID")|g" \
    -e "s|__SITE_URL__|$(esc "$SITE_URL")|g" \
    -e "s|__SITE_NAME__|$(esc "$SITE_NAME")|g" \
    -e "s|__DESCRIPTION__|$(esc "$DESCRIPTION")|g" \
    -e "s|__LICENSE__|$(esc "$LICENSE_ID")|g" \
    -e "s|__PROJECT_URL__|$(esc "$PROJECT_URL")|g" \
    "$f"
  rm -f "$f.bak"
done

if [ "$LICENSE_ID" = MIT ]; then
  AUTHOR=$(git config user.name 2>/dev/null || true)
  [ -n "$AUTHOR" ] || AUTHOR="$NAME authors"
  sed -e "s|__YEAR__|$(date +%Y)|" -e "s|__AUTHOR__|$(esc "$AUTHOR")|" "$SKILL_DIR/scripts/MIT-LICENSE.txt" > "$TARGET/LICENSE"
fi

if python3 -c 'import PIL' 2>/dev/null; then
  LETTER=$(printf '%s' "$NAME" | cut -c1)
  python3 "$TARGET/scripts/make-icons.py" --letter "$LETTER" --color "$COLOR" >/dev/null && echo "icon: monogram '$LETTER' ($COLOR)"
else
  echo "icon: kept the template icon (pip install pillow, then scripts/make-icons.py)"
fi

if [ "$BUILD" = 1 ]; then
  (cd "$TARGET" && cargo build && cargo test --quiet)
fi

if [ "$GIT" = 1 ] && [ ! -d "$TARGET/.git" ]; then
  (cd "$TARGET" && git init -q -b main && git add -A && git commit -qm "Scaffold $NAME from desktopify-anything")
  echo "git: initial commit made"
fi

echo
echo "Created $NAME in $TARGET"
echo "  crate: $CRATE   bundle id: $BUNDLE_ID   site: $SITE_URL   license: $LICENSE_ID"
[ "$GITHUB" = 1 ] && echo "  release workflow: .github/workflows/release.yml (project URL $PROJECT_URL)"
echo "  try:   cd \"$TARGET\" && cargo run -- --demo"
