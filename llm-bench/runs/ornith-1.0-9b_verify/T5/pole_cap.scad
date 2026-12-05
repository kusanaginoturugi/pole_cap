$fn = 128;

difference() {
    union() {
        translate([0, 0, 0])  * cylinder(h=2.0,  $center=false, r1=17.8, r2=18.8);
        translate([0, 0, 2.0]) * cylinder(h=0.42, $center=false, r=18.8);
        translate([0, 0, 2.42]) * cylinder(h=0.98, $center=false, r1=18.8, r2=18.4);
        translate([0, 0, 3.4]) * cylinder(h=26.6, $center=false, r=18.4);
    }
    translate([0, 0, 3]) * cylinder(h=27, $center=false, r=16.4);
}
