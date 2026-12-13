#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
在 dpkg-scanpackages 生成 Packages 后运行：
    python3 inject_desc.py Packages desc-zh-CN.json

按 Package 名匹配 desc-zh-CN.json 中的中文描述，替换对应条目的 Description 字段。
JSON 中每个值为多行字符串：第一行为短描述，后续行为长描述（用 "\n" 分隔）。
Debian 控制文件规范：Description 首行后，长描述每行需以一个空格开头；空行写作 " ."。
"""
import json
import sys


def format_description(text):
    """把中文多行文本格式化为 Debian Description 字段行列表。"""
    lines = text.split("\n")
    out = ["Description: " + lines[0]]
    for ln in lines[1:]:
        if ln == "" or ln == ".":
            out.append(" .")
        else:
            out.append(" " + ln)
    return out


def process(packages_path, mapping_path):
    with open(mapping_path, "r", encoding="utf-8") as f:
        trans = json.load(f)

    with open(packages_path, "r", encoding="utf-8", errors="replace") as f:
        raw = f.read()

    # Packages 由若干以空行分隔的 paragraph 组成
    paragraphs = raw.split("\n\n")
    changed = 0
    result = []
    for para in paragraphs:
        if not para.strip():
            result.append(para)
            continue
        lines = para.split("\n")
        pkg = None
        for line in lines:
            if line.startswith("Package: "):
                pkg = line[len("Package: "):].strip()
                break
        if pkg is None or pkg not in trans:
            result.append(para)
            continue

        # 找到 Description 块：从 "Description:" 行开始，直到下一个非续行(不以空格开头)字段
        new_lines = []
        i = 0
        n = len(lines)
        injected = False
        while i < n:
            line = lines[i]
            if line.startswith("Description:"):
                # 跳过原 Description 首行及其续行(以空格开头的行)
                i += 1
                while i < n and lines[i].startswith(" "):
                    i += 1
                new_lines.extend(format_description(trans[pkg]))
                injected = True
                changed += 1
                continue
            new_lines.append(line)
            i += 1
        if injected:
            result.append("\n".join(new_lines))
        else:
            result.append(para)

    with open(packages_path, "w", encoding="utf-8") as f:
        f.write("\n\n".join(result))

    print("injected descriptions: %d" % changed)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print("usage: inject_desc.py <Packages> <desc-zh-CN.json>", file=sys.stderr)
        sys.exit(1)
    process(sys.argv[1], sys.argv[2])
