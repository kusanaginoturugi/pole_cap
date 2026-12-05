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
function f1(x) = x == floor(x) ? str(x, ".0") : str(x);  // 2 → "2.0"
mark_lines = [str("ID", f1(inner_d)), str("W", f1(wall))];  // "ID32.8", "W2.0"
mark_size  = 4.5;  // 文字の高さ
mark_depth = 0.5;  // 彫りの深さ（側壁厚み wall より十分小さく）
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

// 側面の刻印。円柱表面に配置して曲面に沿わせる
module side_engraving() {
  n = len(mark_lines);
  
  // 円柱の高さ位置（リップより上、円筒部分の中央付近）
  z_pos = height - 5;  // リップより上、円筒部分の上部付近
  
  // 各テキストの円周上の位置を計算
  total_width = mark_size * 1.5 * n;  // 総幅（近似）
  start_angle = -total_width / 2 / ro;  // 中心から偏角
  
  // 彫り込む円柱領域（側壁外側に mark_depth 分だけ）
  cylinder(h = mark_depth, r = ro, center = [0, 0, z_pos - mark_depth / 2]);
  
  // テキストを円柱表面に配置。rotate_y で曲面に沿わせる
  for (i = [0 : n - 1]) {
    angle = start_angle + i * mark_size * 1.5 / ro;
    
    // translate で円柱表面の位置に移動、rotate_y で外向き法線方向に向ける
    translate([ro * cos(angle), ro * sin(angle), z_pos])
      rotate(angle, [0,1,0])
        linear_extrude(mark_depth + 0.01)
          text(mark_lines[i], size = mark_size, font = mark_font,
               halign = "center", valign = "center");
  }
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
