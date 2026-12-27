#!/bin/bash
# Build AxionOS lineage-23.2 for tapas.
#   build.sh            with Google apps
#   build.sh vanilla    without them
# Tries again only when the server killed a step (exit 143 or 137), not on real errors.
# These settings are AxionOS names, so they stay here and not in the shared device tree.

variant=${1:-gms}
case "$variant" in
gms)
	export WITH_GMS=true TARGET_GAPPS_VARIANT=gms    # pico and core are smaller sets
	;;
vanilla)
	export WITH_GMS=false
	;;
*)
	echo "ROM-FAILED unknown variant $variant, use gms or vanilla"
	exit 1
	;;
esac
# Settings > About phone. An underscore becomes a space there.
export AXION_MAINTAINER=IshidaRyu
export AXION_PROCESSOR=Snapdragon_685
export AXION_CAMERA_REAR_INFO=50,8,2
export AXION_CAMERA_FRONT_INFO=13
# The AxionOS README asks for this with a LineageOS device tree
export TARGET_DISABLE_EPPE=true
# Its kernel modules need a kernel built from source. Ours is prebuilt.
export TARGET_SHIPS_AXION_KERNEL_MODULES=false

# RBE has its own cache and the server's settings for it turn ccache off.
[ "${USE_RBE:-}" = 1 ] || export USE_CCACHE=1 CCACHE_EXEC=/usr/bin/ccache
# Soong counts all 251 GB of the server. The limit for this account is 64 GB.
export NINJA_HIGHMEM_NUM_JOBS=${HIGHMEM_JOBS:-4}
jobs=${JOBS:-32}

here=$(dirname "$(readlink -f "$0")")
extra=$here/vendor-extra
[ -f "$extra/product.mk" ] || { echo "ROM-FAILED $extra is missing"; exit 1; }
[ -d "$here/patches" ] || { echo "ROM-FAILED $here/patches is missing"; exit 1; }

cd "${TOP:-$HOME/axion}" || exit 1
# Our additions. -p keeps file times, so nothing rebuilds without a change.
mkdir -p vendor/extra && cp -rp "$extra/." vendor/extra/ || exit 1
# Fixes for AxionOS's own code, in the same folders as in the source. "repo sync" removes
# them, so this puts them back. A patch that no longer fits stops the build.
for p in $(find "$here/patches" -name '*.patch' | sort); do
	d=$(dirname "${p#"$here/patches/"}")
	git -C "$d" apply --check -R "$p" 2>/dev/null && continue
	git -C "$d" am "$p" || { git -C "$d" am --abort; echo "ROM-FAILED ${p##*/} does not apply"; exit 1; }
done
logs=$HOME/logs
mkdir -p "$logs"
log=$logs/axion-try.log

date
source build/envsetup.sh
lunch lineage_tapas-bp4a-user || { echo "ROM-FAILED lunch"; exit 1; }
# Empties the image folders, so no file of the other variant stays in. Compiled code is kept.
# It also deletes the finished zip there, so save that first.
m installclean || { echo "ROM-FAILED installclean"; exit 1; }

for try in 1 2 3 4 5 6; do
	echo "BUILD TRY $try $(date)"
	m -j"$jobs" bacon > "$log" 2>&1
	r=$?
	cat "$log"
	if [ $r = 0 ]; then
		ls -l out/target/product/tapas/axion-*.zip
		date
		echo "ROM-OK $variant"
		exit 0
	fi
	# A killed soong_build only leaves the word "Terminated" or "Killed" on its own line.
	grep -qaE 'exit=(143|137)|exit status (143|137)|signal: ?(terminated|killed)|^(Terminated|Killed)$' "$log" || break
	echo "a step was killed by the server, continuing in 2 minutes"
	sleep 120
done
date
echo "ROM-FAILED rc=$r"
exit 1
