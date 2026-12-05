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
  engraving();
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

module engraving() {
  z_pos = (chamfer_h + lip_h + height) / 2;
  
  // 警告を回避するため、text() を linear_extrude して 3D オブジェクトにしたものを 
  // translate してから rotate_extrude に渡す。
  // 警告「Ignoring 3D child object for 2D operation」は、
  // rotate_extrude (2D operation) の中に linear_extrude (3D object) を入れると出る。
  // そのため、linear_extrude を rotate_extrude の外に出す。
  
  rotate_extrude()
    translate([ro, 0, z_pos])
      // ここで text() を使うのではなく、
      // 側面に沿うように rotate_extrude を適用した後に linear_extrude を適用する。
      // しかし、linear_extrude は Z 方向に押し出す。
      // 側面に対して垂直に彫り込むには、回転後の法線方向に押し出す必要がある。
      // そのため、回転させる前に linear_extrude し、rotate_extrude で円筒にする。
      // それをすると、文字の厚みが「半径方向」になる。
      linear_extrude(mark_depth + 0.01)
        text(mark_text, size = mark_size, font = mark_font,
             halign = "center", valign = "center");
}
