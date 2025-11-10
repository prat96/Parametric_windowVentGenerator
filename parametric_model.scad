// --- User Configurable Parameters ---
window_width = 400;
window_height = 600;
tilt_angle = 15;
frame_thickness = 5;
foam_depth = 25;
hose_diameter = 100;
hose_side = "top";
hose_position_x_percent = 50;
hose_position_y_percent = 50;
vent_shape = "circle";
hose_width = 150;
hose_height = 80;
part_to_render = "left"; // New parameter: "left", "right", "top", or "all"
// --- End of Parameters ---

$fn=64;

// --- Calculated Values ---
top_gap_height = tan(tilt_angle) * window_width;
total_depth = frame_thickness + foam_depth;

// --- Modules ---
module side_panel() {
    difference() {
        linear_extrude(height = window_height) {
            polygon(points = [[0, 0], [top_gap_height, 0], [0, total_depth]]);
        }
        translate([frame_thickness, frame_thickness, frame_thickness]) {
            cutout_height = window_height - (2 * frame_thickness);
            cutout_gap_height = top_gap_height - (sqrt(2) * frame_thickness) - frame_thickness;
            cutout_depth = total_depth - frame_thickness - (frame_thickness / cos(45));
            linear_extrude(height = cutout_height) {
                polygon(points = [[0, 0], [cutout_gap_height, 0], [0, cutout_depth]]);
            }
        }
    }
}

module vent_hole(length) {
    if (vent_shape == "circle") {
        cylinder(h = length, d = hose_diameter, center = true);
    } else if (vent_shape == "rectangle") {
        cube([hose_width, hose_height, length], center = true);
    }
}

// Module for the top panel frame
module top_panel() {
     difference() {
        cube([window_width, top_gap_height, total_depth]);
        translate([frame_thickness, frame_thickness, frame_thickness]){
            cube([window_width - (2*frame_thickness), top_gap_height - (2*frame_thickness), total_depth]);
        }
    }
}

// --- Main Assembly ---
// The new 'part_to_render' variable controls what is displayed

if (part_to_render == "left") {
    difference() {
        side_panel();
        if (hose_side == "left") {
            translate([top_gap_height / 2, total_depth / 2, window_height * (hose_position_y_percent / 100)]) 
            rotate([0,90,0]) vent_hole(top_gap_height * 1.5);
        }
    }
} else if (part_to_render == "right") {
    mirror([1,0,0])
    difference() {
        side_panel();
        if (hose_side == "right") {
            translate([top_gap_height / 2, total_depth / 2, window_height * (hose_position_y_percent / 100)]) 
            rotate([0,90,0]) vent_hole(top_gap_height * 1.5);
        }
    }
} else if (part_to_render == "top") {
    difference() {
        top_panel();
        if (hose_side == "top") {
            translate([window_width * (hose_position_x_percent / 100), top_gap_height / 2, total_depth/2])
            vent_hole(total_depth * 1.5);
        }
    }
}