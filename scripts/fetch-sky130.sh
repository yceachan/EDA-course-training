#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/sky130
cd build/sky130
io=https://raw.githubusercontent.com/fossi-foundation/skywater-pdk-libs-sky130_fd_io/3ea30515f909f1c2f7e6ee887e83bd7fb4a78b90
sc=https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/f18d8364c46bb0ae678444d3eb4195a6b0f81ba2/flow/platforms/sky130hd/lib
model=cells/top_gpiov2/sky130_fd_io__top_gpiov2.functional.v
fetch() {
    if [[ ! -f "$1" ]]; then
        curl --create-dirs --retry 2 -fsSL "$2" -o "$1.tmp"
        echo "$3  $1.tmp" | sha256sum -c -
        mv "$1.tmp" "$1"
    fi
    echo "$3  $1" | sha256sum -c -
}
fetch core.lib "$sc/sky130_fd_sc_hd__tt_025C_1v80.lib" ec0e1067a35c8bf20b11e58d1e8ac53326067e4dac84a125cc1b917a3518d0d9
fetch pad.lib "$io/timing/sky130_fd_io__top_gpiov2_tt_tt_025C_1v80_3v30.lib" 1e08ef30d2b94db7648fe33c4c2cfa65a151307a01a3d1dcfd61a0021b452694
fetch gpio.v "$io/$model" 8835b63832795e8d1062274352c1f838ef5dc3394e9496be7e078c8dd499bed7
