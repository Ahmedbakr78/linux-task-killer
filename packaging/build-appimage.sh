#!/usr/bin/env bash
# Build universal Linux_Task_Killer-2.0.0-x86_64.AppImage

set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_DIR="${ROOT_DIR}/packaging"
BUILD_DIR="${ROOT_DIR}/build/appimage"
APPDIR="${BUILD_DIR}/AppDir"
TOOLS_DIR="${ROOT_DIR}/build/tools"
DIST_DIR="${ROOT_DIR}/dist"
VERSION="2.1.0"
OUT_APPIMAGE="${DIST_DIR}/Linux_Task_Killer-${VERSION}-x86_64.AppImage"

rm -rf "$APPDIR"
mkdir -p \
    "${APPDIR}/usr/bin" \
    "${APPDIR}/usr/share/applications" \
    "${APPDIR}/usr/share/metainfo" \
    "${APPDIR}/usr/share/icons/hicolor/scalable/apps" \
    "${APPDIR}/usr/share/icons/hicolor/256x256/apps" \
    "$TOOLS_DIR" "$DIST_DIR"

install -m 0755 "${ROOT_DIR}/kill-task.sh" "${APPDIR}/usr/bin/kill-task"
install -m 0644 "${PKG_DIR}/io.github.ahmedbakr78.TaskKiller.desktop" "${APPDIR}/io.github.ahmedbakr78.TaskKiller.desktop"
install -m 0644 "${PKG_DIR}/io.github.ahmedbakr78.TaskKiller.desktop" "${APPDIR}/usr/share/applications/io.github.ahmedbakr78.TaskKiller.desktop"
install -m 0644 "${PKG_DIR}/io.github.ahmedbakr78.TaskKiller.metainfo.xml" "${APPDIR}/usr/share/metainfo/io.github.ahmedbakr78.TaskKiller.metainfo.xml"
install -m 0644 "${PKG_DIR}/io.github.ahmedbakr78.TaskKiller.svg" "${APPDIR}/io.github.ahmedbakr78.TaskKiller.svg"
install -m 0644 "${PKG_DIR}/io.github.ahmedbakr78.TaskKiller.svg" "${APPDIR}/usr/share/icons/hicolor/scalable/apps/io.github.ahmedbakr78.TaskKiller.svg"

if command -v convert >/dev/null 2>&1; then
    convert -background none "${PKG_DIR}/io.github.ahmedbakr78.TaskKiller.svg" -resize 256x256 "${APPDIR}/io.github.ahmedbakr78.TaskKiller.png"
    cp "${APPDIR}/io.github.ahmedbakr78.TaskKiller.png" "${APPDIR}/usr/share/icons/hicolor/256x256/apps/io.github.ahmedbakr78.TaskKiller.png"
    cp "${APPDIR}/io.github.ahmedbakr78.TaskKiller.png" "${APPDIR}/.DirIcon"
else
    cp "${APPDIR}/io.github.ahmedbakr78.TaskKiller.svg" "${APPDIR}/.DirIcon"
fi

cat > "${APPDIR}/AppRun" <<'EOF'
#!/usr/bin/env bash
HERE="$(dirname -- "$(readlink -f -- "$0")")"
export APPDIR="${HERE}"
export PATH="${HERE}/usr/bin:${PATH}"
exec "${HERE}/usr/bin/kill-task" "$@"
EOF
chmod 0755 "${APPDIR}/AppRun"

if command -v desktop-file-validate >/dev/null 2>&1; then
    desktop-file-validate "${APPDIR}/io.github.ahmedbakr78.TaskKiller.desktop"
fi
if command -v appstreamcli >/dev/null 2>&1; then
    appstreamcli validate --no-net "${APPDIR}/usr/share/metainfo/io.github.ahmedbakr78.TaskKiller.metainfo.xml"
fi

APPIMAGETOOL_BIN="$(command -v appimagetool || true)"
if [[ -z "$APPIMAGETOOL_BIN" ]]; then
    APPIMAGETOOL_BIN="${TOOLS_DIR}/appimagetool-x86_64.AppImage"
    if [[ ! -x "$APPIMAGETOOL_BIN" ]]; then
        echo "Downloading appimagetool-x86_64.AppImage..."
        curl -fL "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage" -o "$APPIMAGETOOL_BIN"
        chmod +x "$APPIMAGETOOL_BIN"
    fi
fi

export ARCH=x86_64
if "$APPIMAGETOOL_BIN" --appimage-extract-and-run --no-appstream "$APPDIR" "$OUT_APPIMAGE" 2>/dev/null; then
    true
else
    "$APPIMAGETOOL_BIN" --no-appstream "$APPDIR" "$OUT_APPIMAGE"
fi

chmod 0755 "$OUT_APPIMAGE"
echo "Built AppImage: ${OUT_APPIMAGE}"
ls -lh "$OUT_APPIMAGE"
