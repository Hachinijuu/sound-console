#!/bin/bash
# double-click to build Build/SoundConsole.dmg
cd "$(dirname "$0")"
bash make-dmg.sh
echo
read -n 1 -s -r -p "press any key to close"
