#!/bin/sh
# Run on x86-64 Linux with gcc/g++, cmake, ninja, git, perl and patchelf.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-$ROOT/build/libavif-1.4.2}"
PREFIX="$ROOT/build/prefix-linux-x64"
DEST="$ROOT/natives/src/main/resources/libavif-natives/linux-x64"
BUILD="$SRC/build-linux-x64"

cmake -S "$SRC" -B "$BUILD" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DCMAKE_INSTALL_LIBDIR=lib \
  -DBUILD_SHARED_LIBS=ON \
  -DAVIF_CODEC_AOM=LOCAL \
  -DAVIF_CODEC_AOM_DECODE=OFF \
  -DAVIF_CODEC_AOM_ENCODE=ON \
  -DAVIF_CODEC_DAV1D=LOCAL \
  -DAVIF_LIBYUV=LOCAL \
  -DAVIF_BUILD_APPS=OFF \
  -DAVIF_BUILD_TESTS=OFF \
  -DAVIF_BUILD_EXAMPLES=OFF \
  -DAVIF_BUILD_GDK_PIXBUF=OFF
cmake --build "$BUILD" --parallel
cmake --install "$BUILD"

rm -rf "$DEST"
mkdir -p "$DEST"

so="$(readlink -f "$PREFIX/lib/libavif.so")"
base="$(patchelf --print-soname "$so")"
cp "$so" "$DEST/$base"
chmod 644 "$DEST/$base"
patchelf --set-rpath '$ORIGIN' "$DEST/$base"
printf '%s\n' "$base" > "$DEST/manifest.txt"

if readelf -d "$DEST/$base" | awk '/NEEDED/ {print $NF}' | tr -d '[]' \
    | grep -vE '^(libc|libm|libpthread|libdl|librt|libstdc\+\+|libgcc_s)\.so|^ld-linux'; then
  echo "ERROR: $base links unexpected libraries (above)"; exit 1
fi

cp "$SRC/LICENSE" "$DEST/LICENSE.libavif"
cp "$BUILD/_deps/libaom-src/LICENSE" "$DEST/LICENSE.aom"
cp "$BUILD/_deps/dav1d-src/COPYING" "$DEST/LICENSE.dav1d"
cp "$BUILD/_deps/libyuv-src/LICENSE" "$DEST/LICENSE.libyuv"
{
  echo "libavif 1.4.2 (linux-x64)"
  echo "built: $(date -u +%Y-%m-%dT%H:%M:%SZ) on $(uname -sm)"
  echo "source: https://github.com/AOMediaCodec/libavif tag v1.4.2 (unmodified)"
  echo "dav1d: 1.5.3, https://code.videolan.org/videolan/dav1d (unmodified)"
  echo "libaom: 3.14.1, https://aomedia.googlesource.com/aom (unmodified)"
  echo "libyuv: 644251f252a84bf8ce91ff0aca86a9b16b069ab8, https://chromium.googlesource.com/libyuv/libyuv (unmodified)"
  echo "roles: dav1d decode, libaom encode, libyuv color conversion"
  echo "cmake flags: Release, BUILD_SHARED_LIBS=ON, AVIF_CODEC_DAV1D=LOCAL, AVIF_CODEC_AOM=LOCAL (encode only), AVIF_LIBYUV=LOCAL"
} > "$DEST/BUILD-INFO.txt"

echo "staged:"
ls -la "$DEST"
