// Z-axis rack for the chess robot
// Purpose:   Rack on the column wall; the Z gear on the carriage runs on it.
// Material:  PETG
// Print:     lying on its side (8 mm thickness = print height), teeth profile flat on the bed
// Interfaces: 2x M3 tabs -> spacer strip of column_wall.scad; mesh with z_gear.scad
// Module 1, 140 mm long, 8 mm thick, 12 mm high incl. teeth
// Teeth only in the middle, flat tabs with M3 holes at both ends for mounting.
include <common.scad>
include <BOSL2/gears.scad>

rack_length  = 140;
rack_thick   = 8;
rack_height  = 12;    // total height incl. teeth
tooth_count  = 35;    // 35 * pi = ~110 mm of teeth, enough for 100 mm travel

tooth_depth = 2.25 * gear_module;
backing     = rack_height - tooth_depth;
teeth_len   = tooth_count * PI * gear_module;
tab_len     = (rack_length - teeth_len) / 2;

$fn = 48;

// BOSL2 rack: length along X, thickness along Y, teeth pointing +Z.
// Bottom of the rack sits at z = 0 here.
module rack_body() {
    difference() {
        union() {
            up(rack_height - 1 * gear_module)     // move so the bottom is at z = 0
                rack(mod = gear_module, teeth = tooth_count, thickness = rack_thick,
                     backing = backing, backlash = gear_backlash, anchor = CENTER);
            for (s = [-1, 1])
                right(s * (teeth_len / 2 + tab_len / 2))
                    cuboid([tab_len + 0.02, rack_thick, backing], anchor = BOTTOM);
        }
        // M3 holes through the tabs, counterbored from the tooth side
        for (s = [-1, 1])
            right(s * (teeth_len / 2 + tab_len / 2))
                m3_counterbore(backing);
    }
}

// Column frame: length along z (z = 26 ... 166), thickness along x (-4 ... 4), teeth towards +y,
// back face at y = 5, pitch line at y = 16.
module z_rack_assembled() {
    translate([0, rack_back_y, rack_z_start + rack_length / 2])
        multmatrix([[0,1,0,0],[0,0,1,0],[1,0,0,0],[0,0,0,1]]) rack_body();
}

// lay it on its side for printing
xrot(-90) rack_body();
