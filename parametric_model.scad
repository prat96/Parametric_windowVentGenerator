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

// =========== HELPER & CONNECTOR MODULES ===========
module connector_tab(width) {
    tab_height = 15; tab_depth = total_depth;
    translate([-width/2, 0, -tab_depth/2]) cube([width, tab_height, tab_depth]);
}
module connector_slot(width) {
    tolerance = 0.5; tab_height = 16; tab_depth = total_depth + 1;
    translate([-width/2, -0.5, -tab_depth/2]) cube([width, tab_height, tab_depth]);
}
module vent_hole(len) { if (vent_shape=="circle") cylinder(h=len, d=hose_diameter, center=true); else cube([hose_width,hose_height,len], center=true); }

// ======================= ROBUST GENERATION LOGIC =======================

function tapered_x(y) = (y / window_height) * top_gap_height;

// This module generates ONE correctly shaped slice of a side panel.
module generate_side_panel_slice(is_mirrored=false) {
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
                if (piece_index < num_pieces-1) translate([tapered_x(y_end)/2, piece_len, total_depth/2]) connector_tab(tapered_x(y_end)*0.6);
            }
            if (piece_index > 0) translate([tapered_x(y_start)/2, 0, total_depth/2]) connector_slot(tapered_x(y_start)*0.6);
            
            cavity_x_start=tapered_x(y_start)-(frame_thickness/cos(tilt_angle))-frame_thickness; cavity_x_end=tapered_x(y_end)-(frame_thickness/cos(tilt_angle))-frame_thickness;
            cavity_points = [ [frame_thickness,0,frame_thickness], [frame_thickness,piece_len,frame_thickness], [cavity_x_end,piece_len,frame_thickness], [cavity_x_start,0,frame_thickness], [frame_thickness,0,total_depth-frame_thickness], [frame_thickness,piece_len,total_depth-frame_thickness], [cavity_x_end,piece_len,total_depth-frame_thickness], [cavity_x_start,0,total_depth-frame_thickness] ];
            if(cavity_x_start > frame_thickness && cavity_x_end > frame_thickness) polyhedron(cavity_points, slice_faces);
            
            // **FIXED HERE:** Logic now correctly checks if it is rendering the 'left' or 'right' side.
            hole_y_pos = window_height * (hose_position_y_percent/100);
            current_hose_side = is_mirrored ? "right" : "left";
            if (hose_side == current_hose_side && hole_y_pos >= y_start && hole_y_pos < y_end) {
                 translate([tapered_x(hole_y_pos)/2, hole_y_pos - y_start, total_depth/2]) vent_hole(tapered_x(hole_y_pos)*1.5);
            }
        }
    }
}

// Full panel generation for non-sliced mode
module full_side_panel(is_mirrored=false) {
    difference() {
        polyhedron( [ [0,0,0],[0,window_height,0],[tapered_x(window_height),window_height,0],[tapered_x(0),0,0], [0,0,total_depth],[0,window_height,total_depth],[tapered_x(window_height),window_height,total_depth],[tapered_x(0),0,total_depth] ], [ [0,1,2,3],[7,6,5,4],[0,3,7,4],[3,2,6,7],[2,1,5,6],[1,0,4,5] ]);
        current_hose_side = is_mirrored ? "right" : "left";
        if (hose_side == current_hose_side) {
            hole_y = window_height*(hose_position_y_percent/100);
            translate([tapered_x(hole_y)/2, hole_y, total_depth/2]) vent_hole(tapered_x(hole_y)*1.5);
        }
    }
}

module generate_top_panel() {
    difference() {
        union() {
            cube([window_width, top_gap_height, total_depth]);
            // Add the back plate
            cube([window_width, top_gap_height, frame_thickness]);
        }
        translate([frame_thickness, frame_thickness, 0])
            cube([max(0.1,window_width - 2*frame_thickness), max(0.1, top_gap_height-2*frame_thickness), total_depth+1]);
        if (hose_side == "top")
            translate([window_width*(hose_position_x_percent/100), top_gap_height/2, total_depth/2])
                vent_hole(total_depth*1.5);
    }
}


// **NEW MODULE**: Slicing logic specifically for the top panel.
module generate_top_panel_slice() {
    piece_index = $t;
    piece_len = window_width / num_pieces;
    x_start = piece_index * piece_len;

    translate([x_start, 0, 0]) {
        difference() {
            union() {
                cube([piece_len, top_gap_height, total_depth]);
                // Add the back plate for the slice
                cube([piece_len, top_gap_height, frame_thickness]);
                if (piece_index < num_pieces - 1) translate([piece_len, top_gap_height/2, total_depth/2]) connector_tab(top_gap_height*0.6);
            }
            if (piece_index > 0) translate([0, top_gap_height/2, total_depth/2]) connector_slot(top_gap_height*0.6);
            
            translate([-x_start + frame_thickness, frame_thickness, 0]) cube([max(0.1,window_width - 2*frame_thickness), max(0.1, top_gap_height-2*frame_thickness), total_depth+1]);
            
            hole_x_pos = window_width * (hose_position_x_percent/100);
            if (hose_side == "top" && hole_x_pos >= x_start && hole_x_pos < x_start + piece_len) {
                 translate([hole_x_pos - x_start, top_gap_height/2, total_depth/2]) vent_hole(total_depth*1.5);
            }
        }
    }
}

// ======================= FINAL RENDERING LOGIC =======================
if (part_to_render == "left") {
    if (slicing_enabled) generate_side_panel_slice(); else full_side_panel();
} else if (part_to_render == "right") {
    mirror([1,0,0]) {
        if (slicing_enabled) generate_side_panel_slice(is_mirrored=true); else full_side_panel(is_mirrored=true);
    }
} else if (part_to_render == "top") {
    if (slicing_enabled) generate_top_panel_slice(); else generate_top_panel();
}