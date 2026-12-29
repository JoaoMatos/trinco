#!/bin/bash
# Builds build/Trinco.app and build/Trinco.zip.
set -euo pipefail
cd "$(dirname "$0")/.."
signing="$HOME/.config/trinco-signing"

swift test --quiet --package-path Core
xcodebuild -quiet -project Trinco.xcodeproj -scheme Trinco -configuration Release \
  -derivedDataPath build/DerivedData -destination 'generic/platform=macOS' \
  CURRENT_PROJECT_VERSION="$(git rev-list --count HEAD 2>/dev/null || echo 1)" build

rm -rf build/Trinco.app build/Trinco.zip
ditto build/DerivedData/Build/Products/Release/Trinco.app build/Trinco.app
if [ -e "$signing/identity" ]; then
  security unlock-keychain -p "$(cat "$signing/password")" "$signing/signing.keychain-db"
  # codesign only looks in listed keychains, so list ours for a moment and then restore the list.
  original=()
  while IFS= read -r line; do original+=("$line"); done \
    < <(security list-keychains -d user | sed -E 's/^ *"(.*)"$/\1/')
  trap 'security list-keychains -d user -s "${original[@]}"' EXIT
  security list-keychains -d user -s "${original[@]}" "$signing/signing.keychain-db"
  codesign --force --options runtime --timestamp=none \
    --sign "$(cat "$signing/identity")" build/Trinco.app
else
  echo "Note: run scripts/setup-signing.sh first, or macOS will ask for the permission again after every build."
fi
codesign --verify --strict build/Trinco.app
ditto -c -k --norsrc --noextattr --keepParent build/Trinco.app build/Trinco.zip
echo "Built build/Trinco.app"
