#!/bin/bash
# Installs the latest Trinco release in Applications, or updates the copy that is there.
# Usage: curl -fsSL https://raw.githubusercontent.com/JoaoMatos/trinco/main/scripts/install.sh | bash
set -euo pipefail

# Everything is in a function, so a download that stops halfway runs nothing.
main() {
  local url="https://github.com/JoaoMatos/trinco/releases/latest/download/Trinco.zip"
  local app="/Applications/Trinco.app"
  # Only accept an app signed with the key used for every release.
  local signer='=identifier "io.github.joaomatos.trinco" and certificate leaf = H"c6dfc285a1b43726d968c58e51056ec9f59d2748"'

  [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 26 ] || fail "Trinco needs macOS 26 or later."
  [ -w /Applications ] || fail "You need an administrator account to install in Applications."

  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  echo "Downloading Trinco…"
  # TRINCO_ZIP installs a local file instead, to try a build before releasing it.
  if [ -n "${TRINCO_ZIP:-}" ]; then cp "$TRINCO_ZIP" "$tmp/Trinco.zip"
  else curl -fsSL -o "$tmp/Trinco.zip" "$url" || fail "The download did not work. Nothing was changed."; fi
  ditto -x -k "$tmp/Trinco.zip" "$tmp/new"
  codesign --verify --strict -R "$signer" "$tmp/new/Trinco.app" 2>/dev/null \
    || fail "The download is not signed as expected. Nothing was changed."

  # Trinco gives Caps Lock back when it quits, so wait for it.
  if pkill -x Trinco; then
    for _ in {1..20}; do pgrep -x Trinco >/dev/null || break; sleep 0.25; done
  fi
  if [ -e "$app" ]; then mv "$app" "$tmp/old.app"; fi
  if ! ditto "$tmp/new/Trinco.app" "$app"; then
    rm -rf "$app"
    if [ -e "$tmp/old.app" ]; then mv "$tmp/old.app" "$app"; fi
    fail "Could not copy Trinco to Applications."
  fi
  open "$app"
  echo "Trinco $(defaults read "$app/Contents/Info" CFBundleShortVersionString) is installed and running. Look for it in the menu bar."
}

fail() { echo "$1" >&2; exit 1; }

main
