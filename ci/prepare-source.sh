#!/usr/bin/env bash
# Shared by configuration checks and firmware builds; does not compile firmware.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: prepare-source.sh SOURCE_DIR DIAGNOSTICS_DIR' >&2; exit 2; }
: "${OPENWRT_REF:?Missing reviewed build version}"
: "${OPENWRT_COMMIT:?Missing reviewed source commit}"
[[ $OPENWRT_COMMIT =~ ^[0-9a-f]{40}$ ]] || {
    echo 'SOURCE_COMMIT_INVALID' >&2; exit 1;
}
repo_dir=$(cd "$(dirname "$0")/.." && pwd)
source_dir=$(realpath -m "$1")
diagnostics_dir=$(realpath -m "$2")
[[ ! -e $source_dir ]] || { echo 'SOURCE_PATH_ALREADY_EXISTS' >&2; exit 1; }
mkdir -p "$diagnostics_dir"

echo '::group::Fetch and verify exact OpenWrt source'
git init --quiet "$source_dir"
cd "$source_dir"
git remote add origin https://github.com/openwrt/openwrt.git
git fetch --depth 1 origin "$OPENWRT_COMMIT"
git checkout --detach FETCH_HEAD
[[ $(git rev-parse HEAD) == "$OPENWRT_COMMIT" ]] || {
    echo 'SOURCE_COMMIT_MISMATCH' >&2; exit 1;
}
git rev-parse HEAD > "$diagnostics_dir/openwrt-commit"
cp feeds.conf.default "$diagnostics_dir/feeds.conf.upstream"
cp "$repo_dir/ci/feeds.conf.pinned" feeds.conf.default
bash "$repo_dir/ci/verify-feed-pins.sh" feeds.conf.default
cp feeds.conf.default "$diagnostics_dir/feeds.conf.pinned"
echo '::endgroup::'

echo '::group::Install reviewed commit-pinned feeds'
bash "$repo_dir/diy-part1.sh"
cmp feeds.conf.default "$diagnostics_dir/feeds.conf.pinned" || {
    echo 'REVIEWED_FEEDS_CHANGED: keep the reviewed feed pins' >&2; exit 1;
}
./scripts/feeds update -a 2>&1 | tee "$diagnostics_dir/feeds-update.log"
./scripts/feeds install -a 2>&1 | tee "$diagnostics_dir/feeds-install.log"
bash "$repo_dir/ci/verify-feed-pins.sh" feeds.conf.default "$source_dir" \
    > "$diagnostics_dir/feed-commits"
echo '::endgroup::'

echo '::group::Resolve and validate requested packages'
python3 "$repo_dir/ci/patch-sqm-collector.py" \
    feeds/packages/utils/collectd/files/exec-scripts/sqm_collectd.sh
cp "$repo_dir/config" .config
if [[ -d $repo_dir/files ]]; then
    mkdir -p files
    cp -a "$repo_dir/files/." files/
fi
bash "$repo_dir/diy-part2.sh"
make defconfig 2>&1 | tee "$diagnostics_dir/defconfig.log"
cp .config "$diagnostics_dir/resolved.config"
./scripts/diffconfig.sh > "$diagnostics_dir/diffconfig"
bash "$repo_dir/ci/validate-config.sh" "$repo_dir/config" .config
printf 'Configuration commit: %s\nOpenWrt: %s (%s)\n' \
    "${GITHUB_SHA:-$(git -C "$repo_dir" rev-parse HEAD)}" "$OPENWRT_REF" "$OPENWRT_COMMIT" \
    > "$diagnostics_dir/build-provenance.txt"
echo '::endgroup::'
