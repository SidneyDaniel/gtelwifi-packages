#!/usr/bin/env bash
set -euo pipefail
: "${APK_SIGNING_KEY:?APK_SIGNING_KEY is missing}"
[[ -f keys/gtelwifi-ci.rsa.pub ]]
keydir=$(mktemp -d "${RUNNER_TEMP:-/tmp}/apk-key.XXXXXX")
trap 'rm -rf "$keydir"' EXIT
chmod 700 "$keydir"
umask 077
printf '%s\n' "$APK_SIGNING_KEY" > "$keydir/key.rsa"
unset APK_SIGNING_KEY
# Source is read-only. Key is not in source, artifact, cache, image or Pages branch.
# Network disabled while the secret is mounted; only trusted in-repo code runs.
docker run --rm --network none --user "$(id -u):$(id -g)" \
  --cap-drop ALL --security-opt no-new-privileges \
  --tmpfs "/run/signing:mode=0700,uid=$(id -u),gid=$(id -g)" --tmpfs /tmp:mode=1777 \
  --mount "type=bind,src=$keydir/key.rsa,dst=/run/signing/key.rsa,readonly" \
  --mount "type=bind,src=$PWD,dst=/src,readonly" \
  --mount "type=bind,src=$PWD/incoming,dst=/incoming" \
  --mount "type=bind,src=$PWD/pages,dst=/pages" \
  gtelwifi-signing
# Signing runs as the runner user; no root-owned artifacts are produced.
