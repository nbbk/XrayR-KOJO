#!/usr/bin/env bash
# Run in a clean KOJO checkout. Keep source, license and tests together.
set -euo pipefail
cd "$(dirname "$0")/.."
tag=$(cat VERSION)
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
commit=944e8cd6a8376d6daa86e9e445b8afb8264c0b33
archive="XrayR-${tag#v}.zip"
[[ ! -e core && ! -e "$archive" ]] || { echo "Use a clean workspace" >&2; exit 1; }
git clone --depth=1 --branch v0.9.4 https://github.com/XrayR-project/XrayR.git core
[[ "$(git -C core rev-parse HEAD)" == "$commit" ]]
git -C core apply --check ../patches/metron.patch
git -C core apply ../patches/metron.patch
cp patches/metron_test.go core/api/sspanel/kojo_metron_test.go
sed -i "s/version  = \"0.9.4\"/version  = \"${tag#v}-kojo\"/" core/cmd/version.go
grep -Fq "version  = \"${tag#v}-kojo\"" core/cmd/version.go
printf 'XrayR-KOJO %s\nUpstream XrayR %s\nKOJO %s\nChanges: SSPanel legacy version handling, tests and version label.\n' \
  "$tag" "$commit" "$(git rev-parse HEAD)" > core/KOJO.txt
git -C core diff --check
zip -q -r "$archive" core -x 'core/.git/*'
unzip -tq "$archive"
