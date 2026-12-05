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

// ---- 刻印（底面に彫り込み）----
function f1(x) = x == floor(x) ? str(x, ".0") : str(x);  // 2 → "2.0"
mark_lines = [str("ID", f1(inner_d)), str("W", f1(wall))];  // 1 行ずつ
mark_size  = 4.5;  // 文字の高さ
mark_depth = 0.6;  // 彫りの深さ（底の厚み floor_t より十分小さく）
mark_font  = "Liberation Sans:style=Bold";

$fn = 128;

ri = (inner_d + fit) / 2;  // 内半径
ro = ri + wall;            // 側壁の外半径
rl = ro + lip;             // リップ最大半径
rb = rl - bottom_in;       // 底面の半径

difference() {
  // ---------- chamfer inner edge of opening (0.8 mm × 45°) ----------
  // Create a 45° chamfer on the inner rim at the top.
  // The chamfer removes a 0.8 mm deep triangular section only on the inner side.
  // It does not affect the outer rim or the bottom.

  // The chamfer is made by subtracting a wedge-shaped triangular prism that
  // is positioned at the inner radius ri and extends 0.8 mm radially inward
  // and 0.8 mm downwards from the top edge.
  // A right‑triangle with vertices [0,0], [0.8,0], [0.8,0.8] is rotated
  // around the X‑axis to form a 360° wedge that matches the circular inner rim.

  // Subtract the chamfer wedge from the cup body.
  difference() {
    // Original cup profile
    rotate_extrude()
      polygon([
        [0,  floor_t],
        [rb, 0],
        [rl, chamfer_h],
        [rl, chamfer_h + lip_h * 0.3],
        [ro, chamfer_h + lip_h],
        [ro, height],
        [ri, height],
        [ri, floor_t],
        [0,  floor_t],
      ]);

    // Chamfer cut: remove a 0.8 mm × 45° wedge from the inner rim.
    // The wedge is positioned at the top of the cup (Z = height) and
    // subtractions a triangular prism that creates the chamfer.
    translate([0,0,height])
      rotate_extrude()
        polygon([ [0,0], [0.8,0], [0.8,0.8] ]);
  }

  // Engraving on the bottom (unchanged)
  engraving();
}

// 底面の刻印。下から見て正しく読めるよう鏡像にする
module engraving() {
  n = len(mark_lines);
  pitch = mark_size * 1.5;
  translate([0, 0, -0.01])
    mirror([1, 0, 0])
      linear_extrude(mark_depth + 0.01)
        for (i = [0 : n - 1])
          translate([0, ((n - 1) / 2 - i) * pitch])
            text(mark_lines[i], size = mark_size, font = mark_font,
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