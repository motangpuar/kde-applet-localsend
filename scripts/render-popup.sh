#!/bin/sh
# Render the popup with sample data under one or more Plasma themes, at 2x.
#   scripts/render-popup.sh [out-dir] [theme...]   (default: build/render, breeze-light breeze-dark)
# Each theme gets a throwaway config dir whose plasmarc names it, so the user's settings are not
# touched. Themes are looked up in the usual data dirs plus the host's, when run in a container.
# Offscreen: no GPU and no blur. Check the result on the live desktop as well.
set -eu
HERE=$(cd -- "$(dirname -- "$0")/.." && pwd)
OUT=${1:-$HERE/build/render}
[ $# -gt 0 ] && shift
THEMES=${*:-breeze-light breeze-dark}
mkdir -p "$OUT"
QML=$(command -v qml6 || command -v qml || true)
[ -n "$QML" ] || { echo "render-popup: qml6 not found" >&2; exit 2; }

DATA_DIRS=${XDG_DATA_DIRS:-/usr/local/share:/usr/share}
for extra in /run/host/usr/share "/home/$(id -un)/.local/share"; do
    [ -d "$extra/plasma/desktoptheme" ] && DATA_DIRS="$DATA_DIRS:$extra"
done

CFG=$(mktemp -d)
trap 'rm -rf "$CFG"' EXIT
for theme in $THEMES; do
    mkdir -p "$CFG/$theme"
    printf '[Theme]\nname=%s\n' "$theme" > "$CFG/$theme/plasmarc"
    # Colours as plasmashell takes them: the theme's own colors file, else the system scheme.
    scheme=""
    for dir in $(printf '%s' "$DATA_DIRS" | tr ':' ' '); do
        [ -f "$dir/plasma/desktoptheme/$theme/colors" ] && { scheme="$dir/plasma/desktoptheme/$theme/colors"; break; }
    done
    if [ -z "$scheme" ]; then
        case "$theme" in *dark*|*Dark*) scheme=/usr/share/color-schemes/BreezeDark.colors ;;
                         *) scheme=/usr/share/color-schemes/BreezeLight.colors ;; esac
    fi
    cp "$scheme" "$CFG/$theme/kdeglobals"
    XDG_CONFIG_HOME="$CFG/$theme" XDG_DATA_DIRS="$DATA_DIRS" QT_QUICK_CONTROLS_STYLE=org.kde.desktop \
    QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen QT_SCALE_FACTOR=2 \
        timeout 60 "$QML" "$HERE/tests/render/RenderPopup.qml" -- "$OUT/$theme" >"$CFG/$theme.log" 2>&1 &
done
# One renderer per theme runs at the same time; each is light (one window, four frames).
wait
cat "$CFG"/*.log | grep -E 'wrote|FAILED|Error|error|TypeError|ReferenceError|not defined|Binding loop' || true
ls "$OUT"/*.png >/dev/null
