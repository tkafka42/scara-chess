// link1.scad -- Part 6: arm link 1 (shoulder -> elbow), axis distance 260
// Purpose:    sits on the servo-1 horn, carries servo 2 (elbow) standing on it, shaft up, at the outer end.
// Material:   PETG (stiffer) or PLA.  Hub and cradle 3 walls, 25 %.
// Print:      flat, underside on the bed, as exported.  Put it DIAGONALLY on the bed (fits, see echo).
// Interfaces: - shoulder hub, bottom: horn pocket (round MG996R horn).  Fix the horn with 4x M2x8 self-tapping
//               screws from BELOW through the horn into the hub (drill the horn holes to 2.0 mm first).
//             - shoulder hub, top: M8 nut trap for the bridge bolt (M8x20).  ORDER: horn screws -> put link on the
//               spline -> horn centre screw through the 8.4 hole -> THEN the M8 nut, spacer, bridge bolt.
//             - elbow cradle: servo 2 stands on the base plate, flange on two pillars, 4x M4x45 from below
//               (heads counterbored into the underside), nuts on top of the flange.
// Frame:      local: shoulder axis (0, 0), elbow axis (260, 0), underside z = 0.
// CHANGED vs spec: hub 16 high (spec 12) so the M8 nut trap and the horn screws both fit; flange screws go
//                  through the pillars from below instead of side nut traps (only 4.3 mm wall to the housing).
include <common.scad>

L             = 260;
hub_d         = 32;
web_w         = 20;
web_wall      = 3;
web_x         = [10, 220];
pillar_w      = 10;            // along x
cradle_w      = servo_w + 12;  // base plate width (y)
pillar_y      = servo_w + 6;
cable_slot    = [10, 6];       // y width, z height, through the inner pillar

// servo 2 in link frame: shaft at (L, 0), housing towards the shoulder (servo +x -> link -x), bottom on the web top
servo2_x0     = L - (servo_l - servo_shaft_offset);   // housing inner end
servo2_x1     = L + servo_shaft_offset;               // housing outer end
pillar_in     = [servo2_x0 - servo_pocket_clear - pillar_w, servo2_x0 - servo_pocket_clear];
pillar_out    = [servo2_x1 + servo_pocket_clear, servo2_x1 + servo_pocket_clear + pillar_w];
pillar_h      = servo_flange_z;
servo2_cx     = L - servo_center_x;                   // housing centre
hole_xs       = [servo2_cx - servo_hole_x / 2, servo2_cx + servo_hole_x / 2];

module servo2_frame() { translate([L, 0, link_h]) zrot(180) children(); }

module link1_model() {
    difference() {
        union() {
            cyl(d = hub_d, h = link1_hub_h, anchor = BOTTOM);
            translate([web_x[0], -web_w / 2, 0]) cube([web_x[1] - web_x[0], web_w, link_h]);
            // cradle base and pillars
            translate([pillar_in[0], -cradle_w / 2, 0]) cube([pillar_out[1] - pillar_in[0], cradle_w, link_h]);
            for (p = [pillar_in, pillar_out])
                translate([p[0], -pillar_y / 2, link_h - eps]) cube([pillar_w, pillar_y, pillar_h + eps]);
        }
        // hollow web (closed box)
        translate([web_x[0] + 8, -web_w / 2 + web_wall, web_wall]) cube([web_x[1] - web_x[0] - 16, web_w - 2 * web_wall, link_h - 2 * web_wall]);
        // shoulder hub: horn pocket, centre hole, M8 nut trap, horn pilot holes
        down(eps) cyl(d = horn_d + horn_clearance, h = horn_t + eps, anchor = BOTTOM);
        cyl(d = m8_d, h = 3 * link1_hub_h);
        up(link1_hub_h - m8_nut_h) m8_nut_trap(m8_nut_h + eps);
        for (i = [0 : 3]) zrot(90 * i) right(horn_screw_circle / 2)
            up(horn_t - eps) cyl(d = horn_pilot_d, h = link1_hub_h - m8_nut_h - horn_t - 0.6, anchor = BOTTOM);
        // flange screws: through pillar + base, heads counterbored from below
        for (x = hole_xs, s = [-1, 1]) translate([x, s * servo_hole_y / 2, 0]) {
            cyl(d = servo_hole_d, h = 3 * (link_h + pillar_h));
            down(eps) cyl(d = m4_head_d, h = m4_head_h + eps, anchor = BOTTOM);
        }
        // cable slot through the inner pillar, at the base top
        translate([pillar_in[0] - 1, -cable_slot[0] / 2, link_h]) cube([pillar_w + 2, cable_slot[0], cable_slot[1]]);
    }
}

module link1_servo_dummy() { servo2_frame() servo_mg996r_dummy(); }

// placed in the BOARD frame: shoulder axis at the origin, theta1 from the board x axis
module link1_assembled(theta1 = 90, z_lift = 0, with_servo = true) {
    translate([0, 0, link1_bottom + z_lift]) zrot(theta1) {
        color("deepskyblue") link1_model();
        if (with_servo) link1_servo_dummy();
    }
}

bbox = [pillar_out[1] + hub_d / 2, max(hub_d, cradle_w)];
echo(str("link1: length ", bbox[0], " x width ", bbox[1], " x height ", link_h + pillar_h,
         "; diagonal fit (L+W)/sqrt2 = ", (bbox[0] + bbox[1]) / sqrt(2), " (bed 256)  bbox diagonal = ", norm(bbox), " (<= 355)"));
echo(str("link1: servo-2 housing x = ", servo2_x0, " ... ", servo2_x1, ", pillars ", pillar_in, " ", pillar_out,
         ", flange holes x = ", hole_xs));

link1_model();
