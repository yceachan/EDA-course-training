#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
rev=f18d8364c46bb0ae678444d3eb4195a6b0f81ba2
url=https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/$rev/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib
curl -fLSs "$url" -o build/nangate.lib.tmp
echo '8d540a4d4cf6d09d27c87ad067857a9c0c2eeb023ab7a56e058cd3113db4e9b1  build/nangate.lib.tmp' | sha256sum -c -
mv build/nangate.lib.tmp build/nangate.lib
