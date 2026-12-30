#!/bin/bash
# Build Lunaris 16.2 for tapas.
#   build.sh            with Google apps
#   build.sh vanilla    without them
#   SIGN_LATER=1 build.sh ...   public test keys and no update zip. Keeps the target files
#                               and the tools, to sign on a machine that may have the keys.
# Tries again only when the server killed a step (exit 143 or 137), not on real errors.
# These settings are Lunaris names, so they stay here and not in the shared device tree.

case "${1:-gms}" in
gms)
	export WITH_GMS=true
	export WITH_GMS_COMMS_SUITE=true      # Google Contacts and Messages. The dialer is the AOSP one either way
	export TARGET_USE_GPHOTOS=true        # Photos. false = Gallery2 and Glimpse
	export TARGET_USE_MAPS=false          # from the Play Store when wanted
	export TARGET_USE_GMAIL=false
	export TARGET_USE_FILES=false
	export TARGET_USE_WALLPAPERS=false    # Pixel live and AI wallpapers
	;;
vanilla)
	export WITH_GMS=false
	;;
*)
	echo "ROM-FAILED unknown variant $1, use gms or vanilla"
	exit 1
	;;
esac
export WITH_PIXEL_LAUNCHER=false      # Lunaris launcher only
export TARGET_FACE_UNLOCK_SUPPORTED=true
export TARGET_ENABLE_BLUR=true        # false removes the switch. product.mk only turns it off by default
export TARGET_LOW_END_BLUR=true       # lighter blur for the Adreno 610
export TARGET_BOOT_ANIMATION_RES=1080

# RBE has its own cache and the server's settings for it turn ccache off.
[ "${USE_RBE:-}" = 1 ] || export USE_CCACHE=1 CCACHE_EXEC=/usr/bin/ccache
# Soong counts all 251 GB of the server. The limit for this account is 64 GB.
export NINJA_HIGHMEM_NUM_JOBS=${HIGHMEM_JOBS:-4}
jobs=${JOBS:-32}

here=$(dirname "$(readlink -f "$0")")
extra=$here/vendor-extra
[ -f "$extra/product.mk" ] || { echo "ROM-FAILED $extra is missing"; exit 1; }
[ -d "$here/patches" ] || { echo "ROM-FAILED $here/patches is missing"; exit 1; }

cd "${TOP:-$HOME/lunaris}" || exit 1
# Maintainer name and phone details. -p keeps file times, so nothing rebuilds without a change.
mkdir -p vendor/extra && cp -rp "$extra/." vendor/extra/ || exit 1
# Fixes for Lunaris's own code, in the same folders as in the source. "repo sync" removes
# them, so this puts them back. A patch that no longer fits stops the build.
for p in $(find "$here/patches" -name '*.patch' | sort); do
	d=$(dirname "${p#"$here/patches/"}")
	git -C "$d" apply --check -R "$p" 2>/dev/null && continue
	git -C "$d" am "$p" || { git -C "$d" am --abort; echo "ROM-FAILED ${p##*/} does not apply"; exit 1; }
done
goals=bacon
if [ "${SIGN_LATER:-}" = 1 ]; then
	[ ! -e vendor/lineage-priv ] || { echo "ROM-FAILED vendor/lineage-priv is there, but SIGN_LATER is for test keys"; exit 1; }
	goals="target-files-package otatools-package"    # bacon deletes the target files at its end
fi
logs=$HOME/logs
mkdir -p "$logs"
log=$logs/lunaris-try.log

date
source build/envsetup.sh
lunch lineage_tapas-bp4a-user || { echo "ROM-FAILED lunch"; exit 1; }
# Empties the image folders, so no file of the other variant stays in. Compiled code is kept.
# It also deletes the finished zip there, so save that first.
m installclean || { echo "ROM-FAILED installclean"; exit 1; }

for try in 1 2 3 4 5 6; do
	echo "BUILD TRY $try $(date)"
	m -j"$jobs" $goals > "$log" 2>&1
	r=$?
	cat "$log"
	if [ $r = 0 ]; then
		if [ "$goals" = bacon ]; then
			ls -l out/target/product/tapas/Lunaris-AOSP-tapas-*.zip
		else
			ls -l out/target/product/tapas/obj/PACKAGING/{target_files,otatools}_intermediates/*.zip
		fi
		date
		echo ROM-OK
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
