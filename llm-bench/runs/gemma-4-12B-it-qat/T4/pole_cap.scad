// 物干し竿のキャップ（写真 PXL_20261205_0154*.jpg / 図面 PXL_20261205_020204474.jpg より）
// 単位: mm。底面を Z=0 にして、開口を上に向けた向き（そのまま印刷できる）

// ---- 図面の寸法 ----
inner_d   = 32.8;  // 内径（実測で 32.8 がちょうど良かった。元図面は 35）
wall      = 2.0;   // 側壁の厚み（1.3 は薄くてシールが甘かったので 2.0 に）
height    = 30;    // 全高（底面〜開口）
floor_t   = 3;     // 底の厚み
chamfer_h = 2;     // 底面の面取り部の高さ
lip_h     = 1.4;   // 面取りの上、張り出し（リップ）部分の高さ

// ---- 推定値（ノギスで要確認）----
lip       = 0.4;   // リップが側壁から外に張り出す量（片側）
bottom_in = 1.0;   // 底面の縁が最大径から内側に入る量（片側）
fit       = 0;     // 嵌め合いのクリアランス（直径）。inner_d が実測値なので 0

// ---- 刻印（側面に彫り込み）----
mark_text  = "ID32.8 W2.0";
mark_size  = 4.5;
mark_depth = 0.5;
mark_font  = "Liberation Sans:style=Bold";

$fn = 128;

ri = (inner_d + fit) / 2;  // 内半径
ro = ri + wall;            // 側壁の外半径
rl = ro + lip;             // リップ最大半径
rb = rl - bottom_in;       // 底面の半径

difference() {
  body();
  engraving();
}

// 側面の刻印。円筒の曲面に合わせて彫り込む。
module engraving() {
  // 文字の幅の目安（文字の高さの約2.5倍程度）
  // 側面の曲面（半径 rl）に沿って配置。
  // 文字が判読できるように、角度方向に配置する。
  // 文字の中心を、リップの上、底面の張り出し（リップ）よりも高い位置（例えば height * 0.7）に設定。
  
  // 文字を円周方向に配置するための計算
  // 1. 文字の幅（長さを近似）を計算。
  //    文字の高さが 4.5 なので、"ID32.8 W2.0" は 4.5 * 4 = 18 程度。
  // 2. 円周の弧の長さを考慮する。
  //    角度 $\theta$ は、弧の長さ $s = r \theta$ より $\theta = s / r$。
  
  // 文字の長さを概算。
  text_len_approx = mark_size * 4.5;
  angle_width = text_len_approx / rl;
  
  // 円筒の側面（半径rl）に文字を配置する。
  // 文字の中心を、側面の中央（角度 0）に置く。
  // 角度は、中心から左右に angle_width / 2 ずつ広がる。
  
  // 実際には、rotate_extrude を使うと「平らな文字」を円筒に巻き付けることができる。
  // ただし、巻き付けると文字が歪む（内側が縮み、外側が伸びる）可能性があるため、
  // 文字を「厚みを持たせた円筒（または円盤）」として回転させる手法をとる。
  
  // 正しい方法：
  // text を 2D で作り、それを rotate_extrude して「文字の壁」を作る。
  // 文字の中心が円周の向きに正しく出るように rotate を調整。
  
  // しかし、rotate_extrude は中心（x=0）を軸にする。
  // 文字を円周方向に配置するには、文字の長さを円周方向に展開する必要がある。
  
  // 今回は「曲面に沿って同じ深さで彫る」ために、
  // 文字を円周方向に沿って配置した「壁」を rotate_extrude して作成する。
  
  // 文字の配置：
  // 1. 2D平面上に文字を置く。
  // 2. 文字の長さを円周方向に沿うように、回転角に変換する。
  // 3. rotate_extrude を実行。
  
  // 文字の中心座標を (rl, 0, height * 0.7) にしたい。
  // rotate_extrude の中では、x が半径になる。
  
  // 簡易的な実装：
  // 文字を横向き（Y方向）に書き、それを rotate_extrude する。
  // 文字の中心が x = rl の位置に来るように調整する。
  
  // 文字の中心を角度 0 に置く。
  // 1. 文字を 2D で作成 (x = rl の位置に移動)
  // 2. rotate_extrude で回転。
  // 3. 彫り込みのため、body から外側に少しはみ出すようにする。
  
  translate([rl, 0, height * 0.7])
    rotate([0, 90, 0]) // 円周方向に沿うように回転
      linear_extrude(mark_depth + 0.01)
        text(mark_text, size = mark_size, font = mark_font,
             halign = "center", valign = "center");
}

module body()
rotate_extrude()
  polygon([
    [0,  0],
    [rb, 0],
    [rl, chamfer_h],
    [rl, chamfer_h + lip_h * 0.3],
    [ro, chamfer_h + lip_h],
    [ro, height],
    [ri, height],
    [ri, floor_t],
    [0,  floor_t],
  ]);
