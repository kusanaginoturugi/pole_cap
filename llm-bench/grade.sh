#!/bin/sh
# 回答を採点する。結果は <作業ディレクトリ>/result.txt と runs/scores.tsv に残る
# 使い方: ./grade.sh <作業ディレクトリ>   （例: runs/qwen3-coder/T1）
set -eu
bench=$(cd "$(dirname "$0")" && pwd)
[ $# -eq 1 ] || { echo "使い方: $0 <作業ディレクトリ>" >&2; exit 1; }
dir=$(cd "$1" && pwd)
task=$(basename "$dir")
model=$(basename "$(dirname "$dir")")
cache="$bench/.cache"
mkdir -p "$cache" "$dir/grade"

render() {  # $1=scad $2=stl
  [ -f "$2" ] && [ "$2" -nt "$1" ] && return 0
  timeout 900 openscad -q -o "$2" "$1"
}

[ -f "$dir/pole_cap.scad" ] || { echo "pole_cap.scad がない" >&2; exit 1; }
echo "== $model / $task"
render "$bench/ref/$task.scad" "$cache/$task.stl"
if ! render "$dir/pole_cap.scad" "$dir/grade/answer.stl" 2> "$dir/grade/openscad.log"; then
  echo "OpenSCAD で書き出せない（grade/openscad.log を見て）"
  out="RESULT FAIL"
else
  case $task in
    T4)
      render "$bench/ref/T5.scad" "$cache/T5.stl"
      # 刻印なし本体の外半径 = 32.8/2 + 2.0
      out=$(python3 -I "$bench/stlcmp.py" side-mark "$cache/T4.stl" "$dir/grade/answer.stl" "$cache/T5.stl" 18.4) ;;
    T3)
      # 鏡像の直し方は X 反転・Y 反転のどちらでも正解。良いほうを採る
      render "$bench/ref/T3b.scad" "$cache/T3b.stl"
      out=$(python3 -I "$bench/stlcmp.py" strict "$cache/T3.stl" "$dir/grade/answer.stl")
      case $out in *"RESULT PASS"*) ;; *)
        outb=$(python3 -I "$bench/stlcmp.py" strict "$cache/T3b.stl" "$dir/grade/answer.stl")
        case $outb in *"RESULT PASS"*|*"RESULT PARTIAL"*) out=$outb ;; esac ;;
      esac ;;
    *)
      out=$(python3 -I "$bench/stlcmp.py" strict "$cache/$task.stl" "$dir/grade/answer.stl") ;;
  esac
  # 目視用の画像: 斜め上・底面（下から）・側面（-Y 側から）
  openscad -q -o "$dir/grade/iso.png"    --imgsize=600,600 --autocenter --viewall "$dir/pole_cap.scad" 2>/dev/null || :
  openscad -q -o "$dir/grade/bottom.png" --imgsize=600,600 --projection=o --camera=0,0,0,0,180,0,90 "$dir/pole_cap.scad" 2>/dev/null || :
  openscad -q -o "$dir/grade/side.png"   --imgsize=600,600 --projection=o --camera=0,0,16,90,0,0,90 "$dir/pole_cap.scad" 2>/dev/null || :
fi
printf '%s\n' "$out" | tee "$dir/result.txt"
result=$(printf '%s\n' "$out" | sed -n 's/^RESULT //p')
case $result in PASS) pt=2 ;; PARTIAL) pt=1 ;; *) pt=0 ;; esac
mins=""
[ -f "$dir/.started" ] && mins=$(( ($(date +%s) - $(cat "$dir/.started")) / 60 ))
tsv="${RUNS:-$bench/runs}/scores.tsv"
[ -f "$tsv" ] || printf 'date\tmodel\ttask\tresult\tauto_pt\tminutes\n' > "$tsv"
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$(date +%F\ %R)" "$model" "$task" "$result" "$pt" "$mins" >> "$tsv"
echo "自動採点: $result（$pt 点）  画像: $dir/grade/{iso,bottom,side}.png"
