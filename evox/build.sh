#!/bin/bash
# Build Evolution X cnb (Android 17) for tapas, with Google apps as its default is.
# Tries again only when the server killed a step (exit 143 or 137), not on real errors.
# Evolution X has no build setting for the maintainer. The Updater reads the name from the update list.

export WITH_GMS=true

# RBE has its own cache and the server's settings for it turn ccache off.
[ "${USE_RBE:-}" = 1 ] || export USE_CCACHE=1 CCACHE_EXEC=/usr/bin/ccache
# Soong counts all 251 GB of the server. The limit for this account is 64 GB.
export NINJA_HIGHMEM_NUM_JOBS=${HIGHMEM_JOBS:-4}
jobs=${JOBS:-32}

here=$(dirname "$(readlink -f "$0")")
extra=$here/vendor-extra
[ -f "$extra/product.mk" ] || { echo "ROM-FAILED $extra is missing"; exit 1; }
[ -d "$here/patches" ] || { echo "ROM-FAILED $here/patches is missing"; exit 1; }

cd "${TOP:-$HOME/evox}" || exit 1
# Our additions. -p keeps file times, so nothing rebuilds without a change.
mkdir -p vendor/extra && cp -rp "$extra/." vendor/extra/ || exit 1
# Fixes for Evolution X's own code, in the same folders as in the source. "repo sync" removes
# them, so this puts them back. A patch that no longer fits stops the build.
for p in $(find "$here/patches" -name '*.patch' | sort); do
	d=$(dirname "${p#"$here/patches/"}")
	git -C "$d" apply --check -R "$p" 2>/dev/null && continue
	git -C "$d" am "$p" || { git -C "$d" am --abort; echo "ROM-FAILED ${p##*/} does not apply"; exit 1; }
done
logs=$HOME/logs
mkdir -p "$logs"
log=$logs/evox-try.log

date
source build/envsetup.sh
lunch lineage_tapas-cp2a-user || { echo "ROM-FAILED lunch"; exit 1; }
# Empties the image folders. Compiled code is kept.
# It also deletes the finished zip there, so save that first.
m installclean || { echo "ROM-FAILED installclean"; exit 1; }

for try in 1 2 3 4 5 6; do
	echo "BUILD TRY $try $(date)"
	m -j"$jobs" evolution > "$log" 2>&1
	r=$?
	cat "$log"
	if [ $r = 0 ]; then
		ls -l out/target/product/tapas/EvolutionX-*.zip
		date
		echo "ROM-OK"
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
