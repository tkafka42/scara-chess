// elbow_bridge.scad -- Part 7b: 608ZZ bridge over the ELBOW (same idea as shoulder_bridge.scad)
// Purpose:    link 2 sagged: it hung on the servo-2 shaft alone (MG996R output play ~1-2 deg).  A 608ZZ held from link 1
//             above the elbow axis now takes the tilt, the servo only turns.  The frame also clamps the servo-2
//             housing, so the servo cannot rock on its two pillars any more.
// Parts:      part = "frame"   PETG 1x  frame around the servo-2 housing + post, frame on the bed, as exported
//                    "arm"     PETG 1x  arm with the 608ZZ seat, UPSIDE DOWN (bearing opening on the bed), as exported
//                    "adapter" PETG 2x  hub adapter (one spare), as exported
// Hardware:   - frame: the 4 existing servo-2 flange screws (M4x45 from below).  Take the 4 nuts off, lay the frame on
//               the flange, nuts into the hex pockets in the frame top.  M4x45 ends flush with the nut; if your screws
//               are shorter than 45 they will not reach -> M4x50.
//             - arm -> post: 2x M4x20 from the top, nuts slid into the side slots of the post
//             - 608ZZ pressed into the arm from the top
//             - adapter (v2): spigot down into link 2's centre hole (d 8), collar top (OD 12) presses ONLY the bearing
//               inner ring, top spigot fills the bearing bore.  M5 NUT slides into the side slot of the collar (the d19
//               floor hole of the upper link keeps it in).  5.6 clearance hole all through.
//             - M5x16 from the top + m5_cap (from m5_adapter.scad) on the bearing into the nut.  Snug only.
//               (M5x20 pokes ~2 mm out of the spigot bottom into link 2's centre hole -- ok if it clears the horn screw)
// Order:      link 2 on servo 2 (horn screws, centre screw) -> adapter into the hub hole -> frame on the flange (nuts)
//             -> arm onto the post (bearing already in) -> cap + M5.
// LIMIT:      the post stands on the +y side of link 1.  Link 2 works on the other side (theta2 -180 ... +30, park 30).
//             Never drive theta2 above ~ +60 or link 2 hits the post.
// Frame:      LINK-1 frame: shoulder axis at the origin, elbow axis at (260, 0), z = 0 = link-1 underside.
include <common.scad>

part = "assembly";

L          = 260;
// heights in the link-1 frame
flange_top = link_h + servo_flange_z + servo_flange_t;   // 43.45
hub2_top   = link2_top - link1_bottom;                    // 66.8, top of the link-2 hub
arm_z0     = hub2_top + bridge_gap;                       // 68.8
arm_z1     = arm_z0 + bridge_arm_t;                       // 78.8
frame_t    = 6;

// servo 2 housing / flange holes in the link-1 frame (as in link1.scad)
s2_x       = [L - (servo_l - servo_shaft_offset), L + servo_shaft_offset];   // 228.25 ... 268.6
s2_cx      = L - servo_center_x;
hole_xs    = [s2_cx - servo_hole_x / 2, s2_cx + servo_hole_x / 2];
clr        = 0.3;
frame_x    = [s2_x[0] - 10.3, s2_x[1] + 10.3];          // over both pillars
frame_y    = servo_w / 2 + clr + 4;                     // 14.2

// post on the +y side, outside link 2's sweep (link 2 is on the -y side, folded back it stays inside |y| <= 10)
post_x     = [236, 256];
post_y     = [19, 33];
post_bolt_x = [241, 251];
post_bolt_y = 26;
post_nut_z  = arm_z0 - 9;                                // nut slot 9 under the post top

boss_d     = 34;

