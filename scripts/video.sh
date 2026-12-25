#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
lab=$1
course=materials/In-Practice/lab
mkdir -p build/"$lab"
unzip -oq "$course/vivado-library-master.zip" 'vivado-library-master/ip/rgb2dvi/*' 'vivado-library-master/if/*' -d build/video-ip
if [[ $lab == lab03 ]]; then
    python3 scripts/prepare-adv7611.py "$course/Vivado.zip"
    unzip -oj "$course/Vivado.zip" '*/mz702p_hdmi.xdc' -d build/lab03/vendor
fi
cd "build/$lab"
vivado -mode batch -source ../../scripts/video.tcl 2>&1 | tee board.log
