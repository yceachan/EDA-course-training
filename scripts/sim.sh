#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
lab=${1:?usage: sim.sh lab01}
mkdir -p "build/$lab"
exec > >(tee "build/$lab/sim.log") 2>&1
set -x
iverilog -g2012 -Wall -s tb -o "build/$lab/sim" codebase/"$lab"/rtl/*.v codebase/"$lab"/tb/*.sv
cd "build/$lab"
vvp ./sim
