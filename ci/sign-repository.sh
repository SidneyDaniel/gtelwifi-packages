#!/bin/sh
# Runs only inside the isolated signing container, after dependencies are installed.
set -eu
umask 077
[ -s /run/signing/key.rsa ]
mkdir -p /run/signing/public
cp /src/keys/gtelwifi-ci.rsa.pub /run/signing/public/
openssl rsa -in /run/signing/key.rsa -pubout -out /run/signing/derived.pub 2>/dev/null
openssl pkey -pubin -in /run/signing/public/gtelwifi-ci.rsa.pub -outform DER -out /run/signing/expected.der
openssl pkey -pubin -in /run/signing/derived.pub -outform DER -out /run/signing/actual.der
cmp /run/signing/expected.der /run/signing/actual.der
python3 /src/ci/resign.py /incoming /run/signing/public/gtelwifi-ci.rsa.pub /run/signing/key.rsa
# Existing APKs must already verify against the same persistent key.
repo=/pages/packages/edge/armv7
mkdir -p "$repo"
for f in "$repo"/*.apk; do
  [ -e "$f" ] || continue
  apk --keys-dir /run/signing/public verify "$f"
done
python3 /src/ci/merge.py /incoming "$repo"
cd "$repo"
umask 022
apk --arch armv7 --keys-dir /run/signing/public index --output APKINDEX.tar.gz.new ./*.apk
abuild-sign -k /run/signing/key.rsa -p /run/signing/public/gtelwifi-ci.rsa.pub APKINDEX.tar.gz.new
# apk verify is intended for packages; use apk update to verify the index as a client.
mv APKINDEX.tar.gz.new APKINDEX.tar.gz
tar -xOzf APKINDEX.tar.gz APKINDEX | grep -q '^P:'
mkdir -p /tmp/client/etc/apk/keys /tmp/client/lib/apk/db
apk --root /tmp/client --arch armv7 --initdb --no-network --no-scripts add
cp /run/signing/public/* /tmp/client/etc/apk/keys/
printf '%s\n' "$repo" > /tmp/client/etc/apk/repositories
apk --root /tmp/client --arch armv7 --no-network update
sha256sum ./*.apk APKINDEX.tar.gz > SHA256SUMS
chmod 644 ./*.apk APKINDEX.tar.gz SHA256SUMS
