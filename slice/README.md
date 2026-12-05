# slice: OrcaSlicer をコマンドで動かす

```sh
slice/slice.sh pole_cap_id32.8_wall2.0_mark.stl      # 1 個
slice/slice.sh pole_cap_id32.8_wall2.0_mark.stl 4    # 4 個並べる
```

STL と同じ場所に `<名前>_PLA_<時間>.gcode` ができる。あとは SD カードにコピーしてプリンタへ。

## 設定（kp3s_pla_0.20mm.json）

Kingroon KP3S 3.0（0.4mm ノズル）・Generic PLA・層 0.2mm・壁 5 本・充填 15%。
GUI で「0.30mm Standard @Kingroon KP3S 3.0」を元に層と壁だけ変えたプリセットと同じ中身。

## なぜこんな回りくどいことをしているか

OrcaSlicer の CLI は、GUI で作ったユーザープリセット（システムプリセットを継承したもの）を
`--load-settings` で読ませても、継承元を見つけられずに失敗する（このパッケージはシステムプリセットを
`.opc` というまとめた形で持っていて、CLI が継承元の JSON を探せない）。

そこで、GUI で一度スライスした gcode の末尾にある設定ブロック（全項目が解決済み）を、
`gcode2config.py` で 3MF の設定 JSON の形に直して保存しておく。`slice.sh` は
既定設定の 3MF を作ってから、その設定に差し替えてスライスする。

GUI 版と CLI 版で同じ 4 個並べをスライスして比べ、フィラメント量（13,116mm と 13,114mm）と
層数（150）が一致すること、設定の中身に印刷に効く違いがないことを確かめてある。
時間の見積もりが少し違う（2h9m と 2h12m）のは並べ方が違うため。

## 設定を作り直すとき

GUI で設定を変えて一度スライスし、その gcode から作り直す。

```sh
# 既定設定の 3MF から設定ファイルの型見本を取り出す
orca-slicer --datadir ~/.config/OrcaSlicer --export-3mf /tmp/d.3mf pole_cap.stl
unzip -p /tmp/d.3mf Metadata/project_settings.config > /tmp/base.json
slice/gcode2config.py GUIで作った.gcode /tmp/base.json > slice/新しい設定.json
slice/slice.sh MODEL.stl 1 slice/新しい設定.json
```
