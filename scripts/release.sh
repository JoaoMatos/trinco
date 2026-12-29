#!/bin/bash
# Publishes the current commit as a GitHub release, which scripts/install.sh then installs.
# Usage: scripts/release.sh 0.2.0 (also set MARKETING_VERSION in the Xcode project)
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:?Give a version, for example 0.2.0}"

[ -z "$(git status --porcelain)" ] || { echo "Commit your changes first." >&2; exit 1; }
git fetch -q origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "Push to main first." >&2; exit 1; }

scripts/build.sh
built=$(defaults read "$PWD/build/Trinco.app/Contents/Info" CFBundleShortVersionString)
[ "$built" = "$version" ] || { echo "The app says $built, not $version. Change MARKETING_VERSION." >&2; exit 1; }
gh release create "v$version" build/Trinco.zip --target "$(git rev-parse HEAD)" --title "Trinco $version" --generate-notes
