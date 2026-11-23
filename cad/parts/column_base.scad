// column_base.scad -- Part 9: column base ("Sockel")
// Purpose:    lifts the column wall to col_foot_z (75 = 70 base + 5 corner adapter plate) and ties it to the corner adapter.
// Material:   PETG
// Print:      UPSIDE DOWN (top face on the bed), as exported: the box is open at the bottom, so nothing has to bridge.
//             The open bottom can be filled with ballast (sand bag, coins, steel) before it goes onto the corner adapter.
// Interfaces: - top: wall foot (column_wall.scad) with 4x M4x16 from above (x = +-40, y = -16 / -40),
//               nuts slid into SIDE slots from the outer x faces (6 mm under the top)
//             - bottom: 4x M4x16 from BELOW through the corner adapter, nuts in side slots 6 mm above the bottom
//             - cable hole d15 front to back, low
// Frame:      COLUMN frame, z = 0 = base top = wall foot.  The base is z = -70 ... 0, x = -55 ... 55, y = -48 ... 42
//             (flush with the back of the wall foot, 42 in front of the wall so it does not tip towards the board).
// CHANGED vs spec: open-bottom box (wall 4, top 12, cross ribs 3, solid blocks at the bottom bolts) instead of a
//                  closed box; nuts in side slots instead of pockets that would be unreachable inside a closed box.
include <common.scad>

base_h        = 70;
base_x        = 110;
base_y        = [-48, 42];
top_hole_x    = 40;               // must match column_wall.scad foot_hole_x / foot_hole_y
top_hole_y    = [-16, -40];
bot_hole_x    = 40;               // corner adapter pattern (defined here)
bot_hole_y    = [-30, 28];
nut_depth     = 6;                // nut slot starts 6 below the top / above the bottom
bolt_len_room = 20;               // hole depth from each face
cable_d       = 15;
cable_z       = 14;               // cable hole axis above the bottom

module side_nut_slot(s) {         // nut slides in along x from the outer face at x = s * 55
    m4_nut_trap();
    translate([s * (base_x / 2 + 1 - abs(top_hole_x)) / 2, 0, 0])
        cuboid([base_x / 2 + 1 - abs(top_hole_x), m4_nut_af, m4_nut_h], anchor = BOTTOM);
}

wall_t   = 4;
top_t    = 12;                    // holds the top nut slots (6 ... 9.5 under the top)
rib_t    = 3;
block_w  = 16;                    // solid blocks around the bottom bolts, running out to the side wall

module column_base_model() {      // model frame: z = 0 = bottom
    cy = (base_y[0] + base_y[1]) / 2;
    dy = base_y[1] - base_y[0];
    difference() {
        union() {
            difference() {
                translate([0, cy, 0]) cuboid([base_x, dy, base_h], chamfer = chamfer, anchor = BOTTOM);
                translate([0, cy, -1]) cuboid([base_x - 2 * wall_t, dy - 2 * wall_t, base_h - top_t + 1], anchor = BOTTOM);
            }
            // cross ribs
            translate([0, cy, 0]) cuboid([base_x - 1, rib_t, base_h - 1], anchor = BOTTOM);
            for (s = [-1, 1]) translate([s * 22, cy, 0]) cuboid([rib_t, dy - 1, base_h - 1], anchor = BOTTOM);
            // solid blocks for the bottom bolts (nut slots must not open into the cavity)
            for (s = [-1, 1], y = bot_hole_y)
                translate([s * (bot_hole_x - block_w / 2 + base_x / 2) / 2, y, 0])
                    cuboid([base_x / 2 - bot_hole_x + block_w / 2, block_w, nut_depth + m4_nut_h + 6], anchor = BOTTOM);
        }
        // top bolts (wall foot)
        for (s = [-1, 1], y = top_hole_y) translate([s * top_hole_x, y, 0]) {
            up(base_h - bolt_len_room) cyl(d = m4_d, h = bolt_len_room + 1, anchor = BOTTOM);
            up(base_h - nut_depth - m4_nut_h) side_nut_slot(s);
        }
        // bottom bolts (corner adapter)
        for (s = [-1, 1], y = bot_hole_y) translate([s * bot_hole_x, y, 0]) {
            down(1) cyl(d = m4_d, h = bolt_len_room + 1, anchor = BOTTOM);
            up(nut_depth) side_nut_slot(s);
        }
        // cable hole, front to back
        translate([0, cy, cable_z]) xrot(90) cyl(d = cable_d, h = 200);
    }
}

module column_base_print() { up(base_h) xrot(180) column_base_model(); }

module column_base_assembled() { down(base_h) color("peru") column_base_model(); }

echo(str("column_base: top at column z = 0, bottom at ", -base_h, " -> table height of foot = ", base_h + 5,
         " (col_foot_z = ", col_foot_z, ")"));

column_base_print();
