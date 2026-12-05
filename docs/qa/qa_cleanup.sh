#!/usr/bin/env bash
# QA 复验收尾：把真机恢复到复验前的默认状态。
#
# 复验期间 QA 为验证深浅两色改过系统夜间模式，并在 App 内改过
# 个性化（强调色 / 字号 / 圆角 / 首页模块）与头像。此脚本一键复位。
#
# 用法：bash docs/qa/qa_cleanup.sh
# 前置：设备已通过 adb 连接（adb devices 能看到 device）。

set -e
PROJ="D:/Android/project/Flutter Project/Menstrudel_px"
cd "$PROJ"
PKG=com.px.zhixu

echo "[1/4] 关闭系统夜间模式（复验前为 night no / ui_night_mode 1）"
adb shell "cmd uimode night no" || true
adb shell "settings put secure ui_night_mode 1" || true
adb shell "cmd uimode night" || true

echo "[2/4] 重启 App 使主题刷新"
adb shell am force-stop "$PKG" || true
sleep 2
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
sleep 6

echo "[3/4] App 内复位：外观主题→跟随系统 / 个性化→恢复默认 / 头像→晨曦"
python docs/qa/ui.py tap "我的&#10;我的" || true
sleep 3

# 外观主题：跟随系统
python docs/qa/ui.py tap "跟随系统" || true
sleep 3

# 个性化 → 恢复默认设置（强调色 rose / 字体 标准 / 圆角 标准 / 模块全开）
python docs/qa/ui.py tap "个性化" || true
sleep 3
for _ in $(seq 1 10); do
  adb shell input swipe 632 2350 632 1750 300
  sleep 0.5
done
sleep 1
adb shell input tap 632 2556 || true   # 「恢复默认设置」按钮位置
sleep 3
python docs/qa/ui.py tap "返回" || true
sleep 3

# 头像 → 晨曦（默认头像，索引 0）
python docs/qa/ui.py tap "选择头像" || true
sleep 3
python docs/qa/ui.py tap "晨曦" || true
sleep 2
python docs/qa/ui.py tap "完成" || true
sleep 3

echo "[4/4] 校验最终状态"
python docs/qa/ui.py list 2>/dev/null | grep -E "头像|个性化|外观主题|跟随系统|深色|浅色" || true

echo
echo "完成。最终应为："
echo "  · 系统夜间模式 = no，ui_night_mode = 1"
echo "  · App 外观主题 = 跟随系统"
echo "  · 个性化 = 强调色 玫瑰 · 字体 标准 · 圆角 标准（模块全开）"
echo "  · 头像 = 晨曦（默认头像）"
echo "  · 未卸载 App、未清数据"
