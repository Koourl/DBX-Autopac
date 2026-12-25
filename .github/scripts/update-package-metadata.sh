#!/usr/bin/env bash

set -euo pipefail

if (( $# != 2 )); then
  echo "用法: $0 <版本号> <x86_64 SHA256>" >&2
  exit 2
fi

version="$1"
sha256="$2"

if [[ ! "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
  echo "错误: 无效版本号 $version" >&2
  exit 2
fi

if [[ ! "$sha256" =~ ^[0-9a-f]{64}$ ]]; then
  echo "错误: sha256 格式无效" >&2
  exit 2
fi

for required_line in \
  '^pkgver=' \
  '^pkgrel=' \
  '^sha256sums_x86_64='
do
  if [[ $(grep -c "$required_line" PKGBUILD) -ne 1 ]]; then
    echo "错误: PKGBUILD 中应有且仅有一行匹配 $required_line" >&2
    exit 1
  fi
done

current_version=$(sed -n 's/^pkgver=//p' PKGBUILD)
current_pkgrel=$(sed -n 's/^pkgrel=//p' PKGBUILD)
current_sha256=$(sed -n "s/^sha256sums_x86_64=('\(.*\)')$/\1/p" PKGBUILD)

if [[ ! "$current_version" =~ ^[0-9]+(\.[0-9]+)+$ || \
      ! "$current_pkgrel" =~ ^[0-9]+$ || \
      ! "$current_sha256" =~ ^[0-9a-f]{64}$ ]]; then
  echo "错误: 当前 PKGBUILD 版本信息无效: ${current_version}-${current_pkgrel} (${current_sha256})" >&2
  exit 1
fi

highest_version=$(printf '%s\n%s\n' "$current_version" "$version" | sort -V | tail -n 1)
if [[ "$current_version" != "$version" && "$highest_version" != "$version" ]]; then
  echo "错误: 上游版本 $version 低于当前软件包版本 $current_version，拒绝降级" >&2
  exit 1
fi

if [[ "$current_version" == "$version" && "$current_sha256" == "$sha256" ]]; then
  echo "软件包元数据已是 ${version}-${current_pkgrel} (sha256 ${sha256})，无需修改"
  if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    echo "changed=false" >> "$GITHUB_OUTPUT"
    echo "version=$version" >> "$GITHUB_OUTPUT"
    echo "pkgrel=$current_pkgrel" >> "$GITHUB_OUTPUT"
  fi
  exit 0
fi

if [[ "$current_version" == "$version" ]]; then
  pkgrel=$((current_pkgrel + 1))
else
  pkgrel=1
fi

source_url="https://github.com/t8y2/dbx/releases/download/v${version}/DBX_${version}_amd64.deb"
source_x86_64="DBX_${version}_amd64.deb::${source_url}"

sed -i \
  -e "s/^pkgver=.*/pkgver=${version}/" \
  -e "s/^pkgrel=.*/pkgrel=${pkgrel}/" \
  -e "s/^sha256sums_x86_64=.*/sha256sums_x86_64=('${sha256}')/" \
  PKGBUILD

sed -i \
  -e "s/^[[:space:]]*pkgver = .*/\tpkgver = ${version}/" \
  -e "s/^[[:space:]]*pkgrel = .*/\tpkgrel = ${pkgrel}/" \
  -e "s|^[[:space:]]*source_x86_64 = .*|\tsource_x86_64 = ${source_x86_64}|" \
  -e "s/^[[:space:]]*sha256sums_x86_64 = .*/\tsha256sums_x86_64 = ${sha256}/" \
  .SRCINFO

bash -n PKGBUILD

echo "软件包元数据已更新到 ${version}-${pkgrel} (sha256 ${sha256})"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  echo "changed=true" >> "$GITHUB_OUTPUT"
  echo "version=$version" >> "$GITHUB_OUTPUT"
  echo "pkgrel=$pkgrel" >> "$GITHUB_OUTPUT"
fi
