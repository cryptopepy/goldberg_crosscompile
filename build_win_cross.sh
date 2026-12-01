#!/bin/bash
# Cross compile steam_api64.dll (windows x64) from linux with mingw-w64.
# Same output/target as build_win_release.bat, but no windows/msvc needed.
#
# Needs: g++-mingw-w64-x86-64-posix protobuf-compiler cmake ninja-build curl
# The windows x64 protobuf runtime is built from source on the first run (it can't be the
# host's protobuf, and msvc built protobuf libs aren't link compatible with mingw).
# Set PROTOBUF_PREFIX to reuse an already built static windows x64 protobuf.
#
# Usage: ./build_win_cross.sh
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

PROTOBUF_TAG=21.12       # github release tag
PROTOBUF_VERSION=3.21.12 # keep in sync with the protoc/protobuf headers of the host
PROTOBUF_PREFIX="${PROTOBUF_PREFIX:-${TMPDIR:-/tmp}/goldberg-cross/protobuf-x64-mingw}"
BUILD_DIR="${BUILD_DIR:-${TMPDIR:-/tmp}/goldberg-cross/build-x64}"
OUT_DIR="$ROOT/release"
OBJ_DIR="$BUILD_DIR/obj"
JOBS="$(nproc 2>/dev/null || echo 4)"

CXX=x86_64-w64-mingw32-g++
CXXFLAGS="-std=c++14 -O2 -DEMU_RELEASE_BUILD -DNDEBUG -Wno-unknown-pragmas"

####################################################
# windows x64 protobuf runtime (static)
####################################################
if [ ! -f "$PROTOBUF_PREFIX/lib/libprotobuf-lite.a" ]; then
    echo ">>> building protobuf $PROTOBUF_VERSION for windows x64 into $PROTOBUF_PREFIX"
    mkdir -p "$BUILD_DIR"
    cd "$BUILD_DIR"
    if [ ! -d "protobuf-$PROTOBUF_VERSION" ]; then
        curl -fsSL -o "protobuf-$PROTOBUF_VERSION.tar.gz" \
            "https://github.com/protocolbuffers/protobuf/releases/download/v$PROTOBUF_TAG/protobuf-cpp-$PROTOBUF_VERSION.tar.gz"
        tar xzf "protobuf-$PROTOBUF_VERSION.tar.gz"
    fi
    cmake -S "$BUILD_DIR/protobuf-$PROTOBUF_VERSION" -B "$BUILD_DIR/protobuf-build" -G Ninja \
        -DCMAKE_TOOLCHAIN_FILE="$ROOT/toolchain_mingw64_x64.cmake" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="$PROTOBUF_PREFIX" \
        -Dprotobuf_BUILD_TESTS=OFF \
        -Dprotobuf_BUILD_PROTOC_BINARIES=OFF \
        -Dprotobuf_BUILD_SHARED_LIBS=OFF \
        -Dprotobuf_WITH_ZLIB=OFF >/dev/null
    cmake --build "$BUILD_DIR/protobuf-build" --target install --parallel "$JOBS"
    cd "$ROOT"
fi

####################################################
# generated protobuf sources
####################################################
echo ">>> generating dll/net.pb.{h,cc}"
protoc -I./dll/ --cpp_out=./dll/ ./dll/net.proto

####################################################
# compile
####################################################
echo ">>> compiling dll sources"
mkdir -p "$OBJ_DIR" "$OUT_DIR"
rm -f "$OBJ_DIR"/*.o

build_obj() {
    # shellcheck disable=SC2086
    $CXX $CXXFLAGS -I"$ROOT/dll" -I"$PROTOBUF_PREFIX/include" -c "$1" -o "$2"
}
export -f build_obj
export CXX CXXFLAGS ROOT PROTOBUF_PREFIX

# dll/*.cc is the protoc generated net.pb.cc
ls dll/*.cpp dll/*.cc | xargs -P "$JOBS" -I{} bash -c 'build_obj "$1" "$2/$(basename "${1%.*}").o"' _ {} "$OBJ_DIR"

####################################################
# link
####################################################
echo ">>> linking steam_api64.dll"
# -s drops the debug info that comes in with the static runtime libs (the batch script's /debug:none)
$CXX -shared -static -s -o "$OUT_DIR/steam_api64.dll" "$OBJ_DIR"/*.o \
    "$PROTOBUF_PREFIX/lib/libprotobuf-lite.a" \
    -lws2_32 -liphlpapi -ladvapi32 -lshell32 \
    -Wl,--no-undefined

####################################################
# support files (same as the batch script)
####################################################
cp Readme_release.txt "$OUT_DIR/Readme.txt"
cp -r files_example/* "$OUT_DIR/"

echo ">>> built $OUT_DIR/steam_api64.dll"
