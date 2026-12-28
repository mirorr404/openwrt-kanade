#!/bin/sh
# Update the Kanade version pin to a new upstream release.
# Usage: scripts/update-version.sh 0.3.2
# Only VERSION in scripts/versions.sh and the README move; the
# libcronet and glibc pins stay until re-tested by hand.
set -eu
version="${1:?usage: update-version.sh VERSION}"
cd "$(dirname "$0")/.."

old="$(sed -n 's/^VERSION="\(.*\)"/\1/p' scripts/versions.sh)"
[ -n "$old" ] || { echo "VERSION pin not found" >&2; exit 1; }
# Fail early if the upstream release does not exist.
curl -L --fail -o /dev/null \
  "https://github.com/ShirabeNetwork/Kanade/releases/download/v${version}/SHA256SUMS"
sed -i "s/^VERSION=\"${old}\"/VERSION=\"${version}\"/" scripts/versions.sh
sed -i "s/${old}/${version}/g" README.md
echo "updated $old -> $version"
