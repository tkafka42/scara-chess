// shoulder_boom.scad -- Part 5b: shoulder boom
// Purpose:    carries servo 1 (shoulder) in front of the carriage; shoulder axis at x = 0, y = col_shoulder_y.
// Material:   PETG, 5 walls, 50 %
// Print:      UPSIDE DOWN (plate top on the bed, ribs and pad pointing up), as exported.
// Interfaces: - carriage.scad top face: 4x M4x16 from the top (heads in counterbores), nuts in hex pockets in the carriage top face
//             - servo 1 (MG996R) dropped in from ABOVE, flange rests on the plate, 4x M4 from the top,
//               nuts in hex traps on the underside
//             - shoulder_bridge.scad: 2x M4x16 from BELOW (heads in counterbores), nuts in the bridge foot
//             Assemble servo 1 and the bridge on the boom BEFORE bolting the boom onto the carriage.
// Frame:      COLUMN frame, z = 0 = carriage bottom (like carriage.scad).
// CHANGED vs spec: lies on top of the carriage instead of a front wall (gear in the way), 8 mm plate, flange on top
//                  of the plate (servo weight presses the flange onto the plate), ribs only under the plate.
include <common.scad>

// ---- dimensions ----
boom_w        = 50;            // x = -25 ... 25
boom_y0       = 8;
boom_y1       = col_shoulder_y + 20;   // 145
pad_w         = 44;            // pad under the rear end, sits on the carriage top (z 60 ... 65)
pad_y1        = 32;
rack_slot     = [10, 19];      // x width, y end: the rack (y 5 ... 17) passes through
rod_x         = 30;
rod_y         = 20;
rod_clear_d   = 14;
rib_t         = 5;
rib_z0        = 52;            // ribs under the plate, z 52 ... 65
rib_left_y    = [32, boom_y1 - 5];
rib_right_y   = [93, boom_y1 - 5];     // right side: Z-servo holder is below until y = 92
boom_bolt_x   = 14;            // must match carriage.scad
boom_bolt_y   = [14, 26];
// bridge foot (shoulder_bridge.scad)
bridge_screw_x = 8;
bridge_screw_y = col_shoulder_y - 57;

servo1_bottom_z = boom_top - servo_flange_z;   // 44.4

// servo 1 frame: shaft at (0, S), housing towards the column (servo +x -> column -y)
module servo1_frame() { translate([0, col_shoulder_y, servo1_bottom_z]) zrot(-90) children(); }

module shoulder_boom_model() {
    difference() {
        union() {
            translate([0, (boom_y0 + boom_y1) / 2, boom_z0])
                cuboid([boom_w, boom_y1 - boom_y0, boom_t], chamfer = chamfer, edges = "Z", anchor = BOTTOM);
            translate([0, (boom_y0 + pad_y1) / 2, carriage_h])
                cuboid([pad_w, pad_y1 - boom_y0, boom_z0 - carriage_h + eps], anchor = BOTTOM);
            // ribs under the plate
            translate([-boom_w / 2, rib_left_y[0], rib_z0]) cube([rib_t, rib_left_y[1] - rib_left_y[0], boom_z0 - rib_z0 + eps]);
            translate([boom_w / 2 - rib_t, rib_right_y[0], rib_z0]) cube([rib_t, rib_right_y[1] - rib_right_y[0], boom_z0 - rib_z0 + eps]);
        }
        // rack slot and rod clearance
        translate([-rack_slot[0] / 2, boom_y0 - 1, carriage_h - 1]) cube([rack_slot[0], rack_slot[1] - boom_y0 + 1, 20]);
        for (s = [-1, 1]) translate([s * rod_x, rod_y, 0]) cyl(d = rod_clear_d, h = 300);
        // bolts to the carriage, counterbored from the top
        for (s = [-1, 1], y = boom_bolt_y) translate([s * boom_bolt_x, y, carriage_h]) m4_counterbore(boom_top - carriage_h);
        // servo 1 pocket through the plate + flange holes
        servo1_frame() up(boom_z0 - servo1_bottom_z) servo_mg996r_pocket(boom_t);
        // nut traps for the flange screws, underside
        servo1_frame() for (sx = [-1, 1], sy = [-1, 1])
            translate([servo_center_x + sx * servo_hole_x / 2, sy * servo_hole_y / 2, boom_z0 - servo1_bottom_z - eps])
                zrot(30) m4_nut_trap();   // flats towards the pocket: 0.6 mm wall instead of none
        // bridge foot screws: from below, heads counterbored into the underside
        for (s = [-1, 1]) translate([s * bridge_screw_x, bridge_screw_y, boom_z0]) {
            cyl(d = m4_d, h = 3 * boom_t);
            down(eps) cyl(d = m4_head_d, h = m4_head_h + eps, anchor = BOTTOM);
        }
    }
}

module shoulder_boom_servo_dummy() { servo1_frame() servo_mg996r_dummy(); }

module shoulder_boom_assembled(z_lift = 0, with_servo = true) {
    up(carriage_z_min + z_lift) {
        color("gold") shoulder_boom_model();
        if (with_servo) shoulder_boom_servo_dummy();
    }
}

// print orientation: upside down, plate top on z = 0
module shoulder_boom_print() { up(boom_top) xrot(180) shoulder_boom_model(); }

echo(str("shoulder_boom: plate z (carriage frame) = ", boom_z0, " ... ", boom_top, ", servo 1 housing y = ",
         col_shoulder_y + servo_shaft_offset - servo_l, " ... ", col_shoulder_y + servo_shaft_offset,
         ", servo 1 bottom z = ", servo1_bottom_z));

shoulder_boom_print();
