// carriage.scad -- Part 5: Z carriage ("Schlitten")
// Purpose:    slides on the two 8 mm rods with 4x LM8UU, carries the Z servo + gear and the shoulder boom.
// Material:   PETG, 5 walls, 40 %
// Print:      standing upright, bearing axes vertical (as exported, bottom on the bed).
// Interfaces: - 4x LM8UU (rods at x = +-30, y = 20)
//             - gear slot x = -5 ... 5 for z_gear.scad, the z_rack passes through it as well
//             - Z servo (MG996R) on its side, shaft -x, shaft axis at y = 48, z = 30 -> gear meshes the rack
//               4x M4 through holder plate + flange: heads in counterbores on the -x face, nuts on the flange
//               (mount the servo BEFORE the gear, the gear covers the screw heads)
//             - top face: 4x M4x16 to shoulder_boom.scad, nuts dropped into hex pockets in the top face
// Frame:      COLUMN frame (CAD_SPEC 2.1 A), but z = 0 = carriage bottom.  carriage_assembled() adds the lift.
// CHANGED vs spec: the boom mount face (spec: front, y 32..40, z 40..60) would cut the gear (r 33 around y 48 / z 30),
//                  so the boom bolts onto the TOP face.  Servo holder runs to y = 90 (flange holes at y = 84.3).
include <common.scad>

// ---- dimensions ----
body_x         = 45;          // body x = -45 ... 45
body_y0        = 8;           // y = 8 ... 32
body_y1        = 32;
rod_x          = 30;
rod_y          = 20;
rod_clear_d    = 9;           // hole in the middle stop web
bearing_z      = [[0, 28], [32, carriage_h]];   // bores open to bottom and top, web 28 ... 32 in between
gear_slot_w    = 10;          // x = -5 ... 5

// Z servo (MG996R lying on its side, shaft towards -x)
gear_t         = 8;           // must match z_gear.scad
zs_axis        = [48, 30];    // shaft axis (y, z)
zs_bottom_x    = gear_t / 2 + horn_bottom_above_housing + servo_body_h;   // servo bottom (46.8)
zs_flange_x1   = zs_bottom_x - servo_flange_z;                            // flange underside (18.2)
zs_flange_x0   = zs_flange_x1 - servo_flange_t;                           // flange top, rests on the plate (15.35)
zs_plate_x0    = 6;           // holder plate x = 6 ... flange (2 mm air to the gear at x = 4)
zs_y1          = 92;
floor_t        = 5;
floor_x1       = 40;
// The gear slot cuts the body in two halves.  They are tied by a closed frame around the gear:
// left side plate (mirror of the holder plate) + floors on both sides + a cross bar in front of the gear (gear tip y = 81).
left_plate_x   = [-zs_flange_x0, -zs_plate_x0];   // x = -15.35 ... -6
left_floor_x0  = -floor_x1;
cross_y0       = 84;          // cross bar y = 84 ... 92, z = 0 ... cross_t
cross_t        = 8;
access_d       = 9;           // holes in the left plate to reach the Z-servo screws with a screwdriver

// boom bolts (top face)
boom_bolt_x    = 14;
boom_bolt_y    = [14, 26];
boom_nut_z     = 46;          // bolt hole runs down to z = 30 (room for M4x20)

// servo frame -> carriage frame (servo z -> -x, servo x -> +y, servo y -> -z)
module zs_frame() {
    translate([zs_bottom_x, zs_axis[0], zs_axis[1]])
        multmatrix([[0,0,-1,0],[1,0,0,0],[0,-1,0,0],[0,0,0,1]]) children();
}

