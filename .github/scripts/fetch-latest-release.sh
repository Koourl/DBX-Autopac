#!/usr/bin/env bash

set -euo pipefail

LATEST_URL="${LATEST_URL:-https://github.com/t8y2/dbx/releases/latest}"
API_URL="${API_URL:-https://api.github.com/repos/t8y2/dbx/releases/latest}"
RETRY_DELAY_BASE="${RETRY_DELAY_BASE:-10}"

if [[ ! "$RETRY_DELAY_BASE" =~ ^[0-9]+$ ]]; then
  echo "错误: RETRY_DELAY_BASE 必须是非负整数" >&2
  exit 2
fi

resolve_latest_tag() {
  local attempt effective tag api_json
  for attempt in 1 2 3; do
    effective=$(curl --retry 3 --retry-delay 5 --retry-all-errors \
      --connect-timeout 30 --max-time 120 -fsSLI -o /dev/null \
      -w '%{url_effective}' "$LATEST_URL" 2>/dev/null || true)
    if [[ "$effective" =~ /releases/tag/(v[0-9]+(\.[0-9]+)+)$ ]]; then
      printf '%s\n' "${BASH_REMATCH[1]}"
      return 0
    fi
    echo "警告: 无法从重定向解析稳定版本 tag (第 ${attempt}/3 次): ${effective}" >&2
    if (( attempt < 3 )); then
      sleep $((attempt * RETRY_DELAY_BASE))
    fi
  done

  # Fallback: GitHub API only returns a stable release for /releases/latest.
  for attempt in 1 2 3; do
    if api_json=$(curl --retry 3 --retry-delay 5 --retry-all-errors \
        --connect-timeout 30 --max-time 120 -fsSL "$API_URL" 2>/dev/null); then
      if jq -e '.draft == false and .prerelease == false' >/dev/null <<<"$api_json"; then
        tag=$(jq -r '.tag_name // empty' <<<"$api_json")
        if [[ "$tag" =~ ^v[0-9]+(\.[0-9]+)+$ ]]; then
          printf '%s\n' "$tag"
          return 0
        fi
      fi
    fi
    if (( attempt < 3 )); then
      sleep $((attempt * RETRY_DELAY_BASE))
    fi
  done
  return 1
}

tag=$(resolve_latest_tag) || {
  echo "错误: 无法获取上游最新稳定版本 tag" >&2
  exit 1
}
version="${tag#v}"

asset="DBX_${version}_amd64.deb"
url="https://github.com/t8y2/dbx/releases/download/${tag}/${asset}"

head_ok=0
for attempt in 1 2 3; do
  if curl --retry 3 --retry-delay 5 --retry-all-errors \
       --connect-timeout 30 --max-time 120 -fsSIL -o /dev/null "$url"; then
    head_ok=1
    break
  fi
  echo "警告: 下载地址暂不可用 (第 ${attempt}/3 次): ${url}" >&2
  if (( attempt < 3 )); then
    sleep $((attempt * RETRY_DELAY_BASE))
  fi
done
if (( head_ok == 0 )); then
  echo "错误: 上游 release 缺少可用的 ${asset}" >&2
  exit 1
fi

echo "确认最新稳定版本: ${version} (tag ${tag})" >&2
echo "下载地址: ${url}" >&2

lines=(
  "version=${version}"
  "tag=${tag}"
  "asset=${asset}"
  "url=${url}"
)

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  printf '%s\n' "${lines[@]}" >> "$GITHUB_OUTPUT"
else
  printf '%s\n' "${lines[@]}"
fi
