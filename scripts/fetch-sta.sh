#!/usr/bin/env bash
# Refresh explicitly. Lab runs reuse this exact executable until the next refresh.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/sta-power
cd build/sta-power
upstream=https://github.com/The-OpenROAD-Project/OpenSTA.git
sha=$(git ls-remote --exit-code "$upstream" refs/heads/master | cut -f1)
src=OpenSTA-$sha
if [[ ! -x $sha/sta ]]; then
    if [[ ! -d $src/.git ]]; then
        git init -q "$src"
    fi
    if ! git -C "$src" cat-file -e "$sha^{commit}" 2>/dev/null; then
        git -C "$src" fetch --depth=1 --no-tags "$upstream" "$sha"
    fi
    git -C "$src" checkout --detach "$sha"

    # Fedora: extract signed development RPMs locally without a system install.
    opts=()
    if [[ -f /etc/fedora-release ]]; then
        if [[ ! -x deps/usr/bin/swig || ! -f deps/usr/include/tcl.h || ! -d deps/usr/include/eigen3 ]]; then
            mkdir -p deps
            dnf -q download swig.x86_64 tcl8-devel.x86_64 eigen3-devel.noarch
            for rpm in swig-*.rpm tcl8-devel-*.rpm eigen3-devel-*.rpm; do
                rpmkeys --checksig "$rpm"
                rpm2cpio "$rpm" | (cd deps && cpio -id --quiet)
            done
        fi
        export PATH="$PWD/deps/usr/bin:$PATH"
        export SWIG_LIB="$PWD/deps/usr/share/swig/$(swig -version | awk '/SWIG Version/{print $3}')"
        opts+=("-DTCL_INCLUDE_PATH=$PWD/deps/usr/include" "-DTCL_HEADER=$PWD/deps/usr/include/tcl.h"
               -DTCL_LIBRARY=/usr/lib64/libtcl8.6.so "-DEigen3_DIR=$PWD/deps/usr/share/cmake/eigen3")
    fi

    cudd=$PWD/cudd-cudd-3.0.0
    if [[ ! -f $cudd/cudd/.libs/libcudd.a ]]; then
        curl --retry 3 -fLSs https://codeload.github.com/ivmai/cudd/tar.gz/refs/tags/cudd-3.0.0 -o cudd.tar.gz
        echo '5fe145041c594689e6e7cf4cd623d5f2b7c36261708be8c9a72aed72cf67acce  cudd.tar.gz' | sha256sum -c -
        tar -xzf cudd.tar.gz
        (cd "$cudd" && ./configure CFLAGS='-O2 -fPIC -std=gnu11' && make -j4 cudd/libcudd.la)
    fi
    cmake -S "$src" -B "$sha" -G Ninja -DBUILD_TESTS=OFF -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_CXX_FLAGS_RELEASE="-O1 -DNDEBUG" -DCUDD_DIR:PATH="$cudd" "${opts[@]}"
    cmake --build "$sha" --target sta -j4
fi
"$sha/sta" -version
ln -sfn "$sha/sta" sta
echo "$sha" > commit
echo "OpenSTA master $sha"
