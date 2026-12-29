#!/bin/zsh
# Builds Wattabyte, installs it in /Applications and opens it from there.
# Passes any build settings on to Xcode, such as CODE_SIGN_IDENTITY=- to build without an Apple account.
set -euo pipefail

cd "${0:A:h}/.."
derived_data="build/release"
product="$derived_data/Build/Products/Release/Wattabyte.app"
destination="/Applications/Wattabyte.app"

xcodebuild -project Wattabyte.xcodeproj -scheme Wattabyte -configuration Release \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived_data" "$@" -quiet build

if pkill -x Wattabyte; then
    while pgrep -xq Wattabyte; do
        sleep 0.1
    done
fi

rm -rf "$destination"
ditto "$product" "$destination"
# Leave only one copy for Spotlight and Launch Services to find.
rm -rf "$product"
open "$destination"
echo "Installed $destination"
