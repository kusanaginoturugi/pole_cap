$fn = 128;

// Outer shape parts
module outer_shape() {
    // Z=0 to Z=2.0: R=17.8 to R=18.8
    cylinder(h=2.0, r1=17.8, r2=18.8);
    
    // Z=2.0 to Z=2.42: R=18.8 to R=18.8
    translate([0, 0, 2.0])
        cylinder(h=0.42, r1=18.8, r2=18.8);
        
    // Z=2.42 to Z=3.4: R=18.8 to R=18.4
    translate([0, 0, 2.42])
        cylinder(h=0.98, r1=18.8, r2=18.4);
        
    // Z=3.4 to Z=30.0: R=18.4 to R=18.4
    translate([0, 0, 3.4])
        cylinder(h=26.6, r1=18.4, r2=18.4);
}

// Inner void
module inner_void() {
    // From Z=3 to Z=30, radius is 16.4
    translate([0, 0, 3])
        cylinder(h=27, r=16.4);
}

difference() {
    outer_shape();
    inner_void();
}
