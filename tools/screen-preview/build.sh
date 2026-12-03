#!/bin/bash
# Renders the Prospector status screen on the host so layout can be checked
# without flashing. Compiles the real custom_status_screen.c and the real
# layer_roller/battery_bar widgets against a small Zephyr/ZMK shim; ZMK's own
# widgets and the two Bluetooth/HID-heavy ones are stubbed (see stubs.c).
#
# Usage: tools/screen-preview/build.sh [output.png]
set -e

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
LVGL="$ROOT/.zmk-workspace/zmk/modules/lib/gui/lvgl"
MOD="$ROOT/.zmk-modules/prospector-zmk-module"
SHIELD="$MOD/boards/shields/prospector_adapter"
OUT="${1:-$HERE/screen.png}"
BUILD="$HERE/.build"

[ -d "$LVGL" ] || { echo "LVGL not found at $LVGL - run a firmware build first"; exit 1; }
[ -d "$SHIELD" ] || { echo "prospector module not found - run a firmware build first"; exit 1; }

mkdir -p "$BUILD"

# The module tree is reset+patched by build-local.sh, so make sure the patched
# sources are what we render.
if compgen -G "$ROOT/patches/prospector-zmk-module/*.patch" >/dev/null; then
    git -C "$MOD" reset -q
    git -C "$MOD" checkout -- .
    git -C "$MOD" clean -fdq
    for p in "$ROOT"/patches/prospector-zmk-module/*.patch; do
        git -C "$MOD" apply "$p"
    done
fi

CFLAGS="-O1 -w -DLV_CONF_INCLUDE_SIMPLE -include $HERE/shim/preview_config.h -I$HERE -I$HERE/shim -I$LVGL -I$LVGL/src -I$MOD/include -I$SHIELD/include -I$SHIELD/src"

SRCS=(
  "$HERE/main.c"
  "$HERE/stubs.c"
  "$SHIELD/src/custom_status_screen.c"
  "$SHIELD/src/settings_screen.c"
  "$SHIELD/src/widgets/layer_roller.c"
  "$SHIELD/src/widgets/battery_bar.c"
  "$SHIELD/src/widgets/endpoint_status.c"
  "$SHIELD/src/widgets/wpm_graph.c"
  "$ROOT/.zmk-workspace/zmk/app/src/display/widgets/wpm_status.c"
)
while IFS= read -r f; do SRCS+=("$f"); done < <(find "$SHIELD/src/fonts" -name '*.c')

if [ ! -f "$BUILD/liblvgl.a" ]; then
    echo "Compiling LVGL (first run only)..."
    LV_OBJS=()
    while IFS= read -r f; do
        o="$BUILD/lv_$(echo "${f#$LVGL/}" | tr '/' '_' | sed 's/\.c$/.o/')"
        gcc $CFLAGS -c "$f" -o "$o" &
        LV_OBJS+=("$o")
        while [ "$(jobs -r | wc -l)" -ge "$(nproc)" ]; do wait -n; done
    done < <(find "$LVGL/src" -name '*.c')
    wait
    ar rcs "$BUILD/liblvgl.a" "${LV_OBJS[@]}"
fi

echo "Compiling screen..."
gcc $CFLAGS "${SRCS[@]}" "$BUILD/liblvgl.a" -lm -o "$BUILD/preview"

"$BUILD/preview" "$BUILD/screen.ppm"
python3 "$HERE/ppm2png.py" "$BUILD/screen.ppm" "$OUT"
echo "Wrote $OUT"
