#!/bin/bash
# Download the Evolution X cnb source (Android 17) and the tapas repos into ~/evox.
#   bash sync.sh                 with MiuiCamera
#   MIUICAMERA=0 bash sync.sh    without it
set -uo pipefail

here=$(dirname "$(readlink -f "$0")")
top=${TOP:-$HOME/evox}
manifest=${MANIFEST_URL:-https://raw.githubusercontent.com/TapasKitchen/local_manifests/main/local_manifests/tapas.xml}
groups=default
[ "${MIUICAMERA:-1}" = 1 ] && groups=default,tapas-miuicamera

die() { echo "$*"; date; echo SYNC-FAILED; exit 1; }

date
[ -f "$here/tapas_evox.xml" ] || die "$here/tapas_evox.xml is missing"
free=$(df -BG --output=avail "$HOME" | tail -1 | tr -dc 0-9)
[ "$free" -ge 500 ] || die "only $free GB free, 500 GB needed"
mkdir -p "$top" && cd "$top" || die "cannot enter $top"

# The newer cnb-q2 branch cannot be used: its branches were deleted in 59 repos on 27 December 2026.
# Git LFS is required: the Google apps are LFS files.
repo init -u https://github.com/Evolution-X/manifest -b cnb --depth=1 --git-lfs --no-clone-bundle -g "$groups" </dev/null || die "repo init failed"
mkdir -p .repo/local_manifests
curl -fsSL "$manifest" -o .repo/local_manifests/tapas.xml || die "cannot download tapas.xml"
cp "$here/tapas_evox.xml" .repo/local_manifests/ || die "cannot copy tapas_evox.xml"

synced=
for i in 1 2 3; do
	echo "sync try $i"
	if repo sync -c -j"${SYNC_JOBS:-16}" --no-tags --no-clone-bundle --force-sync </dev/null; then synced=1; break; fi
	sleep 60
done
[ -n "$synced" ] || die "repo sync failed three times"

# An LFS file that did not download is a small text file. It would end up in the ROM as a broken app.
pointers() {
	find vendor external packages device hardware -type f -size -2 -not -path '*/.git/*' \
		\( -name '*.apk' -o -name '*.gz' -o -name '*.so' -o -name '*.jar' -o -name '*.apex' -o -name '*.aar' \) \
		-exec grep -lm1 '^version https://git-lfs.github.com/spec' {} +
}
pointers | while read -r f; do git -C "$(dirname "$f")" rev-parse --show-toplevel; done | sort -u |
	while read -r d; do echo "git lfs pull in $d"; git -C "$d" lfs pull </dev/null; done
left=$(pointers)
[ -z "$left" ] || die "still not downloaded:
$left"

for d in device/xiaomi/tapas device/xiaomi/tapas-kernel vendor/xiaomi/tapas hardware/dolby hardware/xiaomi vendor/gms \
	hardware/qcom-caf/msm8996/Android.bp hardware/qcom-caf/sm6225/Android.bp; do
	[ -e "$d" ] || die "$d is missing"
done
date
echo SYNC-OK
