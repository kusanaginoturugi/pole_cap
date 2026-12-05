#!/bin/sh
# 回答用の作業ディレクトリを作る。LLM にはこのディレクトリだけ見せる
# 使い方: ./new-run.sh <モデル名> <T1〜T5>
set -eu
bench=$(cd "$(dirname "$0")" && pwd)
[ $# -eq 2 ] || { echo "使い方: $0 <モデル名> <T1〜T5>" >&2; exit 1; }
model=$1 task=$2
[ -f "$bench/tasks/$task.md" ] || { echo "お題がない: $task" >&2; exit 1; }
dir="${RUNS:-$bench/runs}/$model/$task"
[ -e "$dir" ] && { echo "もうある: $dir" >&2; exit 1; }
mkdir -p "$dir"
case $task in
  T3) cp "$bench/base/pole_cap_buggy.scad" "$dir/pole_cap.scad" ;;
  T5) ;;
  *)  cp "$bench/base/pole_cap.scad" "$dir/pole_cap.scad" ;;
esac
cp "$bench/tasks/$task.md" "$dir/PROMPT.md"
date +%s > "$dir/.started"
echo "$dir"
