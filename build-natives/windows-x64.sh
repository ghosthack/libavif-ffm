#!/bin/sh
# Run from an MSYS2 MINGW64 shell. Prerequisites:
#   pacman -S --needed mingw-w64-x86_64-toolchain mingw-w64-x86_64-cmake \
#     mingw-w64-x86_64-ninja mingw-w64-x86_64-nasm mingw-w64-x86_64-meson git perl
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-$ROOT/build/libavif-1.4.2}"
PREFIX="$ROOT/build/prefix-windows-x64"
DEST="$ROOT/natives/src/main/resources/libavif-natives/windows-x64"
BUILD="$SRC/build-windows-x64"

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

dll="$(find "$PREFIX/bin" -maxdepth 1 -iname '*avif*.dll' | head -1)"
[ -n "$dll" ] || { echo "ERROR: installed libavif DLL not found"; exit 1; }

: > "$DEST/manifest.txt"
for runtime in libwinpthread-1.dll libgcc_s_seh-1.dll libstdc++-6.dll; do
  if [ -f "/mingw64/bin/$runtime" ] && objdump -p "$dll" | grep -qi "DLL Name: $runtime"; then
    cp "/mingw64/bin/$runtime" "$DEST/$runtime"
    echo "$runtime" >> "$DEST/manifest.txt"
  fi
done
base="$(basename "$dll")"
cp "$dll" "$DEST/$base"
echo "$base" >> "$DEST/manifest.txt"

ALLOWED='avif|libavif|libwinpthread|libgcc_s_seh|libstdc\+\+|KERNEL32|USER32|ADVAPI32|msvcrt|ntdll|api-ms-|ucrtbase'
for file in "$DEST"/*.dll; do
  if objdump -p "$file" | awk '/DLL Name:/{print $3}' | grep -viE "^($ALLOWED)"; then
    echo "ERROR: $file imports unexpected DLLs (above)"; exit 1
  fi
done

cp "$SRC/LICENSE" "$DEST/LICENSE.libavif"
cp "$BUILD/_deps/libaom-src/LICENSE" "$DEST/LICENSE.aom"
cp "$BUILD/_deps/dav1d-src/COPYING" "$DEST/LICENSE.dav1d"
cp "$BUILD/_deps/libyuv-src/LICENSE" "$DEST/LICENSE.libyuv"
{
  echo "libavif 1.4.2 (windows-x64), built from unmodified source with MSYS2 mingw-w64"
  echo "built: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "source: https://github.com/AOMediaCodec/libavif tag v1.4.2 (unmodified)"
  echo "dav1d: 1.5.3, https://code.videolan.org/videolan/dav1d (unmodified)"
  echo "libaom: 3.14.1, https://aomedia.googlesource.com/aom (unmodified)"
  echo "libyuv: 644251f252a84bf8ce91ff0aca86a9b16b069ab8, https://chromium.googlesource.com/libyuv/libyuv (unmodified)"
  echo "roles: dav1d decode, libaom encode, libyuv color conversion"
  echo "cmake flags: Release, BUILD_SHARED_LIBS=ON, AVIF_CODEC_DAV1D=LOCAL, AVIF_CODEC_AOM=LOCAL (encode only), AVIF_LIBYUV=LOCAL"
} > "$DEST/BUILD-INFO.txt"

echo "staged:"
ls -la "$DEST"
