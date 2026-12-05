// T5 Pole Cap Design
// Dimensions in mm
$fn = 128;

// Outer Shape Definition (Revolved Profile)
// This shape is constructed by hull() operations to ensure smooth transitions 
// matching the specified diameters at critical Z levels.

// Base diameter: 35.6 (R=17.8) at Z=0
// Transition 1: R=37.6 (R=18.8) at Z=2.0
// Flat section: R=37.6 (R=18.8) up to Z=2.42
// Transition 2: R=36.8 (R=18.4) at Z=3.4
// Top section: R=36.8 (R=18.4) up to Z=30

hull_shape = hull()
    {
        // Base section
        sphere(r = 17.8); // Z=0
        
        // Taper to R=18.8
        cylinder(r = 18.8, h = 2.0); // Z=0 to Z=2.0
        
        // Flat section at Z=2.42
        cylinder(r = 18.8, h = 0.42); // Z=2.0 to Z=2.42
        
        // Taper to R=18.4
        cylinder(r = 18.4, h = 1.0); // Z=2.42 to Z=3.4
        
        // Final cylindrical section
        cylinder(r = 18.4, h = 26.6); // Z=3.4 to Z=30.0
    };

// Inner Cavity (Cylinder)
// Inner diameter 32.8 (Radius 16.4)
inner_radius = 16.4; 
// The inner cavity starts at Z=3 and extends to Z=30.
inner_cavity = cylinder(r = inner_radius, h = 27.0); 

// Final object is the outer shape with the inner cavity subtracted
difference() {
    hull_shape;
    inner_cavity;
}