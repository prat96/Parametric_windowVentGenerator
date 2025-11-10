// --- User Configurable Parameters ---
window_width = 400;
window_height = 600;
tilt_angle = 15;
frame_thickness = 5;
foam_depth = 25;
hose_diameter = 100;
hose_side = "left";
hose_position_x_percent = 50;
hose_position_y_percent = 50;
vent_shape = "circle";
hose_width = 150;
hose_height = 80;
// --- End of Parameters ---

$fn=64; // Sets the resolution of curved surfaces

// --- Calculated Values ---
top_gap_height = tan(tilt_angle) * window_width;
total_depth = frame_thickness + foam_depth;

// --- Modules ---

// **IMPROVED** Module for the tapered side panels
module side_panel() {
    difference() {
        // 1. Create the outer solid triangular prism
        linear_extrude(height = window_height) {
            polygon(points = [[0, 0], [top_gap_height, 0], [0, total_depth]]);
        }
        // 2. Cut out the inner cavity for the foam
        translate([frame_thickness, frame_thickness, frame_thickness]) {
            // Calculate dimensions of the inner cutout triangle
            cutout_height = window_height - (2 * frame_thickness);
            cutout_gap_height = top_gap_height - (sqrt(2) * frame_thickness) - frame_thickness;
            cutout_depth = total_depth - frame_thickness - (frame_thickness / cos(45));

            linear_extrude(height = cutout_height) {
                polygon(points = [[0, 0], [cutout_gap_height, 0], [0, cutout_depth]]);
            }
        }
    }
}

// Module for the vent hole with shape options
module vent_hole(length) {
    if (vent_shape == "circle") {
        cylinder(h = length, d = hose_diameter, center = true);
    } else if (vent_shape == "rectangle") {
        cube([hose_width, hose_height, length], center = true);
    }
}

// --- Main Assembly ---
// Generate the selected part with the vent hole if specified

if (hose_side == "left") {
    difference() {
        side_panel();
        // Position the vent hole
        translate([top_gap_height / 2, total_depth / 2, window_height * (hose_position_y_percent / 100)]) {
             rotate([0,90,0]){
                vent_hole(top_gap_height * 1.5);
             }
        }
    }
} else if (hose_side == "right") {
    // A mirrored version of the left panel
    mirror([1,0,0]) {
        difference() {
            side_panel();
             // Position the vent hole before mirroring
            translate([top_gap_height / 2, total_depth / 2, window_height * (hose_position_y_percent / 100)]) {
                 rotate([0,90,0]){
                    vent_hole(top_gap_height * 1.5);
                 }
            }
        }
    }
} else { // "top" panel
    // Note: The top panel is currently a placeholder.
    // A proper implementation would be similar to the side panels.
    difference() {
        cube([window_width, top_gap_height, total_depth]);
         // Position the vent hole
        translate([window_width * (hose_position_x_percent / 100), top_gap_height / 2, total_depth/2]){
            rotate([0,0,0]){ // Rotation might be needed
                vent_hole(total_depth*1.5);
            }
        }
    }
}