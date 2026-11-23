// column_wall.scad -- Part 4: column wall (steel for the whole Z axis)
// Purpose:    carries 4x SK8 (rod ends), the Z rack, and stands on the base (column_base.scad).
//             Must be STIFF: the arm levers on it.
// Material:   PETG, 4 walls, 40 % gyroid
// Print:      STANDING on the foot, with a brim (see column_wall_print). Export = print orientation, z = 0 on the bed.
// Interfaces: - SK8 x4 on the front face (rod axes x = +-30, vertical), nuts from the back
//             - spacer strip + 2x M3 for z_rack.scad (tabs), nuts from the back
//             - foot plate: 4x M4 to column_base.scad (heads from above, counterbored)
// Frame:      COLUMN frame (CAD_SPEC 2.1 A): origin = middle of wall front face at the wall foot,
//             x sideways, y towards the board, z up.  Wall is y = -8 ... 0.
include <common.scad>

// ---- dimensions (CAD_SPEC part 4) ----
wall_w        = 110;      // x
wall_h        = 210;      // z
wall_t        = 8;        // y: -8 ... 0
rib_depth     = 30;       // behind the wall
rib_t         = 5;
rib_x_inner   = 50;       // ribs at x = +-50 ... +-55
foot_depth    = 40;       // plate behind the wall (x 110, y -48 ... -8)
foot_t        = 6;
gusset_size   = 40;
gusset_t      = 5;
gusset_x_in   = 45;       // PROPOSAL: gusset x = +-45 ... +-50 (inboard of the rib, so it does not merge into it)
foot_hole_x   = 40;       // PROPOSAL: M4 hole pattern, base frame still to be defined (part 9)
foot_hole_y   = [-16, -40];
cable_w       = 15;       // cable slot through the wall, bottom centre
cable_h       = 8;

// SK8: shaft axes at x = +-30; blocks z = 0..14 (bottom) and 186..200 (top)
sk8_x         = 30;
sk8_block_h   = 14;
sk8_z         = [sk8_block_h / 2, 200 - sk8_block_h / 2];
sk8_screw_af  = 8.3;      // M5 nut 8 + 0.3
sk8_nut_h     = 4.3;      // M5 nut 4 + 0.3

// Rack spacer strip (Z rack part): x -4..4, y 0..5, z 26..166, tab screws on the rack
rack_length   = 140;      // must match z_rack.scad
rack_teeth    = 35;       // must match z_rack.scad
spacer_w      = 8;
spacer_t      = 5;
spacer_z0     = rack_z_start;                 // 26
spacer_len    = rack_length;                  // 26 ... 166
rack_tab_dz   = (rack_length + rack_teeth * PI * gear_module) / 4;   // tab hole offset from rack centre
rack_mid_z    = spacer_z0 + rack_length / 2;
rack_screw_z  = [rack_mid_z - rack_tab_dz, rack_mid_z + rack_tab_dz];

// ---- helpers ----
// hole along y through the wall, from the back face (y = -wall_t) with a nut trap sunk into the back
module rear_nut_hole(d, af, nut_h) {
    translate([0, -wall_t - 1, 0]) xrot(-90) cyl(d = d, h = wall_t + spacer_t + 2, anchor = BOTTOM);
    translate([0, -wall_t - eps, 0]) xrot(-90) cyl(d = af / cos(30), h = nut_h + eps, $fn = 6, anchor = BOTTOM);
}

module gusset(x0) {   // triangle in the y-z plane, thickness gusset_t along x
    translate([x0, 0, 0]) rotate([90, 0, 90])
        linear_extrude(gusset_t)
            polygon([[-wall_t, foot_t - eps], [-wall_t - gusset_size, foot_t - eps], [-wall_t, foot_t + gusset_size]]);
}

module column_wall_model() {
    difference() {
        union() {
            // front plate
            translate([-wall_w / 2, -wall_t, 0]) cube([wall_w, wall_t, wall_h]);
            // U-profile ribs (outer edges, full height)
            for (s = [-1, 1])
                translate([s > 0 ? rib_x_inner : -rib_x_inner - rib_t, -wall_t - rib_depth, 0])
                    cube([rib_t, rib_depth + eps, wall_h]);
            // foot
            translate([-wall_w / 2, -wall_t - foot_depth, 0]) cube([wall_w, foot_depth + eps, foot_t]);
            // triangle gussets between foot and ribs
            for (s = [-1, 1]) gusset(s > 0 ? gusset_x_in : -gusset_x_in - gusset_t);
            // rack spacer strip
            translate([-spacer_w / 2, -eps, spacer_z0]) cube([spacer_w, spacer_t + eps, spacer_len]);
        }
        // SK8 holes (2 per block, 32 apart) with rear nut traps
        for (s = [-1, 1], z = sk8_z, h = [-1, 1])
            translate([s * sk8_x + h * sk8_hole_spacing / 2, 0, z])
                rear_nut_hole(sk8_hole_d, sk8_screw_af, sk8_nut_h);
        // rack tab screws: M3 through spacer and wall, nuts from the back
        for (z = rack_screw_z)
            translate([0, 0, z]) rear_nut_hole(m3_d, m3_nut_af, m3_nut_h);
        // foot: 4x M4, heads counterbored from above
        for (s = [-1, 1], y = foot_hole_y)
            translate([s * foot_hole_x, y, 0]) m4_counterbore(foot_t);
        // cable slot, bottom centre
        translate([-cable_w / 2, -wall_t - 1, -eps]) cube([cable_w, wall_t + 2, cable_h + eps]);
    }
}

// Print orientation: STANDING (foot down), turned 90 deg so the 110 mm width runs along the A1's bed motion (Y).
// Changed 2026-11-11: "on its back" only touched the bed with the 6 mm foot edge (ribs end 10 mm short of the foot,
// the slicer reported a floating cantilever).  Standing, everything starts at z = 0, gussets are 45 deg, no support.
// Trade-off: the arm's forward lever now pulls ACROSS the layers (weakest direction).  The bending stress is small
// (well under 1 MPa vs. ~20 MPa PETG layer strength), so this is acceptable.  Use a brim (tall part).
module column_wall_print() { zrot(90) column_wall_model(); }

// Placed in the column frame (for assembly.scad)
module column_wall_assembled() { color("steelblue") column_wall_model(); }

// ---- checks ----
echo(str("column_wall: rack screw z = ", rack_screw_z, "  SK8 z = ", sk8_z));
echo(str("column_wall: print bbox should be ", [wall_w, wall_h, wall_t + foot_depth]));

column_wall_print();
