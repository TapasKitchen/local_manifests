#!/bin/bash
# Start or continue the build by hand, inside tmux:
#   tmux new -s lunaris
#   bash ~/lunaris-start.sh
#
# The login profile of this server turns on a remote build system and turns
# ccache off. That changes the compile commands, and finished work would be
# done again. So the build gets a clean environment.
[ -n "$TMUX" ] || { echo "Not in tmux. Run: tmux new -s lunaris"; exit 1; }
if pgrep -u "$USER" -f 'soong_ui --build-mode' >/dev/null; then
	echo "A build is already running."
	exit 1
fi
mkdir -p "$HOME/logs"
env -i HOME="$HOME" USER="$USER" LOGNAME="$USER" SHELL=/bin/bash TERM="$TERM" TMUX="$TMUX" \
	PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
	JOBS="${JOBS:-16}" HIGHMEM_JOBS="${HIGHMEM_JOBS:-2}" \
	bash "$HOME/lunaris-build.sh" 2>&1 | tee -a "$HOME/logs/lunaris-rom.log"
