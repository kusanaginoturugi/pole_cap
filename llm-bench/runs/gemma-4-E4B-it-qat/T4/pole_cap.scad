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
text_to_engrave = "ID32.8 W2.0";
mark_size  = 4.5;  // 文字の高さ
mark_depth = 0.5;  // 彫りの深さ
mark_font  = "Liberation Sans:style=Bold";

$fn = 128;

ri = (inner_d + fit) / 2;  // 内半径
ro = ri + wall;            // 側壁の外半径
rl = ro + lip;             // リップ最大半径
rb = rl - bottom_in;       // 底面の半径

difference() {
  body();
  side_engraving();
}

// 側面の刻印。円筒の曲面に沿って文字を配置し、Z方向に深さを確保する
module side_engraving() {
  // 刻印のZ位置 (底のリップ部分より上、円筒部分の高さ)
  z_start = chamfer_h + lip_h;
  z_end = height;
  z_center = (z_start + z_end) / 2;

  // 側壁の外側半径 (ro) に配置
  R_engrave = ro;

  // 0度（X軸方向）に文字を配置し、Z方向に深さを確保する
  // OpenSCADのtext()関数は、2Dの平面上の座標 (X, Y) を指定してextrudeすることで3D文字を作成します。
  // 曲面に沿った深さの一貫性を保つため、単純な外側への押し込み（Extrude）で対応します。
  translate([R_engrave, 0, z_center])
    linear_extrude(height = mark_depth)
      text(text_to_engrave, size = mark_size, font = mark_font,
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