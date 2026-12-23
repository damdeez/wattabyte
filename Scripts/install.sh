#!/bin/zsh
# Builds Wattz, installs it in /Applications and opens it from there.
set -euo pipefail

cd "${0:A:h}/.."
derived_data="build/release"
product="$derived_data/Build/Products/Release/Wattz.app"
destination="/Applications/Wattz.app"

xcodebuild -project Wattz.xcodeproj -scheme Wattz -configuration Release \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived_data" -quiet build

if pkill -x Wattz; then
    while pgrep -xq Wattz; do
        sleep 0.1
    done
fi

rm -rf "$destination"
ditto "$product" "$destination"
# Leave only one copy for Spotlight and Launch Services to find.
rm -rf "$product"
open "$destination"
echo "Installed $destination"
