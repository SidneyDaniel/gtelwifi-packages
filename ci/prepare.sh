#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source ci/versions.env
: "${CI_STATE:=${RUNNER_TEMP:-/tmp}/gtelwifi-ci}"
mkdir -p "$CI_STATE"
# No personal pmbootstrap config or host workdir is reused.
if [[ ! -d "$CI_STATE/pmbootstrap/.git" ]]; then
  git clone --depth 1 --branch "$PMBOOTSTRAP_VERSION" https://gitlab.postmarketos.org/postmarketOS/pmbootstrap.git "$CI_STATE/pmbootstrap"
fi
[[ $(python3 "$CI_STATE/pmbootstrap/pmbootstrap.py" --version) == "$PMBOOTSTRAP_VERSION" ]]
if [[ ! -d "$CI_STATE/pmaports/.git" ]]; then
  git init "$CI_STATE/pmaports"
  git -C "$CI_STATE/pmaports" remote add origin https://gitlab.postmarketos.org/postmarketOS/pmaports.git
fi
git -C "$CI_STATE/pmaports" fetch --depth 1 origin "$PMAPORTS_COMMIT"
git -C "$CI_STATE/pmaports" checkout --detach FETCH_HEAD
[[ $(git -C "$CI_STATE/pmaports" rev-parse HEAD) == "$PMAPORTS_COMMIT" ]]
[[ -z $(git -C "$CI_STATE/pmaports" status --porcelain) ]]
for name in cliamp quickshell sxmo-dwm-gtelwifi-gaps; do
  mkdir -p "$CI_STATE/pmaports/temp/$name"
  cp -a "recipes/$name/." "$CI_STATE/pmaports/temp/$name/"
done
for name in linux-samsung-gtelwifi device-samsung-gtelwifi; do
  # Replace only the reviewed recipe; materialized patches do not escape the overlay.
  rm -rf "$CI_STATE/pmaports/device/archived/$name"
  cp -a "recipes/$name" "$CI_STATE/pmaports/device/archived/$name"
done
mkdir -p "$CI_STATE/work"
cat > "$CI_STATE/pmbootstrap.cfg" <<CFG
[pmbootstrap]
aports = $CI_STATE/pmaports
work = $CI_STATE/work
device = samsung-gtelwifi
is_default_channel = False
service_manager = openrc
[providers]
[mirrors]
CFG
python3 "$CI_STATE/pmbootstrap/pmbootstrap.py" -c "$CI_STATE/pmbootstrap.cfg" -y work_migrate
printf 'pmaports=%s\npmbootstrap=%s\npmbootstrap_commit=%s\narch=%s\n' \
  "$PMAPORTS_COMMIT" "$PMBOOTSTRAP_VERSION" "$(git -C "$CI_STATE/pmbootstrap" rev-parse HEAD)" "$ARCH" > "$CI_STATE/toolchain.txt"
