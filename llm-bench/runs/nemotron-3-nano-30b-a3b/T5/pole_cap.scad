$fn = 128;

// Outer shape sections
outer_base = cylinder(d1=35.6, d2=37.6, h=2.0);
outer_mid = translate([0,0,2.0]) cylinder(d=37.6, h=0.42);
outer_taper = translate([0,0,2.42]) cylinder(d1=37.6, d2=36.8, h=0.98);
outer_top = translate([0,0,3.4]) cylinder(h=26.6, d=36.8);

// Inner cavity
inner_cyl = translate([0,0,3]) cylinder(d=32.8, h=27);

// Final part
difference() {
    union() {
        outer_base;
        outer_mid;
        outer_taper;
        outer_top;
    }
    inner_cyl;
}