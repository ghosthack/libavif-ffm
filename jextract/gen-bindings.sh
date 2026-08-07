#!/bin/sh
# Generate Java 22 FFM bindings for the complete public libavif API, then
# replace jextract's build-time library lookup with the runtime bundle loader.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
JX="${JEXTRACT:-$ROOT/../ffmpeg-ffm/tools/jextract-22/bin/jextract}"
PREFIX="$ROOT/build/prefix-macos-arm64"
OUT="$ROOT/core/src/main/java"
PKG="io.github.ghosthack.libavifffm.libavif"
SDK="$(xcrun --show-sdk-path)"

[ -x "$JX" ] || { echo "jextract not found at $JX (set JEXTRACT=)"; exit 1; }
[ -f "$PREFIX/include/avif/avif.h" ] || { echo "run build-natives/macos-arm64.sh first"; exit 1; }

GEN_DIR="$OUT/$(echo "$PKG" | tr . /)"
rm -rf "$GEN_DIR"

INCLUDES="$ROOT/build/libavif-jextract-includes.txt"
"$JX" --dump-includes "$INCLUDES" \
  -I "$SDK/usr/include" -I "$PREFIX/include" "$ROOT/jextract/libavif_api.h"
# jextract 22 accepts exact names rather than patterns. Take every declaration
# originating in avif.h while excluding SDK implementation details.
AVIF_ARGS="$(awk -v header="$PREFIX/include/avif/avif.h" '
  $0 == "#### Extracted from: " header { in_avif = 1; next }
  /^#### Extracted from:/ { in_avif = 0 }
  in_avif && /^--include-/ { print $1, $2 }
' "$INCLUDES")"

# AVIF_ARGS deliberately expands into option/name pairs.
# shellcheck disable=SC2086
"$JX" --output "$OUT" -t "$PKG" \
  --header-class-name LibAvif \
  -I "$SDK/usr/include" \
  -I "$PREFIX/include" \
  -l ":$PREFIX/lib/libavif.dylib" \
  $AVIF_ARGS \
  "$ROOT/jextract/libavif_api.h"

perl -0777 -pi -e \
  's/static final SymbolLookup SYMBOL_LOOKUP = .*?;/static final SymbolLookup SYMBOL_LOOKUP = io.github.ghosthack.libavifffm.LibAvifLibs.lookup();/s' \
  "$GEN_DIR/LibAvif.java"

if grep -rn "$PREFIX" "$GEN_DIR" >/dev/null; then
  echo "ERROR: build-prefix paths survived in generated stubs"; exit 1
fi
grep -q "LibAvifLibs.lookup()" "$GEN_DIR/LibAvif.java" || { echo "ERROR: lookup patch did not apply"; exit 1; }

# jextract leaves an extra blank line at EOF; normalize generated sources so
# `git diff --check` remains clean after regeneration.
find "$GEN_DIR" -type f -name '*.java' -exec perl -0777 -pi -e 's/\n+\z/\n/' {} +

echo "Generated $(find "$GEN_DIR" -type f -name '*.java' | wc -l | tr -d ' ') files into $GEN_DIR"
