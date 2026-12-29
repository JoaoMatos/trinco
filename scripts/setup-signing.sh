#!/bin/bash
# Creates a signing certificate that exists only on this Mac.
# With it, macOS recognises every new build as the same app and keeps the permission you gave.
# Keep the key private: anything signed with it could pass for your copy of Trinco.
set -euo pipefail
umask 077
dir="$HOME/.config/trinco-signing"
keychain="$dir/signing.keychain-db"
[ -e "$keychain" ] && { echo "Signing is already set up."; exit 0; }
mkdir -p "$dir"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/cert.cnf" <<'CNF'
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = Trinco Local Signing
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CNF
/usr/bin/openssl rand -hex 24 > "$dir/password"
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$tmp/cert.cnf" \
  -keyout "$tmp/key.pem" -out "$tmp/cert.pem" 2>/dev/null
/usr/bin/openssl pkcs12 -export -inkey "$tmp/key.pem" -in "$tmp/cert.pem" \
  -passout "file:$dir/password" -out "$tmp/identity.p12"

password=$(cat "$dir/password")
security create-keychain -p "$password" "$keychain"
security set-keychain-settings "$keychain"
security import "$tmp/identity.p12" -k "$keychain" -P "$password" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$keychain" >/dev/null
/usr/bin/openssl x509 -in "$tmp/cert.pem" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g' > "$dir/identity"
echo "Signing is ready."
