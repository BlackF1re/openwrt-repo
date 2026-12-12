#!/usr/bin/env bash
set -Eeuo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
output="$(realpath -m "${1:-$here/build}")"
commit=910c90d29a1fa7b4e82eb4c23934f5a12548798f
version="$(cat "$here/VERSION")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git init -q "$work/src"
git -C "$work/src" remote add origin https://github.com/beck-8/subs-check.git
git -C "$work/src" fetch --depth=1 origin "$commit"
git -C "$work/src" checkout --detach FETCH_HEAD
test "$(git -C "$work/src" rev-parse HEAD)" = "$commit"
for p in "$here"/patches/*.patch; do
  git -C "$work/src" apply --check "$p"
  git -C "$work/src" apply "$p"
done
mkdir -p "$output"
cd "$work/src"
go version
go mod download
go mod verify
CGO_ENABLED=0 go test -tags=headless -mod=readonly ./app ./proxy ./check ./save/...
CGO_ENABLED=0 GOOS=linux GOARCH=mipsle GOMIPS=softfloat \
  go build -tags=headless -mod=readonly -trimpath -buildvcs=false \
  -ldflags="-s -w -X main.Version=${version%.*}-r${version##*.} -X main.CurrentCommit=910c90d" \
  -o "$output/subs-check" .
cp LICENSE "$output/LICENSE"
git diff --binary > "$output/applied.patch"
printf '%s\n' "$commit" > "$output/UPSTREAM_COMMIT"
cd "$output"
sha256sum subs-check > SHA256SUMS
file subs-check
