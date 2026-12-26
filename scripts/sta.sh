#!/usr/bin/env bash
# Source from the repository root. Only the explicit fetch command refreshes master.
if [[ -z ${STA:-} ]]; then
    if [[ ! -x build/sta-power/sta ]]; then
        bash scripts/fetch-sta.sh
    fi
    STA=build/sta-power/sta
fi
sta=$(realpath -e "$STA")
echo "OpenSTA $("$sta" -version) $sta"
