#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source ci/versions.env
: "${CI_STATE:=${RUNNER_TEMP:-/tmp}/gtelwifi-ci}"
name=${1:-cliamp}
case "$name" in
 cliamp|gtelwifi-session|quickshell|sxmo-dwm-gtelwifi-gaps|linux-samsung-gtelwifi|device-samsung-gtelwifi) ;;
 *) echo 'Unsupported package' >&2; exit 2;;
esac
pmb=(python3 "$CI_STATE/pmbootstrap/pmbootstrap.py" -c "$CI_STATE/pmbootstrap.cfg" -y --details-to-stdout -t 1800)
trap '"${pmb[@]}" shutdown || true' EXIT
"${pmb[@]}" checksum --verify "$name"
"${pmb[@]}" build --arch "$ARCH" --force "$name"
mkdir -p out
python3 ci/collect.py "$CI_STATE/work/packages" "$name" out
cp "$CI_STATE/toolchain.txt" out/toolchain.txt
printf '%s\n' "${GITHUB_SHA:-local}" > out/source-commit.txt
(cd out && sha256sum ./*.apk > SHA256SUMS)
# Public artifacts contain only packages and provenance, never workdir, keys or logs.
