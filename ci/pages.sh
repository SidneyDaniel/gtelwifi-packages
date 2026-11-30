#!/usr/bin/env bash
set -euo pipefail
: "${GH_TOKEN:?}"
: "${GITHUB_REPOSITORY:?}"
[[ "$GITHUB_REPOSITORY" == SidneyDaniel/gtelwifi-packages ]]
# Pass authorization as environment config, never a remote URL or command argument.
export GIT_CONFIG_COUNT=1
export GIT_CONFIG_KEY_0=http.https://github.com/.extraheader
GIT_CONFIG_VALUE_0="AUTHORIZATION: basic $(printf 'x-access-token:%s' "$GH_TOKEN" | base64 -w0)"
export GIT_CONFIG_VALUE_0
case "${1:-}" in
 fetch)
  mkdir pages
  git -C pages init
  git -C pages remote add origin "https://github.com/$GITHUB_REPOSITORY.git"
  # gh-pages is already provisioned. Fail rather than create/replace an unexpected branch.
  git -C pages fetch --depth=1 origin refs/heads/gh-pages
  git -C pages checkout -b gh-pages FETCH_HEAD
  [[ ! -L pages/packages && ! -L pages/packages/edge && ! -L pages/packages/edge/armv7 ]]
  ;;
 push)
  : "${SOURCE_SHA:?}"
  touch pages/.nojekyll
  git -C pages add -- packages/edge/armv7 .nojekyll
  if ! git -C pages diff --cached --quiet; then
    git -C pages -c user.name=gtelwifi-ci -c user.email=gtelwifi-ci@users.noreply.github.com \
      -c core.hooksPath=/dev/null commit -m "Publish ARMv7 packages from $SOURCE_SHA"
    # No force push: external updates cause a safe failure and require a fresh run.
    git -C pages -c core.hooksPath=/dev/null push origin HEAD:refs/heads/gh-pages
  fi
  ;;
 *) exit 2;;
esac
