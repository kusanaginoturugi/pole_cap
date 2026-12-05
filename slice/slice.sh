#!/bin/sh
# OrcaSlicer をコマンドで動かして STL を gcode にする（GUI と同じ設定で）
# 使い方: ./slice.sh MODEL.stl [個数] [設定.json]
#   個数の既定は 1。複数なら自動で並べる
#   設定の既定は kp3s_pla_0.20mm.json（KP3S 3.0・Generic PLA・層 0.2mm・壁 5 本）
#   gcode は STL と同じ場所に <名前>_PLA_<時間>.gcode で出る（GUI と同じ名付け）
set -eu
here=$(cd "$(dirname "$0")" && pwd)
[ $# -ge 1 ] || { sed -n '2,7p' "$0" >&2; exit 1; }
stl=$(realpath "$1") n=${2:-1} cfg=$(realpath "${3:-$here/kp3s_pla_0.20mm.json}")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cd "$tmp"  # orca-slicer は今いる場所にログ（00000.log・result.json）を置くので

# 1. 既定設定で 3MF を作る（並べるのもここで）
set --
i=0; while [ $i -lt "$n" ]; do set -- "$@" "$stl"; i=$((i + 1)); done
orca-slicer --datadir "$HOME/.config/OrcaSlicer" --arrange 1 --export-3mf "$tmp/in.3mf" "$@" > "$tmp/log" 2>&1 \
  || { cat "$tmp/log" >&2; exit 1; }

# 2. 設定を差し替える
mkdir "$tmp/x"; (cd "$tmp/x" && unzip -q ../in.3mf)
cp "$cfg" "$tmp/x/Metadata/project_settings.config"
(cd "$tmp/x" && zip -q -r -X ../job.3mf .)

# 3. スライス
orca-slicer --datadir "$HOME/.config/OrcaSlicer" --slice 0 --outputdir "$tmp/out" "$tmp/job.3mf" > "$tmp/log" 2>&1 \
  || { cat "$tmp/log" "$tmp/out/result.json" >&2 2>/dev/null; exit 1; }

g="$tmp/out/plate_1.gcode"
t=$(sed -n 's/^; estimated printing time (normal mode) = //p' "$g" | tr -d ' ')
out="${stl%.stl}_PLA_${t}.gcode"
cp "$g" "$out"
echo "$out"
sed -n 's/^; \(estimated printing time (normal mode)\|total layers count\|filament used \[mm\]\|filament used \[g\]\) = /  \1: /p' "$g"
