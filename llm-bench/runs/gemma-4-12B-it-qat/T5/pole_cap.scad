$fn = 128;

difference() {
    // Outer shape
    rotate_extrude()
        polygon(points=[
            [0, 0],
            [17.8, 0],
            [18.8, 2.0],
            [18.8, 2.42],
            [18.4, 3.4],
            [18.4, 30],
            [0, 30]
        ]);

    // Inner hole
    // Radius: (32.8 / 2) = 16.4
    // Bottom at Z=3, Top at Z=30 (Height = 27)
    translate([0, 0, 3])
        cylinder(h=27, r=16.4);
}
