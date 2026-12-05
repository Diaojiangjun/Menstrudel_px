#!/usr/bin/env bash
# QA 真机取证助手：同时导出 PNG（存档/看图）与 raw（像素精确测量）。
# 用法：bash docs/qa/shot.sh <name> [outdir]
set -e
NAME="$1"
OUT="${2:-docs/qa/screenshots/ui-polish}"
PROJ="D:/Android/project/Flutter Project/Menstrudel_px"
cd "$PROJ"
mkdir -p "$OUT" .qa_tmp
adb exec-out screencap -p > "$OUT/$NAME.png"
adb exec-out screencap > ".qa_tmp/$NAME.raw"
echo "saved $OUT/$NAME.png + .qa_tmp/$NAME.raw"
