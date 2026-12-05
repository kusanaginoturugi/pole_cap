#!/usr/bin/env python3
"""OrcaSlicer の gcode 末尾にある設定ブロックを、3MF の project_settings.config（JSON）に流し込む。

OrcaSlicer の CLI は、ユーザープリセット（システムプリセットを継承したもの）を直接は読めない。
そこで、GUI で一度スライスした gcode の設定（全項目が解決済み）を正とし、
CLI が書き出した既定の 3MF の設定 JSON に型を合わせて上書きする。

使い方: gcode2config.py GUI.gcode default_project_settings.config > project_settings.config
"""
import json
import re
import sys

NUM = re.compile(r"^-?[\d.]+%?$")
POINT = re.compile(r"^-?[\d.]+x-?[\d.]+$")


def read_block(path):
    cfg, inside = {}, False
    with open(path, errors="replace") as f:
        for line in f:
            if line.startswith("; CONFIG_BLOCK_START"):
                inside = True
            elif line.startswith("; CONFIG_BLOCK_END"):
                break
            elif inside and line.startswith("; ") and " = " in line:
                k, v = line[2:].rstrip("\n").split(" = ", 1)
                cfg[k] = v
    if not cfg:
        raise SystemExit("gcode に設定ブロックがない")
    return cfg


def unescape(s):
    return s.replace("\\n", "\n").replace("\\r", "\r")


def split_list(v, sample):
    if v == "":
        return []
    if '"' in v:
        # "a";"b";; や 0,0;"\n0.2,0.4" のように、引用符つき・なし・空の要素が ; で並ぶ
        items, cur, quoted, esc = [], "", False, False
        for ch in v:
            if esc:
                cur += ch; esc = False
            elif ch == "\\":
                cur += ch; esc = True
            elif ch == '"':
                quoted = not quoted
            elif ch == ";" and not quoted:
                items.append(cur); cur = ""
            else:
                cur += ch
        items.append(cur)
        return [unescape(x) for x in items]
    numeric = all(NUM.match(str(x)) or POINT.match(str(x)) for x in sample) if sample else bool(NUM.match(v.split(",")[0]))
    return [x.strip() for x in v.split(",")] if numeric else [unescape(x) for x in v.split(";")]


def main():
    gcode = read_block(sys.argv[1])
    base = json.load(open(sys.argv[2]))
    # GUI 側はフィラメントの枠が複数あることがある。1 つ目（モデルに割り当てた PLA）だけ使う
    n_fil = len(split_list(gcode.get("filament_type", ""), ["PLA"])) or 1
    used = 0
    for k, dv in base.items():
        # 継承情報は捨てる（全項目が解決済みなので、継承元を探させない）
        if k not in gcode or k == "inherits_group":
            continue
        v = gcode[k]
        if isinstance(dv, list):
            new = split_list(v, dv)
            if n_fil > 1 and len(new) == n_fil and len(dv) == 1:
                new = new[:1]
            base[k] = new
        else:
            base[k] = unescape(v)
        used += 1
    # プリセット名がないので「対応プリンタ」の照合で弾かれる。条件なし（どれでも可）にする
    for k in ("compatible_printers", "compatible_prints", "print_compatible_printers"):
        if k in base:
            base[k] = []
    for k in ("compatible_printers_condition", "compatible_prints_condition"):
        if k in base:
            base[k] = ""
    json.dump(base, sys.stdout, ensure_ascii=False, indent=4)
    print(f"{used} 項目を gcode から上書き（gcode {len(gcode)} 項目、既定 {len(base)} 項目）", file=sys.stderr)


if __name__ == "__main__":
    main()
