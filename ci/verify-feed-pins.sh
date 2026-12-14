#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 || $# == 2 ]] || { echo 'usage: verify-feed-pins.sh MANIFEST [SOURCE_DIR]' >&2; exit 2; }
declare -A seen=()
while read -r kind name url extra; do
    [[ -n $kind && $kind != \#* ]] || continue
    [[ ( $kind == src-git || $kind == src-git-full ) && -z $extra &&
       $name =~ ^[a-z][a-z0-9_-]*$ &&
       $url =~ ^https://[^[:space:]\;\^]+\^([0-9a-f]{40})$ ]] || {
        echo 'FEED_NOT_COMMIT_PINNED' >&2; exit 1;
    }
    expected=${BASH_REMATCH[1]}
    [[ ! ${seen[$name]+present} ]] || { echo "FEED_DUPLICATE: $name" >&2; exit 1; }
    seen[$name]=1
    if [[ $# == 2 ]]; then
        actual=$(git -C "$2/feeds/$name" rev-parse HEAD)
        [[ $actual == "$expected" ]] || { echo "FEED_COMMIT_MISMATCH: $name" >&2; exit 1; }
        printf '%s %s\n' "$name" "$actual"
    fi
done < "$1"
for required in packages luci routing telephony video; do
    [[ ${seen[$required]+present} ]] || { echo "FEED_MISSING: $required" >&2; exit 1; }
done
