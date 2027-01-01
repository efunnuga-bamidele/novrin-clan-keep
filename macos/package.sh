#!/bin/bash
# Builds dist/: the app and a disk image. The family's script does the work; this one takes everything private out of it.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck disable=SC1091
source ./app.env
../../novrin-kit/scripts/package-app.sh "$PWD" --app-only >/dev/null
app="dist/$NAME.app"
/usr/libexec/PlistBuddy -c "Set :NSHumanReadableCopyright Copyright © 2026 Novrin. MIT licence." "$app/Contents/Info.plist"
# The rendered pictures
ditto Sources/NovrinClanKeep/Art "$app/Contents/Resources/Art"
# The icon shows the rendered Keep, so it is drawn again now that the pictures are there
icons=$(mktemp -d "${TMPDIR:-/tmp}/novrin-icon.XXXXXX")
mkdir "$icons/icon.iconset"
"$app/Contents/MacOS/$EXECUTABLE" --export-icon "$icons/icon.png"
for size in 16 32 128 256 512; do
  sips -z $size $size "$icons/icon.png" --out "$icons/icon.iconset/icon_${size}x${size}.png" >/dev/null
  sips -z $((size * 2)) $((size * 2)) "$icons/icon.png" --out "$icons/icon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons/icon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
rm -r "$icons"
rm "$app/Contents/Resources/Art/icon.png"
# The compiler leaves the folders of this computer in the program, and with them the user's name
strip -S "$app/Contents/MacOS/$EXECUTABLE"
if LC_ALL=C grep -raqiF -e "$HOME" -e "$(id -un)" "$app"; then echo "A path or user name of this computer is still in the app." >&2; exit 1; fi
codesign --force --sign - --options runtime "$app"
codesign --verify --strict "$app"
work=$(mktemp -d "${TMPDIR:-/tmp}/novrin-package.XXXXXX")
trap 'rm -r "$work"' EXIT
ditto "$app" "$work/$NAME.app"
ln -s /Applications "$work/Applications"
hdiutil create -quiet -ov -volname "$NAME" -srcfolder "$work" -format UDZO "dist/$SLUG-$(cat VERSION)-$(uname -m).dmg"
ls -d "$PWD"/dist/*
