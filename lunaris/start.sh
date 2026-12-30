#!/bin/bash
# Start or continue the build by hand, from a normal login and inside tmux.
#   start.sh            with Google apps
#   start.sh vanilla    without them
# ServerHive opens tmux (Byobu) at login and loads its remote build settings
# (RBE) there. The admin wants every build to use both.
[ -n "$TMUX" ] || { echo "Not in tmux. Log in normally, or run: tmux new -s lunaris"; exit 1; }
[ "$USE_RBE" = 1 ] || { echo "RBE is not loaded. Log out and log in normally."; exit 1; }
if pgrep -u "$USER" -f 'soong_ui --build-mode' >/dev/null; then
	echo "A build is already running."
	exit 1
fi
# Sign on this server. Remote signing would send the private keys to other machines.
export RBE_SIGNAPK=false
mkdir -p "$HOME/logs"
echo "RBE is on, service $RBE_service"
if [ -f "${TOP:-$HOME/lunaris}/vendor/lineage-priv/keys/keys.mk" ]; then
	echo "Signing with your own keys"
else
	echo "Signing with the public test keys"
fi
JOBS=${JOBS:-16} HIGHMEM_JOBS=${HIGHMEM_JOBS:-2} bash "$(dirname "$(readlink -f "$0")")/build.sh" "$@" 2>&1 | tee -a "$HOME/logs/lunaris-rom.log"
