#!/usr/bin/env bash
set -Eeuo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bin="$(realpath "$1")"
out="$(realpath -m "$2")"
key="$(realpath "$3")"
tag="$(<"$here/VERSION")"
version="$tag-${SUBS_CHECK_APK_RELEASE:-r0}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

install -d "$out" "$work/root/usr/share/subs-check" "$work/root/usr/libexec"
install -Dm0755 "$here/files/subs-check.init" "$work/root/etc/init.d/subs-check"
install -m0755 "$here/files/subs-check-launch" "$here/files/subs-check-guard" "$work/root/usr/libexec/"
install -m0644 "$here/files/config.default" "$work/root/usr/share/subs-check/"
CGO_ENABLED=0 GOOS=linux GOARCH=mipsle GOMIPS=softfloat \
  go build -trimpath -ldflags="-s -w" -o "$work/root/usr/libexec/subs-check-nnp" "$here/files/nnp-exec.go"
gzip -n -c "$bin" > "$work/root/usr/share/subs-check/subs-check.gz"
sha256sum "$bin" | cut -d ' ' -f 1 > "$work/root/usr/share/subs-check/binary.sha256"

# The APK tooling must see uid 0 on the staging tree so the installed
# launcher and payload are owned by root, independent of the CI runner.
docker run --rm --platform linux/amd64 \
  -v "$work/root:/package:ro" -v "$here/files:/scripts:ro" \
  -v "$out:/out" -v "$key:/key.pem:ro" \
  alpine@sha256:469c9ea410b9215eaee7976ba6c0639039b444be8e5d638f7abbada189971eb2 sh -euc '
    mkdir /staging /keys
    cp -a /package/. /staging/
    chown -R 0:0 /staging
    apk mkpkg --info name:subs-check --info "version:$1" --info arch:mipsel_24kc \
      --info "description:VPN subscription checker for the OpenWrt MikroTik hEX" \
      --info "license:GPL-3.0-or-later" --info "depends:ca-bundle curl firewall4" \
      --script post-install:/scripts/post-install --script post-upgrade:/scripts/post-upgrade \
      --script pre-deinstall:/scripts/pre-deinstall --files /staging \
      --sign-key /key.pem --output "/out/subs-check-$1.apk"
    cp /out/subs-check-experimental.pem /keys/
    apk --keys-dir /keys mkndx --sign-key /key.pem -o /out/packages.adb "/out/subs-check-$1.apk"
    apk --keys-dir /keys verify "/out/subs-check-$1.apk" /out/packages.adb
    chmod a+r /out/*.apk /out/packages.adb
  ' sh "$version"
(
  cd "$out"
  sha256sum *.apk packages.adb subs-check-experimental.pem > SHA256SUMS
)
