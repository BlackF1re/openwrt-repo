#!/usr/bin/env bash
set -Eeuo pipefail

dist_dir="${1:-dist}"
out_dir="${2:-out}"
tag="$(cat "$dist_dir/UPSTREAM_VERSION")"
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
  echo "Invalid upstream version marker: $tag" >&2
  exit 1
}
version="${tag#v}"
shopt -s nullglob
beszel=("$dist_dir/aarch64_cortex-a53/beszel-agent-$version-r"*.apk)
if [[ ${#beszel[@]} -ne 1 || ! "${beszel[0]}" =~ -r[0-9]+\.apk$ ]]; then
  echo "Expected one valid Beszel APK for $tag." >&2
  exit 1
fi
expected=${beszel[0]##*/}

case "${OWFEED_CHECK_PINNED_KEY:-true}" in
  true)
    cmp -s keys/blackf1re-openwrt.pem "$out_dir/blackf1re-openwrt.pem" || {
      echo "Published public key does not match keys/blackf1re-openwrt.pem; check OWFEED_SIGN_KEY." >&2
      exit 1
    }
    ;;
  false)
    echo "Skipping pinned-key comparison (temporary test key)."
    ;;
  *)
    echo "OWFEED_CHECK_PINNED_KEY must be true or false." >&2
    exit 1
    ;;
esac

for arch in aarch64_cortex-a53 mipsel_24kc; do
  source_file="$dist_dir/$arch/$expected"
  package_dir="$out_dir/releases/25.12/$arch"
  index_file="$package_dir/packages.adb"

  [[ -s "$source_file" ]] || {
    echo "Missing downloaded package: $source_file" >&2
    exit 1
  }
  [[ -s "$index_file" ]] || {
    echo "Missing APK repository index: $index_file" >&2
    exit 1
  }

  keyring=("$package_dir"/blackf1re-openwrt-keyring-*.apk)
  [[ ${#keyring[@]} -eq 1 && -s "${keyring[0]}" ]] || {
    echo "Expected one non-empty signing keyring for $arch." >&2
    exit 1
  }
  for package in "$dist_dir/$arch"/*.apk; do
    [[ -s "$package_dir/${package##*/}" ]] || {
      echo "Missing published package for $arch: ${package##*/}" >&2
      exit 1
    }
  done
  for package in "$package_dir"/*.apk; do
    [[ "$package" == "${keyring[0]}" || -s "$dist_dir/$arch/${package##*/}" ]] || {
      echo "Unexpected published package for $arch: ${package##*/}" >&2
      exit 1
    }
  done
  echo "OK: $arch -> $expected"
done

if [[ -f "$dist_dir/PROXY_LAB_VERSION" ]]; then
  proxy_tag="$(cat "$dist_dir/PROXY_LAB_VERSION")"
  [[ "$proxy_tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
  for arch in aarch64_cortex-a53 mipsel_24kc mips_24kc arm_cortex-a7_neon-vfpv4 x86_64; do
    pkg="proxy-lab-${proxy_tag#v}-r0.apk"
    package_dir="$out_dir/releases/25.12/$arch"
    [[ -s "$dist_dir/$arch/$pkg" && -s "$package_dir/$pkg" && -s "$package_dir/packages.adb" ]] || {
      echo "Missing Proxy Lab package or index: $arch" >&2
      exit 1
    }
    keyring=("$package_dir"/blackf1re-openwrt-keyring-*.apk)
    [[ ${#keyring[@]} -eq 1 && -s "${keyring[0]}" ]] || exit 1
    for package in "$package_dir"/*.apk; do
      [[ "$package" == "${keyring[0]}" || -s "$dist_dir/$arch/${package##*/}" ]] || exit 1
    done
  done
fi
echo "Feed layout and signing key checks passed for $tag."
