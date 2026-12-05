/* pole_cap.scad - Cup-shaped cap for a drying pole
   Unit: mm, $fn = 128
*/

$fn = 128;

// Outer profile in the XZ plane (X = radius, Z = height)
// Points: (0,0) -> (17.8,0) -> (18.8,2) -> (18.8,2.42) -> (18.4,3.4) -> (18.4,30) -> (0,30)
// This creates a closed polygon that includes the axis at top and bottom.
module outer_profile() {
    rotate_extrude() {
        polygon(points=[
            [0, 0],
            [17.8, 0],
            [18.8, 2],
            [18.8, 2.42],
            [18.4, 3.4],
            [18.4, 30],
            [0, 30]
        ]);
    }
}

// Inner cavity: cylinder of radius 16.4 from Z=3 to Z=30
module inner_cavity() {
    translate([0,0,3])
        cylinder(h=27, r=16.4, $fn=$fn);
}

// Final cap: outer shape minus inner cavity
difference() {
    outer_profile();
    inner_cavity();
}