#!/usr/bin/env bash
set -Eeuo pipefail
repo=BlackF1re/proxy-lab
base=https://blackf1re.github.io/openwrt-repo
arches=(aarch64_cortex-a53 mipsel_24kc mips_24kc arm_cortex-a7_neon-vfpv4 x86_64)
manifest="${RUNNER_TEMP:?}/proxy-lab-release.json"
fail(){ echo "Proxy Lab: $*" >&2; exit 1; }

if [[ "$1" == check ]]; then
  auth=()
  [[ -z "${GH_TOKEN:-}" ]] || auth=(-H "Authorization: Bearer $GH_TOKEN")
  code="$(curl -sSL --retry 4 --retry-all-errors "${auth[@]}" -H 'Accept: application/vnd.github+json' -w '%{http_code}' -o "$manifest" "https://api.github.com/repos/$repo/releases/latest")"
  if [[ "$code" == 404 ]]; then
    if curl -fsSL "$base/PROXY_LAB_VERSION" >/dev/null 2>&1; then
      fail "previous release exists in feed but upstream release is missing"
    fi
    echo "No verified Proxy Lab release yet; leaving the existing feed intact."
    echo "changed=false" >> "$GITHUB_OUTPUT"
    exit 0
  fi
  [[ "$code" == 200 ]] || fail "release API HTTP $code"
  tag="$(jq -er 'select(.draft==false and .prerelease==false) | .tag_name | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))' "$manifest")"
  changed=false
  live="$(curl -fsSL "$base/PROXY_LAB_VERSION" 2>/dev/null || true)"
  # Earlier releases predate the required OpenWrt installation smoke test.
  if [[ "$(printf '%s\n' v0.1.3 "$tag" | sort -V | head -n1)" != v0.1.3 ]]; then
    [[ -z "$live" ]] || fail "upstream release is older than the already published feed"
    echo "Waiting for a release with a verified OpenWrt installer (v0.1.3 or later)."
    echo "changed=false" >> "$GITHUB_OUTPUT"
    exit 0
  fi
  [[ "$live" == "$tag" ]] || changed=true
  for arch in "${arches[@]}"; do
    asset="proxy-lab-${tag#v}-r0_$arch.apk"
    jq -e --arg name "$asset" '[.assets[]|select(.name==$name and (.digest|test("^sha256:[0-9a-f]{64}$")))]|length==1' "$manifest" >/dev/null || fail "missing verified asset $asset"
    if ! curl -fsSI --retry 2 "$base/releases/25.12/$arch/proxy-lab-${tag#v}-r0.apk" >/dev/null; then changed=true; fi
  done
  {
    echo "version=$tag"
    echo "changed=$changed"
  } >> "$GITHUB_OUTPUT"
elif [[ "$1" == download ]]; then
  tag="$(jq -er '.tag_name | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))' "$manifest")"
  for arch in "${arches[@]}"; do
    asset="proxy-lab-${tag#v}-r0_$arch.apk"
    item="$(jq -ce --arg name "$asset" '.assets[]|select(.name==$name)' "$manifest")"
    url="$(jq -er '.browser_download_url | select(startswith("https://github.com/BlackF1re/proxy-lab/releases/download/"))' <<<"$item")"
    sha="$(jq -er '.digest | select(test("^sha256:[0-9a-f]{64}$")) | sub("^sha256:";"")' <<<"$item")"
    mkdir -p "dist/$arch"
    out="dist/$arch/proxy-lab-${tag#v}-r0.apk"
    curl -fL --retry 4 --retry-all-errors "$url" -o "$out"
    printf '%s  %s\n' "$sha" "$out" | sha256sum -c -
  done
  printf '%s\n' "$tag" > dist/PROXY_LAB_VERSION
else
  fail "usage: $0 check|download"
fi
