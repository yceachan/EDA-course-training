#!/usr/bin/env bash
# Fetch pinned ICsprout55 v2 (55 nm, Apache-2.0) NLDM Liberty & GPIO models with SHA-256 checks.
# Only NLDM and GPIO are needed for synthesis and timing.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/ics55
cd build/ics55

rev=837b0d9ab2fe942ab9c4fa0a7526b512e268aea4
raw="https://raw.githubusercontent.com/openecos-projects/icsprout55-pdk/$rev"
rel="https://github.com/openecos-projects/icsprout55-pdk/releases/download/v2-2026.10.28"

fetch_file() {
    local dst=$1 url=$2 sha=$3
    if [[ ! -f "$dst" ]]; then
        curl --retry 3 -fLSs "$url" -o "$dst.tmp"
        echo "$sha  $dst.tmp" | sha256sum -c -
        mv "$dst.tmp" "$dst"
    else
        echo "$sha  $dst" | sha256sum -c -
    fi
}

# 1. GPIO 3.3V PAD Liberty (TT/SS/FF) & behavioral Verilog from pinned commit
fetch_file io_tt.lib "$raw/IP/IO/liberty/ic055l_gpio3p3v_cdg_tt_v1p20_v3p30_25c_nldm.lib" \
    ccfe43643564346e3a0d3a37d62112db077ed36e947e29c562823d265f22aae1
fetch_file io_ss.lib "$raw/IP/IO/liberty/ic055l_gpio3p3v_cdg_ss_v1p08_v2p97_125c_nldm.lib" \
    83733e85f454f133b592985f5597ebc6dd035826c258d7e1ae602f008b5fbe9c
fetch_file io_ff.lib "$raw/IP/IO/liberty/ic055l_gpio3p3v_cdg_ff_v1p32_v3p63_m40c_nldm.lib" \
    26bd8ca4e382857568540b7e19fc93bf79dce03eb23770036d6b4ceb520d2cfa
fetch_file gpio.v "$raw/IP/IO/verilog/IC055L_GPIO3P3V_CDG.v" \
    f194857aa793af424fa1fccc13a321e9e5e2f26c5d8485e429fcf62b59eb75aa
fetch_file svt_cells.v "$raw/IP/STD_cell/ICsprout55_SC9T_BASIC_SVT/verilog/ICsprout55_9TSVT_basic.v" \
    1f987b1dbbb55bb76f15d510a672d5d1adba2a24dddb503124fe44711a3d09f6

# Independent archives. The three extracted files are checked even on a cache hit.
fetch_cells() (
    vt=$1
    prefix=${vt,,}
    archive="ICsprout55_SC9T_BASIC_${vt}_liberty_nldm.tar.bz2"
    if [[ ! -f ${prefix}_tt.lib || ! -f ${prefix}_ss.lib || ! -f ${prefix}_ff.lib ]]; then
        fetch_file "$archive" "$rel/$archive" "$2"
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        names=(tt_v1p2_25c ss_v1p08_125c ff_v1p32_-40c)
        files=()
        for name in "${names[@]}"; do
            files+=("liberty/ICsprout55_9T${vt}_${name}_basic_nldm.lib")
        done
        tar -xjf "$archive" -C "$tmp" "${files[@]}"
        for i in 0 1 2; do
            mv "$tmp/${files[i]}" "${prefix}_${names[i]%%_*}.lib"
        done
    fi
    printf '%s  %s\n' "$3" "${prefix}_tt.lib" "$4" "${prefix}_ss.lib" "$5" "${prefix}_ff.lib" | sha256sum -c -
)

fetch_cells SVT 8ce6157b70e9e85e03b66525ed2fd3a88f630393483b40d3799555cb869c125c \
    3b1f37c3a9f2a51bb88e9d89414605d3a52a7b0aec69971b57715cc404a4c08a \
    5514129f090ec6e6b20ec38e89e4b971db98184a796c0b2324dcffd8121d961c \
    73d3cb93272bc835bd63971a335b2468020686a6e781612bf9eff5cc5c04ea58
fetch_cells LVT 74268fa209ff53150538a6ad21d040396bfaf9e24867899a987aa415396e5418 \
    8c92cd211f71acbab0fea5bf689b1e08e182f193ca54ac7a39fd5cf9bae2fbea \
    17967689fc0e80bd62c6f86174f741564c1a88bf0a0f5c0b7eb0d9d753660cc3 \
    39ec2bbfcb24110522dec13ae24ae8c5b12c6f27cace691d714799631b2220f2
fetch_cells HVT 16e02950ac4a7e5acce93d16a6ef6969eba850945ae9f58fc44fefb7d0cbcb23 \
    cba3fa94922851c0d245e799f827681a505388516768fd9efb466f6f8433e364 \
    fc825a6aa0ebbad47b150d4a5ee781d905a98d3a97c28cf26fa7462ab5b6ddda \
    b2d23df49ae33be2d10426d7dcbe967216f0b34e430c61242e0d65f14b0fe627
