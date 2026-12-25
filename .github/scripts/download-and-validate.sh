#!/usr/bin/env bash

set -euo pipefail

if (( $# != 3 )); then
  echo "用法: $0 <下载地址> <输出文件> <架构名称>" >&2
  exit 2
fi

url="$1"
output="$2"
label="$3"
partial="${output}.part"
min_deb_size="${MIN_DEB_SIZE:-31457280}"
retry_delay_base="${RETRY_DELAY_BASE:-15}"

if [[ ! "$min_deb_size" =~ ^[0-9]+$ || ! "$retry_delay_base" =~ ^[0-9]+$ ]]; then
  echo "错误: MIN_DEB_SIZE 和 RETRY_DELAY_BASE 必须是非负整数" >&2
  exit 2
fi

mkdir -p "$(dirname "$output")"

for attempt in 1 2 3; do
  echo "=== 下载 ${label} (第 ${attempt}/3 次尝试) ==="
  rm -f "$output" "$partial" "${partial}.list"
  rm -rf "${partial}.deb"

  if curl --retry 3 --retry-delay 5 --retry-all-errors \
       --connect-timeout 30 --max-time 1800 -fL \
       "$url" -o "$partial"; then
    size=$(stat -c '%s' "$partial")
    echo "${label} 下载大小: ${size} bytes"

    if (( size < min_deb_size )); then
      echo "错误: ${label} 只有 ${size} bytes，小于最低要求 ${min_deb_size} bytes" >&2
    else
      debdir="${partial}.deb"
      mkdir -p "$debdir"
      if ! bsdtar -xf "$partial" -C "$debdir"; then
        echo "错误: ${label} 不是有效的 .deb 归档" >&2
      elif [[ ! -f "$debdir/debian-binary" ]]; then
        echo "错误: ${label} 缺少 debian-binary" >&2
      else
        data_file=$(find "$debdir" -maxdepth 1 -type f -name 'data.tar.*' -print -quit)
        list_file="${partial}.list"
        if [[ -z "$data_file" ]]; then
          echo "错误: ${label} 缺少 data.tar.*" >&2
        elif ! bsdtar -tf "$data_file" > "$list_file"; then
          echo "错误: ${label} 的 data.tar.* 损坏" >&2
        elif ! grep -qx 'usr/bin/dbx' "$list_file"; then
          echo "错误: ${label} 缺少 usr/bin/dbx" >&2
        elif ! grep -qx 'usr/share/applications/DBX.desktop' "$list_file"; then
          echo "错误: ${label} 缺少 DBX.desktop" >&2
        elif ! grep -Eq '^usr/share/icons/hicolor/[^/]+/apps/dbx\.png$' "$list_file"; then
          echo "错误: ${label} 缺少 dbx 图标" >&2
        else
          rm -f "$list_file"
          rm -rf "$debdir"
          mv "$partial" "$output"
          echo "${label} 校验通过"
          exit 0
        fi
        rm -f "$list_file"
      fi
      rm -rf "$debdir"
    fi
  else
    echo "错误: ${label} 下载失败" >&2
  fi

  rm -f "$partial"
  if (( attempt < 3 )); then
    sleep $((attempt * retry_delay_base))
  fi
done

exit 1
