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
mark_pitch = mark_size * 0.75;  // 1 文字ぶんの周方向の送り

$fn = 128;

ri = (inner_d + fit) / 2;  // 内半径
ro = ri + wall;            // 側壁の外半径
rl = ro + lip;             // リップ最大半径
rb = rl - bottom_in;       // 底面の半径

difference() {
  body();
  side_mark();
}

// 円筒部の高さ中央に、1 文字ずつ周に沿って並べる（-Y 側から読める向き）
module side_mark() {
  n = len(mark_text);
  step = mark_pitch / ro * 180 / PI;
  zc = (chamfer_h + lip_h + height) / 2;
  for (i = [0 : n - 1])
    rotate([0, 0, (i - (n - 1) / 2) * step])
      translate([0, -(ro - mark_depth), zc])
        rotate([90, 0, 0])
          linear_extrude(mark_depth + 1)
            text(mark_text[i], size = mark_size, font = mark_font,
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
