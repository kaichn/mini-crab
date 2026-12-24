#!/bin/zsh
# Makes dist/MiniCrab-<version>-macos.zip: a universal (Apple silicon + Intel) app with its SHA-256.
# With a "Developer ID Application" certificate and a stored notary login it is signed, notarized and stapled:
#   xcrun notarytool store-credentials minicrab-notary --apple-id <you> --team-id <team>   (asks for an app-specific password)
# Without them it is ad-hoc signed, and macOS asks the user to allow it (see the README).
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(tr -d "[:space:]" < VERSION)
# Built outside Documents (its file provider adds attributes that break codesign), copied into dist/ only as a zip.
STAGE=$HOME/Library/Caches/minicrab-build/dist
APP="$STAGE/Mini Crab.app"
mkdir -p dist
PROFILE=minicrab-notary
DEVID=$(security find-identity -v -p codesigning | awk '/"Developer ID Application:/ {print $2; exit}')
NOTARIZE=0
if [ -n "$DEVID" ] && xcrun notarytool history --keychain-profile $PROFILE >/dev/null 2>&1; then NOTARIZE=1; fi
[ $NOTARIZE = 1 ] || { DEVID=-; echo "NOT notarized: no Developer ID certificate or no '$PROFILE' login (see the top of this script)"; }
SIGN_ID=$DEVID NOTARIZE=$NOTARIZE ARCHS="arm64 x86_64" APP="$APP" ./scripts/bundle.sh
if [ $NOTARIZE = 1 ]; then
  ditto -c -k --keepParent "$APP" "$STAGE/notarize.zip"
  xcrun notarytool submit "$STAGE/notarize.zip" --keychain-profile $PROFILE --wait | tee "$STAGE/notary.log"
  grep -q "status: Accepted" "$STAGE/notary.log"
  xcrun stapler staple "$APP"
  spctl --assess --type execute -v "$APP"
fi
ZIP="dist/MiniCrab-$VERSION-macos.zip"
rm -f "$ZIP" "$ZIP.sha256"
ditto -c -k --keepParent --norsrc "$APP" "$ZIP"
(cd dist && shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256")
echo "built $ZIP"; cat "$ZIP.sha256"
lipo -archs "$APP/Contents/MacOS/MiniCrab"