module carriage_model() {
    plate_depth = zs_flange_x0 - zs_plate_x0;
    difference() {
        union() {
            // main body
            translate([0, (body_y0 + body_y1) / 2, 0])
                cuboid([2 * body_x, body_y1 - body_y0, carriage_h], chamfer = chamfer, anchor = BOTTOM);
            // Z servo holder plate (flange lies on its +x face)
            translate([zs_plate_x0, body_y1 - eps, 0]) cube([plate_depth, zs_y1 - body_y1, carriage_h]);
            // floor under the servo
            translate([zs_plate_x0, body_y1 - eps, 0]) cube([floor_x1 - zs_plate_x0, zs_y1 - body_y1, floor_t]);
            // closed frame around the gear: left plate, left floor, front cross bar
            translate([left_plate_x[0], body_y1 - eps, 0]) cube([left_plate_x[1] - left_plate_x[0], zs_y1 - body_y1, carriage_h]);
            translate([left_floor_x0, body_y1 - eps, 0]) cube([left_plate_x[1] - left_floor_x0, zs_y1 - body_y1, floor_t]);
            translate([left_floor_x0, cross_y0, 0]) cube([floor_x1 - left_floor_x0, zs_y1 - cross_y0, cross_t]);
        }
        // screwdriver access through the left plate, in line with the Z-servo screws
        for (sx = [-1, 1], sz = [-1, 1])
            translate([(left_plate_x[0] + left_plate_x[1]) / 2, zs_axis[0] + servo_center_x + sx * servo_hole_x / 2,
                       zs_axis[1] + sz * servo_hole_y / 2])
                yrot(90) cyl(d = access_d, h = left_plate_x[1] - left_plate_x[0] + 2);
        // LM8UU bores + stop web hole
        for (s = [-1, 1]) translate([s * rod_x, rod_y, 0]) {
            for (b = bearing_z) up(b[0]) lm8uu_seat(b[1] - b[0]);
            cyl(d = rod_clear_d, h = 3 * carriage_h);
        }
        // gear / rack slot, through the body and the frame up to the cross bar
        translate([-gear_slot_w / 2, 0, -1]) cube([gear_slot_w, cross_y0, carriage_h + 2]);
        // Z servo: housing pocket + flange holes through the holder plate
        zs_frame() up(zs_bottom_x - zs_flange_x0) servo_mg996r_pocket(plate_depth);
        // counterbores for the M4 heads on the -x face of the plate
        for (sx = [-1, 1], sz = [-1, 1])
            translate([zs_plate_x0 - eps, zs_axis[0] + servo_center_x + sx * servo_hole_x / 2, zs_axis[1] + sz * servo_hole_y / 2])
                yrot(90) cyl(d = m4_head_d, h = m4_head_h + eps, anchor = BOTTOM);
        // boom bolts: vertical M4 holes, hex nut pockets OPEN AT THE TOP FACE (v2): drop the nuts in from above,
        // the boom pad covers them, the hex stops them turning.  M4x16 (or x20) from the boom top.
        for (s = [-1, 1], y = boom_bolt_y) translate([s * boom_bolt_x, y, 0]) {
            up(boom_nut_z - 16) cyl(d = m4_d, h = carriage_h, anchor = BOTTOM);
            up(carriage_h - m4_nut_h) m4_nut_trap(m4_nut_h + 1);
        }
    }
}

// Z servo dummy in carriage coordinates
module carriage_z_servo_dummy() { zs_frame() servo_mg996r_dummy(); }

module carriage_assembled(z_lift = 0, with_servo = true) {
    up(carriage_z_min + z_lift) {
        color("orange") carriage_model();
        if (with_servo) carriage_z_servo_dummy();
    }
}

// ---- checks ----
echo(str("carriage: Z servo bottom x = ", zs_bottom_x, ", flange x = ", zs_flange_x0, " ... ", zs_flange_x1,
         ", housing y = ", zs_axis[0] - servo_shaft_offset, " ... ", zs_axis[0] - servo_shaft_offset + servo_l));
echo(str("carriage: top at full stroke (column z) = ", carriage_z_min + carriage_h + z_travel, " (upper SK8 at 186)"));

carriage_model();
