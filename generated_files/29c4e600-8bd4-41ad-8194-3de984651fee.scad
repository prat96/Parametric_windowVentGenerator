// --- User Configurable Parameters ---
window_width = 400;
window_height = 600;
tilt_angle = 14;
frame_thickness = 5;
foam_depth = 25;
hose_diameter = 100;
hose_side = "left";
hose_position_x_percent = 50;
hose_position_y_percent = 70;
// --- End of Parameters ---

$fn=64; // Sets the resolution of curved surfaces

// Calculated values
top_gap_height = tan(tilt_angle) * window_width;

// Module for the main frame body with a foam cutout
module frame_part(width, height) {
    difference() {
        // Outer solid shape
        cube([width, height, frame_thickness + foam_depth]);
        // Inner cutout for foam
        translate([frame_thickness, frame_thickness, frame_thickness]) {
            cube([width - 2 * frame_thickness, height - 2 * frame_thickness, foam_depth + 1]);
        }
    }
}

// Module for the hose hole
module vent_hole() {
    // Make the cylinder longer than the frame to ensure a clean cut
    cylinder(h = foam_depth + frame_thickness + 2, d = hose_diameter, center=true);
}


// --- Main Assembly ---
union() {

    // 1. Top Panel
    rotate([90, 0, 0])
    resize([window_width, top_gap_height, frame_thickness + foam_depth])
    difference() {
        frame_part(window_width, top_gap_height);
        // Place the vent hole if "top" is selected
        if (hose_side == "top") {
            translate([window_width * (hose_position_x_percent/100), top_gap_height/2, 0])
            rotate([90,0,0])
            vent_hole();
        }
    }


    // 2. Left Side Panel
    translate([-top_gap_height, 0, 0])
    rotate([0, -90, 0])
    rotate([0, 0, tilt_angle])
    resize([window_height, top_gap_height, frame_thickness + foam_depth])
    difference() {
        frame_part(window_height, top_gap_height);
         // Place the vent hole if "left" is selected
        if (hose_side == "left") {
            translate([window_height * (hose_position_y_percent/100), top_gap_height/2, 0])
            rotate([90,0,0])
            vent_hole();
        }
    }


    // 3. Right Side Panel
    translate([window_width, 0, 0])
    rotate([0, -90, 0])
    rotate([0, 0, tilt_angle])
    resize([window_height, top_gap_height, frame_thickness + foam_depth])
    difference() {
        frame_part(window_height, top_gap_height);
         // Place the vent hole if "right" is selected
        if (hose_side == "right") {
            translate([window_height * (hose_position_y_percent/100), top_gap_height/2, 0])
            rotate([90,0,0])
            vent_hole();
        }
    }
}