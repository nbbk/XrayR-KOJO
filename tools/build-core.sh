#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
target=${1:?Specify target, for example linux-64}
tag=$(cat VERSION)
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
export GOOS=${target%%-*} CGO_ENABLED=0
case "$GOOS" in linux|freebsd|android) ;; *) exit 2 ;; esac
unset GOARM GOMIPS
case "${target#*-}" in
  64) GOARCH=amd64 ;;
  32) GOARCH=386 ;;
  arm64-v8a) GOARCH=arm64 ;;
  arm32-v5|arm32-v6|arm32-v7a) GOARCH=arm; export GOARM="${target##*v}"; GOARM=${GOARM%a} ;;
  mips32) GOARCH=mips ;;
  mips32le) GOARCH=mipsle ;;
  mips64|mips64le|ppc64le|s390x|riscv64) GOARCH=${target#*-} ;;
  *) exit 2 ;;
esac
export GOARCH
if [[ ! -d core ]]; then unzip -q "XrayR-${tag#v}.zip"; fi
mkdir -p dist
root=$PWD
out=$(mktemp -d)
trap 'rm -rf -- "$out"' EXIT
cd core
build() {
  go build -mod=readonly -buildvcs=false -trimpath -ldflags="-s -w -buildid=" -o "$out/$1" .
}
build XrayR
if [[ "$GOARCH" == mips || "$GOARCH" == mipsle ]]; then GOMIPS=softfloat build XrayR_softfloat; fi
go mod verify
cp LICENSE README.md KOJO.txt release/config/{dns.json,route.json,custom_inbound.json,custom_outbound.json,rulelist,geoip.dat,geosite.dat} "$out/"
cp release/config/config.yml.example "$out/config.yml"
cd "$out"
file XrayR
go version -m XrayR | grep -F "GOARCH=$GOARCH"
go version -m XrayR | grep -F "GOOS=$GOOS"
if [[ "$target" == linux-64 && "$(uname -m)" == x86_64 ]]; then
  ./XrayR version | grep -F "XrayR ${tag#v}-kojo"
fi
zip -q "$root/dist/XrayR-$target.zip" ./*
