#!/bin/zsh
# Builds build/Wattabyte.zip, the file to attach to a GitHub release. Signs it and has Apple notarize it,
# so it opens without a warning. That needs two things on this Mac, both from an Apple Developer account:
# - a "Developer ID Application" certificate
# - a notary login saved with:
#   xcrun notarytool store-credentials notary --keychain ~/Library/Keychains/login.keychain-db
#   Without --keychain, macOS hides the login while the screen is locked.
#
# To release a version:
# 1. Change MARKETING_VERSION, in Debug and Release, in the Xcode project in a pull request.
# 2. Once it's merged, run this script from an up-to-date main.
# 3. Publish it, with the new version as the tag, because the app's update check reads it:
#    gh release create v1.0 build/Wattabyte.zip --generate-notes
# 4. Put the new version and the zip's checksum (shasum -a 256 build/Wattabyte.zip) in the Homebrew cask,
#    or Homebrew keeps installing the old one:
#    https://github.com/damdeez/homebrew-tap/blob/main/Casks/wattabyte.rb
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
# Postprocessing strips the debug symbols, which contain the paths of files on this Mac.
xcodebuild -project Wattabyte.xcodeproj -scheme Wattabyte -configuration Release \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived_data" \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Developer ID Application" \
    OTHER_CODE_SIGN_FLAGS=--timestamp CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
    DEPLOYMENT_POSTPROCESSING=YES \
    -quiet clean build
codesign --verify --strict "$app"

zip_app
xcrun notarytool submit "$zip" --wait \
    --keychain-profile notary --keychain ~/Library/Keychains/login.keychain-db
# Attaches Apple's approval, so the app opens offline too. Fails if Apple turned it down.
xcrun stapler staple "$app"
spctl --assess --type execute "$app"
zip_app
# Leave only the installed copy for Spotlight and Launch Services to find.
rm -rf "$app"
echo "Packaged $zip"
