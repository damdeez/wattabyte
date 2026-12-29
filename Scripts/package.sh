#!/bin/zsh
# Builds build/Wattabyte.zip, the file to attach to a GitHub release. Signs it and has Apple notarize it,
# so it opens without a warning. That needs two things on this Mac, both from an Apple Developer account:
# - a "Developer ID Application" certificate
# - a notary login saved with: xcrun notarytool store-credentials <name>
#   It belongs to the account, not the app, so this uses the one saved as "plop" unless NOTARY_PROFILE says otherwise.
#   macOS hides it while the screen is locked, and notarytool then says it doesn't exist.
set -euo pipefail

cd "${0:A:h}/.."
derived_data="build/package"
app="$derived_data/Build/Products/Release/Wattabyte.app"
zip="build/Wattabyte.zip"

zip_app() {
    rm -f "$zip"
    ditto -c -k --keepParent "$app" "$zip"
}

# Notarizing needs a timestamp from Apple, and refuses the debugging entitlement Xcode adds to builds.
xcodebuild -project Wattabyte.xcodeproj -scheme Wattabyte -configuration Release \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived_data" \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Developer ID Application" \
    OTHER_CODE_SIGN_FLAGS=--timestamp CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
    -quiet clean build
codesign --verify --strict "$app"

zip_app
xcrun notarytool submit "$zip" --keychain-profile "${NOTARY_PROFILE:-plop}" --wait
# Attaches Apple's approval, so the app opens offline too. Fails if Apple turned it down.
xcrun stapler staple "$app"
spctl --assess --type execute "$app"
zip_app
# Leave only the installed copy for Spotlight and Launch Services to find.
rm -rf "$app"
echo "Packaged $zip"
