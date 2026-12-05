#!/usr/bin/env python3
"""QA 真机 UI 自动化助手：uiautomator dump + 精确点击（原子化，避免 dump/pull 竞态）。

用法：
  python3 docs/qa/ui.py list                       # 列出所有可交互节点
  python3 docs/qa/ui.py tap "<content-desc>"       # 按 content-desc 精确匹配点击
  python3 docs/qa/ui.py tapx "<content-desc>"      # 同上，但只打印坐标不点击
  python3 docs/qa/ui.py find "<substr>"            # 按子串查找并打印
  python3 docs/qa/ui.py dump                       # 保存当前 dump 到 .qa_tmp/ui.json
"""

import json
import os
import re
import subprocess
import sys
import time

PROJ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TMP = os.path.join(PROJ, ".qa_tmp")
REMOTE = "/sdcard/qa_ui_dump.xml"


def sh(*args, **kw):
    return subprocess.run(args, capture_output=True, text=True, **kw)


def dump_nodes(retries=4):
    """dump + pull + 解析，返回节点列表（含 bounds / desc / class / checked）。"""
    os.makedirs(TMP, exist_ok=True)
    for attempt in range(retries):
        r = sh("adb", "shell", "uiautomator", "dump", REMOTE)
        if "dumped" not in (r.stdout + r.stderr):
            time.sleep(1.2)
            continue
        time.sleep(0.6)
        p = sh("adb", "pull", REMOTE, os.path.join(TMP, "ui.xml"))
        if p.returncode != 0:
            time.sleep(1.0)
            continue
        try:
            data = open(os.path.join(TMP, "ui.xml"), encoding="utf-8").read()
        except OSError:
            time.sleep(1.0)
            continue
        nodes = parse(data)
        if nodes:
            return nodes
        time.sleep(1.0)
    return []


def parse(data):
    out = []
    for m in re.finditer(r"<node[^>]*>", data):
        s = m.group(0)
        cd = re.search(r'content-desc="([^"]*)"', s)
        cls = re.search(r'class="([^"]*)"', s)
        b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', s)
        ck = re.search(r'checked="([^"]*)"', s)
        en = re.search(r'enabled="([^"]*)"', s)
        if not b:
            continue
        x1, y1, x2, y2 = map(int, b.groups())
        out.append({
            "desc": cd.group(1) if cd else "",
            "cls": cls.group(1) if cls else "",
            "box": [x1, y1, x2, y2],
            "center": [(x1 + x2) // 2, (y1 + y2) // 2],
            "checked": ck.group(1) if ck else None,
            "enabled": en.group(1) if en else None,
        })
    return out


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
    arg = sys.argv[2] if len(sys.argv) > 2 else ""
    nodes = dump_nodes()
    if cmd == "dump":
        json.dump(nodes, open(os.path.join(TMP, "ui.json"), "w", encoding="utf-8"),
                  ensure_ascii=False, indent=1)
        print(f"{len(nodes)} nodes -> .qa_tmp/ui.json")
        return
    if cmd == "list":
        for n in nodes:
            if n["desc"].strip():
                print(f"{n['cls'][:24]:26s} {str(n['box']):26s} "
                      f"chk={n['checked']} en={n['enabled']} {n['desc'][:60]!r}")
        return
    if cmd == "find":
        for n in nodes:
            if arg in n["desc"]:
                print(f"{n['cls'][:24]:26s} {str(n['box']):26s} {n['desc'][:60]!r}")
        return
    if cmd in ("tap", "tapx"):
        # 重试：dump 可能抓到转场中间帧（节点为空或目标不在）。
        hits = []
        for attempt in range(5):
            nodes = dump_nodes()
            hits = [n for n in nodes if n["desc"] == arg]
            if hits:
                break
            time.sleep(1.0)
        if not hits:
            print(f"NOT FOUND: {arg!r}", file=sys.stderr)
            print("available:", file=sys.stderr)
            for n in nodes:
                if n["desc"].strip():
                    print(f"   {n['desc'][:60]!r} {n['box']}", file=sys.stderr)
            sys.exit(1)
        x, y = hits[0]["center"]
        print(f"tap {arg!r} @ ({x},{y}) box={hits[0]['box']}")
        if cmd == "tap":
            sh("adb", "shell", "input", "tap", str(x), str(y))
        return
    print(f"unknown command {cmd}", file=sys.stderr)
    sys.exit(1)


if __name__ == "__main__":
    main()
