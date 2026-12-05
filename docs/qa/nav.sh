#!/usr/bin/env bash
# QA 真机导航助手（避开 Flutter 页面内嵌滚动歧义，统一用 uiautomator 定位 + 点击）。
set -e
PROJ="D:/Android/project/Flutter Project/Menstrudel_px"
cd "$PROJ"

dump() {
  # 用唯一文件名，避免 adb pull 命中旧缓存（uiautomator dump 会覆盖同名文件，
  # 但 pull 有时拿到上一次的内容）。dump 后 sleep 让文件落盘。
  local f="ui_$$.xml"
  adb shell uiautomator dump "//sdcard/$f" >/dev/null 2>&1
  sleep 1
  adb pull "//sdcard/$f" .qa_tmp/ui.xml >/dev/null 2>&1
  adb shell rm -f "//sdcard/$f" >/dev/null 2>&1
}

# 打印所有含文本/描述的节点：desc | bounds
list() {
  python - <<'PY'
import re
d = open('.qa_tmp/ui.xml', encoding='utf-8').read()
for m in re.finditer(r'<node[^>]*>', d):
    s = m.group(0)
    cd = re.search(r'content-desc="([^"]*)"', s)
    b = re.search(r'bounds="([^"]*)"', s)
    cls = re.search(r'class="([^"]*)"', s)
    if cd and cd.group(1).strip():
        print(f"{cls.group(1):26s} {b.group(1):26s} {cd.group(1)[:60]!r}")
PY
}

# 按 content-desc 精确匹配点击（取节点中心）
tapdesc() {
  local target="$1"
  local xy
  xy=$(python - <<PY
import re
d = open('.qa_tmp/ui.xml', encoding='utf-8').read()
target = """$target"""
for m in re.finditer(r'<node[^>]*>', d):
    s = m.group(0)
    cd = re.search(r'content-desc="([^"]*)"', s)
    b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', s)
    if cd and b and cd.group(1) == target:
        x1, y1, x2, y2 = map(int, b.groups())
        print((x1 + x2) // 2, (y1 + y2) // 2)
        break
PY
)
  if [ -z "$xy" ]; then echo "NOT FOUND: $target" >&2; return 1; fi
  echo "tap $target @ $xy" >&2
  adb shell input tap $xy
}

case "$1" in
  dump) dump; list ;;
  list) list ;;
  tap) dump; tapdesc "$2" ;;
  tapxy) adb shell input tap "$2" "$3" ;;
  back) adb shell input keyevent KEYCODE_BACK ;;
  *) echo "usage: nav.sh {dump|list|tap <desc>|tapxy X Y|back}" >&2; exit 1 ;;
esac
