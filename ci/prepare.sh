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
[[ $(git -C "$CI_STATE/pmbootstrap" rev-parse HEAD) == "$PMBOOTSTRAP_COMMIT" ]]
printf '%s  %s\n' "$PMAPORTS_ARCHIVE_SHA256" vendor/pmaports-0564a3f.tar.gz | sha256sum -c -
mkdir -p "$CI_STATE/pmaports"
tar -xzf vendor/pmaports-0564a3f.tar.gz -C "$CI_STATE/pmaports"
git -C "$CI_STATE/pmaports" init -b master
git -C "$CI_STATE/pmaports" remote add origin https://gitlab.postmarketos.org/postmarketOS/pmaports.git
git -C "$CI_STATE/pmaports" add .
git -C "$CI_STATE/pmaports" -c user.name=gtelwifi-ci -c user.email=gtelwifi-ci@localhost commit -qm "Snapshot of $PMAPORTS_COMMIT"
git -C "$CI_STATE/pmaports" update-ref refs/remotes/origin/main HEAD
git -C "$CI_STATE/pmaports" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
for name in cliamp gtelwifi-session quickshell sxmo-dwm-gtelwifi-gaps; do
  mkdir -p "$CI_STATE/pmaports/temp/$name"
  cp -a "recipes/$name/." "$CI_STATE/pmaports/temp/$name/"
done
for name in linux-samsung-gtelwifi device-samsung-gtelwifi; do
  # Replace only the reviewed recipe; materialized patches do not escape the overlay.
  rm -rf "$CI_STATE/pmaports/device/archived/$name"
  cp -a "recipes/$name" "$CI_STATE/pmaports/device/archived/$name"
done
mkdir -p "$CI_STATE/work/cache_git"
PYTHONPATH="$CI_STATE/pmbootstrap" python3 -c 'import pmb.config; print(pmb.config.work_version)' > "$CI_STATE/work/version"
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
