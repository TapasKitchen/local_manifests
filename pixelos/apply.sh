#!/bin/bash
# Add the tapas fixes to the PixelOS source. Run it in the source folder after every "repo sync".
#   patches/<repo path>/*.patch   applied with git am
#   vendor-extra/                 copied to vendor/extra, which PixelOS includes by itself
here=$(dirname "$(readlink -f "$0")")
[ -f build/envsetup.sh ] || { echo "Run this in the PixelOS source folder."; exit 1; }
for f in $(cd "$here/patches" && find . -name '*.patch' | sort); do
	p=$here/patches/${f#./}
	d=$(dirname "${f#./}")
	# Without this, git would use a parent repo, skip the patch and report success.
	[ -e "$d/.git" ] || { echo "FAILED: $d is missing. Run repo sync first."; exit 1; }
	git -C "$d" apply --check -R "$p" 2>/dev/null && continue
	git -C "$d" -c user.name=tapas -c user.email=tapas@localhost am -q "$p" ||
		{ git -C "$d" am --abort; echo "FAILED: ${p##*/} does not fit $d"; exit 1; }
	echo "added ${p##*/}"
done
mkdir -p vendor/extra && cp -rp "$here/vendor-extra/." vendor/extra/ || exit 1
echo "All fixes are in."
