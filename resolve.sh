#!/usr/bin/env bash
# Print the matrix entries whose image tag is not yet published, as JSON for GitHub Actions.
# Each entry gets version, sha256 and tag. FORCE=1 lists everything (rehearsal / rebuild).
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

declare -A INFO
out="[]"
while read -r entry; do
  series=$(jq -r .series <<<"$entry"); distro=$(jq -r .distro <<<"$entry"); variant=$(jq -r .variant <<<"$entry")
  if [ -z "${INFO[$series]:-}" ]; then INFO[$series]=$(release_info "$series"); fi
  version=$(cut -f1 <<<"${INFO[$series]}"); sha=$(cut -f2 <<<"${INFO[$series]}")
  tag=$(tag_for "$version" "$distro" "$variant")
  if [ "${FORCE:-0}" != "1" ] && docker manifest inspect "${IMAGE_REPO}:${tag}" >/dev/null 2>&1; then
    echo "up to date: ${IMAGE_REPO}:${tag}" >&2
    continue
  fi
  out=$(jq -c --argjson e "$entry" --arg v "$version" --arg s "$sha" --arg t "$tag" \
    '. + [$e + {version: $v, sha256: $s, tag: $t}]' <<<"$out")
done < <(jq -c '.[]' matrix.json)
echo "$out"
