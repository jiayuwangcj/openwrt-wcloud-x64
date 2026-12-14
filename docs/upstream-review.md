# Upstream review — 2026-12-15

## Follow build: 25.12.6-follow.20261215

This build follows the official `openwrt-25.12` maintenance branch after the
25.12.6 service release. The official latest release is still 25.12.6; this
is a dated snapshot, not a new official release. Source is fixed to
[`ca1f530fcfd20452d1f9b896c84236a8204ccd92`](https://github.com/openwrt/openwrt/commit/ca1f530fcfd20452d1f9b896c84236a8204ccd92),
committed 2026-12-14. It contains 202 commits beyond the old 25.12.6 source,
including 121 since the 2026-11-20 inspection. The build fetches that exact SHA;
later branch movement cannot silently change the source or break an old build.
The upstream firmware may identify itself as `25.12-SNAPSHOT`; the dated
follow identity appears in our Release, artifact names and provenance.

### Relevant changes

- Linux 6.12.112 → **6.12.121**.
- [PPPoE socket reuse / lockless lookup fix](https://github.com/openwrt/openwrt/commit/b945499b4f15a8d3595c076a33eaaab77c86c24b):
  prevent disconnect/reuse of one session from making a concurrent lookup miss
  another live session. This is not proof of the cause of any local ISP reconnect.
- [dnsmasq security backports](https://github.com/openwrt/openwrt/commit/11548fa6eb7d4e407d675ffca678d3523f3bdff1),
  [additional fixes](https://github.com/openwrt/openwrt/commit/dfee17e0a40dce3cedbcbf574d39cef66b31aa46):
  DNSSEC memory handling, DHCP hostname sanitization, information disclosure,
  TCP resource handling, TFTP paths and cache regressions.
- [Early vmxnet3/e1000 loading](https://github.com/openwrt/openwrt/commit/78ad54e1515d0a27fa12fa7181f57d945bf1302d)
  for first-boot and failsafe networking; pcnet32 also gains boot loading.
- [sysupgrade APK configuration retention](https://github.com/openwrt/openwrt/commit/0b9f10475c43c028269beb45a7f6597b0656ba9e):
  correctly list modified package configuration files with `sysupgrade -o`.
- [Mbed TLS 3.6.8](https://github.com/openwrt/openwrt/commit/fed79f986e3ef1f4f481c6638affea70d1eb5500),
  [BusyBox fixes](https://github.com/openwrt/openwrt/commit/b8e9f5fbd877d0e61e34ea412323f3ebf367edfc),
  ucode descriptor lifecycle, libpcap 1.10.7, libevent2 2.1.13 and zlib 1.3.2.
  BusyBox remains on the stable series' version with backports; it is not
  upgraded wholesale to the development version.
- Upstream Dropbear updates are present in the source tree, but this project's
  explicit `dropbear` exclusion and OpenSSH selection remain enforced.

### Frozen maintenance feeds

A maintenance branch's `feeds.conf.default` points to moving feed branches.
This repository instead supplies `ci/feeds.conf.pinned`, retaining the official
feed URLs and pinning every checkout below. The original upstream file is kept
in diagnostics as `feeds.conf.upstream`; the effective file and actual SHA list
are retained as `feeds.conf.pinned` and `feed-commits`.

| Feed | Exact commit |
| --- | --- |
| packages | `1b5b465b8e7461668666d08bb06c1563732232cb` |
| luci | `a82301f7a96de8fa1e0ec120e63d83d0657477dc` |
| routing | `bfe1c696846e6c5bf69df97d155f639879cf9729` |
| telephony | `c58ec5a6703966dcccb53d0919698c8aba3a9ef5` |
| video | `094bf58da6682f895255a35a84349a79dab4bf95` |

Source and feed configuration checks do not replace firmware compilation or
real-device validation. CI must compile and validate the image/manifest before
publishing. No router installation is part of this source update. Existing
userspace highflow programs, private configurations and LAN inventories remain
outside this repository and outside the firmware package.

### CI and publication

The dated follow suffix is accepted by release-tag validation, while malformed
identifiers remain rejected. Source tags still bind to the exact project commit,
never a moving branch. Publication notes identify maintenance snapshots explicitly
and link to this review at the exact build commit. Official-version checks compare
`OPENWRT_BASE_REF` with the latest upstream release rather than comparing the
follow suffix. The official Actions pins and archived template remain unchanged.

## Earlier review — 2026-10-25

### Build-template lineage

GitHub reports this repository as independent (`fork=false`). Its README and
workflow headers identify [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)
as the template source. That repository is archived; its latest commit is
[`decaa5c260`](https://github.com/P3TERX/Actions-OpenWrt/commit/decaa5c260535c302a0d59d53b598bb409fd54dd),
dated 2024-03-02.

Its last functional changes modernized the runner/dependency installation,
removed remote debugging/external transfers, replaced set-output, and updated
release/artifact actions. This project already implements those capabilities
with Ubuntu 24.04, explicit dependencies, release-pinned feeds, minimal job
permissions and validated Release uploads. The upstream MIT attribution year is
updated. Optional unpinned third-party feeds, moving action refs, aggressive
run/Release deletion and old cache versions are excluded from the synchronization.
The customized build flow remains intact.

### Firmware update adopted

Adopted the signed official [OpenWrt v25.12.6 service release](https://github.com/openwrt/openwrt/releases/tag/v25.12.6),
published 2026-10-18. Tag object `22dd0e28678a6cd6fbadea2d5aaded3a805ab8a4`
points to `64900e756efa667774214f9c6b17c113222e01f7`; GitHub reports the
signature verified and valid. CI checks the cloned commit against that fixed SHA.

Relevant fixes include kernel 6.12.112, OpenSSL 3.5.9, rpcd/CGI/LuCI and DDNS
security fixes, plus updated networking/runtime packages. This stays in the
25.12 stable series. New DHCP client-ID controls preserve the prior series'
default behavior; interface/ISP compatibility still needs VM testing.

The new tag supplies these fixed feed commits:

| Feed | Commit |
| --- | --- |
| packages | `093d551675b1119a06ef224d419905e8d6b2af1a` |
| luci | `75a306df84a020c57a631ef5b4c02ace56d93387` |
| routing | `48c808034414a2112cf9d5261a20a320e8d0d170` |
| telephony | `2618106d5846a4a542fdf5809f0d3ed228ce439b` |
| video | `094bf58da6682f895255a35a84349a79dab4bf95` |

Local configuration resolution with these exact sources/feeds passed all
requested settings, selected 428 packages and retained every old kernel-module
package name in both backup inventories. No target firmware was compiled locally.
CI must still compile the image and pass package-manifest/checksum validation.
This source/configuration review is not a live-device boot or migration test.

### Actions updates adopted

Reviewed official action release notes, runtime requirements and inputs:

| Action | Reviewed release | Pinned commit |
| --- | --- | --- |
| [checkout](https://github.com/actions/checkout/tree/v7.0.1) | 7.0.1 | `3d3c42e5aac5ba805825da76410c181273ba90b1` |
| [upload-artifact](https://github.com/actions/upload-artifact/tree/v7.0.2) | 7.0.2 | `cf430e030ddbb5b0abf93d22962f4752f3646cd9` |
| [download-artifact](https://github.com/actions/download-artifact/tree/v8.0.2) | 8.0.2 | `9000827ccba6bdab643e8b6fd33ac0654aef8333` |

These use Node 24 on GitHub-hosted Ubuntu 24.04. Checkout credential persistence
is disabled. Upload keeps the compatible default ZIP archive format; download
extracts it and fails on digest mismatch, followed by firmware SHA256 validation.
The release job alone has contents-write permission and publishes only after a
successful build. Existing releases/tags are preserved.

A weekly read-only stable-version check highlights newer upstream releases for
review. Dependabot opens weekly Actions update PRs against master; it does not
automatically merge updates. Firmware versions remain reviewed fixed commits.
