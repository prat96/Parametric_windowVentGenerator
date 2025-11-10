// --- User Configurable Parameters ---
window_width = 400; window_height = 600; tilt_angle = 15; frame_thickness = 5; foam_depth = 25;
hose_diameter = 100; hose_side = "top"; hose_position_x_percent = 50; hose_position_y_percent = 50;
vent_shape = "circle"; hose_width = 150; hose_height = 80;
part_to_render = "left"; slicing_enabled = false; bed_dimension = 200; num_pieces = 1;
// --- End of Parameters ---

$fn=64;

// --- Calculated Values ---
top_gap_height = tan(tilt_angle) * window_width;
total_depth = frame_thickness + foam_depth;

// =========== !! NEW PARAMETRIC CONNECTOR MODULES !! ===========
// These modules now accept the panel's width at the joint to calculate their own size.
module connector_tab(width_at_joint) {
    tab_width = width_at_joint * 0.6; // Proportional width
    tab_height = 15;
    tab_depth = total_depth;
    translate([-tab_width/2, 0, -tab_depth/2])
        cube([tab_width, tab_height, tab_depth]);
}

module connector_slot(width_at_joint) {
    tolerance = 0.5;
    tab_width = width_at_joint * 0.6 + tolerance;
    tab_height = 15 + 1;
    tab_depth = total_depth + tolerance;
    translate([-tab_width/2, -0.5, -tab_depth/2])
        cube([tab_width, tab_height, tab_depth]);
}

module vent_hole(len) { if (vent_shape=="circle") cylinder(h=len, d=hose_diameter, center=true); else cube([hose_width,hose_height,len], center=true); }

// ======================= ROBUST GENERATION LOGIC =======================

// Helper function to get the correct tapered width at any given height (y).
function tapered_x(y) = (y / window_height) * top_gap_height;

// This module generates ONE correctly shaped slice of a side panel.
module generate_side_panel_slice() {
    piece_index = $t;
    piece_len = window_height / num_pieces;
    y_start = piece_index * piece_len;
    y_end = y_start + piece_len;

    slice_points = [
        [0, 0, 0], [0, piece_len, 0], [tapered_x(y_end), piece_len, 0], [tapered_x(y_start), 0, 0],
        [0, 0, total_depth], [0, piece_len, total_depth], [tapered_x(y_end), piece_len, total_depth], [tapered_x(y_start), 0, total_depth]
    ];
    slice_faces = [ [0,1,2,3], [7,6,5,4], [0,3,7,4], [3,2,6,7], [2,1,5,6], [1,0,4,5] ];
    
    translate([0, y_start, 0]) {
        difference() {
            union() {
                polyhedron(slice_points, slice_faces);
                // **FIXED HERE:** Pass the correct panel width at the joint to the connector module.
                if (piece_index < num_pieces - 1) {
                    translate([tapered_x(y_end)/2, piece_len, total_depth/2])
                    connector_tab(tapered_x(y_end));
                }
            }
            // **FIXED HERE:** Pass the correct panel width at the joint to the connector module.
            if (piece_index > 0) {
                 translate([tapered_x(y_start)/2, 0, total_depth/2])
                 connector_slot(tapered_x(y_start));
            }

            // Foam cavity logic (unchanged)
            cavity_x_start = tapered_x(y_start) - (frame_thickness/cos(tilt_angle)) - frame_thickness;
            cavity_x_end = tapered_x(y_end) - (frame_thickness/cos(tilt_angle)) - frame_thickness;
            cavity_points = [
                [frame_thickness,0,frame_thickness], [frame_thickness,piece_len,frame_thickness], [cavity_x_end,piece_len,frame_thickness], [cavity_x_start,0,frame_thickness],
                [frame_thickness,0,total_depth-frame_thickness], [frame_thickness,piece_len,total_depth-frame_thickness], [cavity_x_end,piece_len,total_depth-frame_thickness], [cavity_x_start,0,total_depth-frame_thickness]
            ];
            if(cavity_x_start > frame_thickness && cavity_x_end > frame_thickness)
                polyhedron(cavity_points, slice_faces);

            // Vent hole logic (unchanged)
            hole_y_pos = window_height * (hose_position_y_percent/100);
            if (hole_y_pos >= y_start && hole_y_pos < y_end) {
                 translate([tapered_x(hole_y_pos)/2, hole_y_pos - y_start, total_depth/2])
                    vent_hole(total_depth*1.5);
            }
        }
    }
}

// Full panel generation for non-sliced mode
module full_side_panel(is_mirrored=false) {
    difference() {
        polyhedron(
            [ [0,0,0],[0,window_height,0],[tapered_x(window_height),window_height,0],[tapered_x(0),0,0],
              [0,0,total_depth],[0,window_height,total_depth],[tapered_x(window_height),window_height,total_depth],[tapered_x(0),0,total_depth] ],
            [ [0,1,2,3],[7,6,5,4],[0,3,7,4],[3,2,6,7],[2,1,5,6],[1,0,4,5] ]);
        
        current_hose_side = is_mirrored ? "right" : "left";
        if (hose_side == current_hose_side) {
            hole_y = window_height*(hose_position_y_percent/100);
            translate([tapered_x(hole_y)/2, hole_y, total_depth/2])
                vent_hole(total_depth*1.5);
        }
    }
}

module generate_top_panel() { /* Unchanged */ difference() { cube([window_width, top_gap_height, total_depth]); translate([frame_thickness, frame_thickness, 0]) cube([max(0.1,window_width - 2*frame_thickness), max(0.1, top_gap_height-2*frame_thickness), total_depth+1]); if (hose_side == "top") translate([window_width*(hose_position_x_percent/100), top_gap_height/2, total_depth/2]) vent_hole(total_depth*1.5); } }

// ======================= FINAL RENDERING LOGIC =======================
if (part_to_render == "left") {
    if (slicing_enabled) generate_side_panel_slice(); else full_side_panel();
} else if (part_to_render == "right") {
    mirror([1,0,0]) {
        if (slicing_enabled) generate_side_panel_slice(); else full_side_panel(is_mirrored=true);
    }
} else if (part_to_render == "top") {
    generate_top_panel();
}