// ---- frame + post (print: frame on the bed) ----
module elbow_frame_model() {
    difference() {
        union() {
            translate([frame_x[0], -frame_y, flange_top]) cube([frame_x[1] - frame_x[0], 2 * frame_y, frame_t]);
            // ear out to the post
            translate([post_x[0], 0, flange_top]) cube([post_x[1] - post_x[0], post_y[1], frame_t]);
            translate([post_x[0], post_y[0], flange_top]) cube([post_x[1] - post_x[0], post_y[1] - post_y[0], arm_z0 - flange_top]);
        }
        // servo housing
        translate([s2_x[0] - clr, -servo_w / 2 - clr, flange_top - 1]) cube([s2_x[1] - s2_x[0] + 2 * clr, servo_w + 2 * clr, frame_t + 2]);
        // flange screws + nut pockets from the top
        for (x = hole_xs, s = [-1, 1]) translate([x, s * servo_hole_y / 2, flange_top]) {
            cyl(d = m4_d, h = 3 * frame_t);
            up(frame_t - m4_nut_h) m4_nut_trap(m4_nut_h + 1);
        }
        // arm bolts into the post top, nuts slid in from the +y face
        for (x = post_bolt_x) translate([x, post_bolt_y, arm_z0]) {
            cyl(d = m4_d, h = 2 * 16, anchor = CENTER);
            translate([0, 0, post_nut_z - arm_z0]) {
                m4_nut_trap();
                translate([0, (post_y[1] - post_bolt_y + 1) / 2, 0]) cuboid([m4_nut_af, post_y[1] - post_bolt_y + 1, m4_nut_h], anchor = BOTTOM);
            }
        }
    }
}

// ---- arm with the bearing (print: upside down) ----
module elbow_arm_model() {
    difference() {
        hull() {
            translate([post_x[0], post_y[0], arm_z0]) cube([post_x[1] - post_x[0], post_y[1] - post_y[0], bridge_arm_t]);
            translate([L, 0, arm_z0]) cyl(d = boss_d, h = bridge_arm_t, anchor = BOTTOM);
        }
        translate([L, 0, arm_z1 - bearing_608_h]) bearing_608_seat();
        translate([L, 0, arm_z0]) cyl(d = 19, h = 3 * bridge_arm_t);
        for (x = post_bolt_x) translate([x, post_bolt_y, arm_z0]) {
            cyl(d = m4_d, h = 3 * bridge_arm_t);
            up(bridge_arm_t - m4_head_h) cyl(d = m4_head_d, h = m4_head_h + 1, anchor = BOTTOM);
        }
    }
}

// ---- hub adapter: now its own file (elbow_adapter.scad) ----
use <elbow_adapter.scad>
ad_low_h  = 5;                                     // must match elbow_adapter.scad
ad_col_h  = arm_z0 + bridge_floor_t - hub2_top;   // 5

// ---- assembled in the link-1 frame ----
module elbow_bridge_local(with_arm = true) {   // with_arm = false: the upper link (upper_link.scad) replaces the arm
    color("tomato") elbow_frame_model();
    if (with_arm) color("orangered") elbow_arm_model();
    color("white") translate([L, 0, hub2_top - ad_low_h]) elbow_adapter_model();
}
// in the BOARD frame (same placement as link1_assembled)
module elbow_bridge_assembled(theta1 = 90, z_lift = 0, with_arm = true) {
    translate([0, 0, link1_bottom + z_lift]) zrot(theta1) elbow_bridge_local(with_arm);
}

echo(str("elbow_bridge: frame z ", flange_top, "..", flange_top + frame_t, ", link2 hub top ", hub2_top, ", arm ", arm_z0,
         "..", arm_z1, ", adapter collar ", ad_col_h, ", M5 under the cap: ", 1.2 + bearing_608_h + ad_col_h + ad_low_h,
         " deep (M5x16 or x20)"));
echo(str("elbow_bridge: post nearest to the elbow axis r = ", norm([post_x[1] - L, post_y[0]]), " (link 2 hub r 16)"));

if (part == "frame")   elbow_frame_model_print();
if (part == "arm")     up(arm_z1) xrot(180) elbow_arm_model();
if (part == "adapter") for (x = [-8, 8]) right(x) elbow_adapter_model();
if (part == "assembly") elbow_bridge_local();

module elbow_frame_model_print() { down(flange_top) elbow_frame_model(); }
