// upper_link.scad -- Part 6b: braced UPPER LINK over link 1 + tall shoulder TOWER (user idea, 2026-11-18)
// Why:        the arm tilted at the joints (MG996R output play).  A joint resists tilting by the HEIGHT between its
//             two supports.  The old shoulder bridge had ~20 mm (servo bearing -> 608), play x13 at the elbow.
//             Now link 1 + upper link + elbow post + diagonal strut form one rigid frame that pivots in
//             - the servo + 608 #1 at the bottom (link 1, unchanged) and
//             - 608 #2, ~75 mm higher, on a fixed shaft of the tower (upper link)
//             and the upper link's elbow end holds 608 #3 over link 2 (replaces the short elbow_bridge "arm").
//             The STRUT matters: without it the frame is a parallelogram and can still shear (sag) as before.
//
// FIXED parts (replace shoulder_bridge.scad completely, same 2 foot bolts on the boom):
//   "tower"      PETG 1x  foot + post, printed upright (foot on the bed)
//   "lower_arm"  PETG 1x  608 #1 (the existing shoulder bearing), tab bolts to the post front.  Print upside down.
//   "upper_arm"  PETG 1x  fixed shaft (collar + spigot) for 608 #2, tab bolts to the post front.  Print as exported.
// ROTATING parts (move with link 1):
//   "upper_link" PETG 1x  608 #2 at the shoulder, 608 #3 at the elbow, bolts onto the elbow_bridge post.  Upside down,
//                         DIAGONALLY on the bed.
//   "clamp"      PETG 1x  clamps the link-1 web in the middle, 2x M4 across underneath
//   "strut"      PETG 2x  V-truss: upper link tab (x 40 / x 200) -> clamp tab (x 112 / 128), ~28 deg, 2x M4 each
// Hardware:   tower foot 2x M4x16 from below (as before) | each arm 2x M4x20 through the tab into the post, nuts in
//             the post side slots | lower 608: m5_adapter + m5_cap + M5x20 (as before) | upper 608: m5_cap + M5x16..20
//             self-tapping into the upper arm (4.2) | elbow 608: elbow adapter + cap + M5 (as before) | upper link ->
//             elbow post 2x M4x20 | clamp 1x M4x30 across + nut | strut 2x M4x20 + nuts
// Order:      link 1 + adapter -> tower on the boom -> lower arm (608 #1 in, M5 down) -> upper arm -> elbow frame on
//             servo 2 -> clamp on link 1 -> upper link (608 #2 + #3 pressed in) down onto the shoulder spigot AND the
//             elbow adapter -> 2x M4 into the elbow post -> strut -> caps + M5 at both bearings.  Snug, then check that
//             the whole arm still swings freely by hand.
// Frames:     tower parts in the CARRIAGE frame (as shoulder_bridge.scad: column frame, z = 0 = carriage bottom,
//             shoulder axis at x = 0, y = S).  Rotating parts in the LINK-1 frame (shoulder axis at the origin,
//             x along link 1, z = 0 = link-1 underside).  dz converts link-1 z -> carriage z.
include <common.scad>

part = "assembly_local";

S         = col_shoulder_y;
dz        = link1_bottom - col_foot_z - carriage_z_min;   // 87.2
L         = 260;

// ---------------- rotating side (link-1 frame) ----------------
ul_z0     = link2_top - link1_bottom + bridge_gap;     // 68.8, same height as the elbow-bridge post top
ul_t      = bridge_arm_t;                              // 10
ul_z1     = ul_z0 + ul_t;
ul_w      = 18;                                        // bar width
boss_d    = 34;
post_x    = [236, 256];                                // elbow_bridge post (must match elbow_bridge.scad)
post_y    = [19, 33];
post_bolt_x = [241, 251];
post_bolt_y = 26;

// strut points
// V-truss (v2): two steeper struts instead of one flat one (12 deg).  [[upper x, z], [lower x, z]]
struts    = [[[48, 59], [112, 20]], [[200, 59], [128, 20]]];
st_y0     = 15.2;                                      // strut lies at y = st_y0 ... st_y0 + st_t (beside the tabs)
st_t      = 8;
st_h      = 10;
tab_t     = 6;                                         // tabs at y = st_y0 - tab_t ... st_y0

// clamp on the link-1 web (web: y +-10, z 0 ... 12, hollow box)
cl_x      = [104, 136];                               // clamp on the link-1 web (web x 10 ... 220)
cl_leg    = 5;
cl_in     = 10.2;
cl_top    = 4;
cl_bot    = -7;

// ---------------- fixed side (carriage frame) ----------------
tw_w      = 30;                                        // x
foot_y    = [S - 64, S - 40];
foot_t    = 10;
post_yy   = [S - 62, S - 40];                          // tower post (v2: 22 deep, was 16)
la_z      = [link1_hub_top - col_foot_z - carriage_z_min + bridge_gap, 0];   // lower arm z0 (105.2)
la_z0     = la_z[0];
la_z1     = la_z0 + bridge_arm_t;                      // 115.2
ua_z1     = ul_z0 + dz - bridge_gap;                   // 154, upper arm top
ua_t      = 14;                                       // v2: 14 (was 12)
ua_z0     = ua_z1 - ua_t;                              // 142
tower_top = ua_z1 + 20;                              // upper arm tab goes UP (prints flat)
tab_h     = 20;
tab_y     = [S - 40, S - 32];
arm_bolt_x = [-8, 8];
screw_x   = 8;                                         // foot bolts (as shoulder_bridge.scad)
screw_y   = S - 57;
nut_z     = boom_top + 3;

// upper shaft: collar from the upper arm top to the 608 #2 underside, spigot into its bore
sh_col_h  = (ul_z0 + bridge_floor_t + dz) - ua_z1;    // 5 (as printed; if the shoulder binds: sand 0.5 off the collar top)
sh_col_d  = 12;
sh_sp_d   = 7.8;
sh_sp_h   = bearing_608_h - 0.6;
m5_pilot  = 4.2;

// ======================= ROTATING PARTS =======================
module upper_link_model() {
    difference() {
        union() {
            // bar shoulder -> elbow, bosses at both axes
            translate([0, -ul_w / 2, ul_z0]) cube([L, ul_w, ul_t]);
            for (x = [0, L]) translate([x, 0, ul_z0]) cyl(d = boss_d, h = ul_t, anchor = BOTTOM);
            // pad onto the elbow post
            hull() {
                translate([post_x[0], post_y[0] - 4, ul_z0]) cube([post_x[1] - post_x[0], post_y[1] - post_y[0] + 4, ul_t]);
                translate([L - 30, -ul_w / 2, ul_z0]) cube([30, ul_w, ul_t]);
            }
            // strut tab (hangs down at the +y edge)
            for (st = struts) let(u = st[0]) {
                translate([u[0] - 7, ul_w / 2 - eps, ul_z0]) cube([14, st_y0 - ul_w / 2 + eps, ul_t]);
                translate([u[0] - 7, st_y0 - tab_t, u[1] - 7]) cube([14, tab_t, ul_z0 - (u[1] - 7) + eps]);
            }
        }
        // weight pockets from the underside (top skin 3, walls 3)
        translate([30, -ul_w / 2 + 3, ul_z0 - 1]) cube([post_x[0] - 40 - 30, ul_w - 6, ul_t - 3 + 1]);
        // 608 #2 (shoulder) and #3 (elbow): seat from the top, floor 3 with hole 19
        for (x = [0, L]) translate([x, 0, 0]) {
            up(ul_z1 - bearing_608_h) bearing_608_seat();
            up(ul_z0) cyl(d = 19, h = 3 * ul_t);
        }
        // elbow post bolts, heads counterbored on top
        for (x = post_bolt_x) translate([x, post_bolt_y, ul_z0]) {
            cyl(d = m4_d, h = 3 * ul_t);
            up(ul_t - m4_head_h) cyl(d = m4_head_d, h = m4_head_h + 1, anchor = BOTTOM);
        }
        // strut bolt
        for (st = struts) translate([st[0][0], 0, st[0][1]]) xrot(90) cyl(d = m4_d, h = 100);
    }
}

module clamp_model() {
    difference() {
        union() {
            translate([cl_x[0], -(cl_in + cl_leg), 12]) cube([cl_x[1] - cl_x[0], 2 * (cl_in + cl_leg), cl_top]);
            for (s = [-1, 1]) translate([cl_x[0], s > 0 ? cl_in : -(cl_in + cl_leg), cl_bot])
                cube([cl_x[1] - cl_x[0], cl_leg, 12 + cl_top - cl_bot]);
            // strut tab on the +y leg
            translate([cl_x[0], st_y0 - tab_t, 12]) cube([cl_x[1] - cl_x[0], tab_t, struts[0][1][1] + 7 - 12]);
        }
        // clamp bolt across under the web
        for (x = [cl_x[0] + 6, cl_x[1] - 6]) translate([x, 0, cl_bot / 2]) xrot(90) cyl(d = m4_d, h = 100);
        // strut bolt
        for (st = struts) translate([st[1][0], 0, st[1][1]]) xrot(90) cyl(d = m4_d, h = 100);
    }
}

module strut_model(i) {   // in place, y = st_y0 ... st_y0 + st_t
    difference() {
        hull() for (p = struts[i]) translate([p[0], st_y0, p[1]]) xrot(-90) cyl(d = st_h + 4, h = st_t, anchor = BOTTOM);
        for (p = struts[i]) translate([p[0], st_y0, p[1]]) {
            xrot(-90) cyl(d = m4_d, h = 3 * st_t, anchor = CENTER);
            // nut pocket on the outer face
            translate([0, st_t - m4_nut_h, 0]) xrot(-90) m4_nut_trap(m4_nut_h + 1);
        }
    }
}

// ======================= FIXED PARTS (carriage frame) =======================
module tower_model() {
    difference() {
        union() {
            translate([-tw_w / 2, foot_y[0], boom_top]) cube([tw_w, foot_y[1] - foot_y[0], foot_t]);
            translate([-tw_w / 2, post_yy[0], boom_top]) cube([tw_w, post_yy[1] - post_yy[0], tower_top - boom_top]);
        }
        // foot bolts from below, nuts slid in from the sides (as the old bridge)
        for (s = [-1, 1]) translate([s * screw_x, screw_y, boom_top]) {
            cyl(d = m4_d, h = 2 * foot_t + 2);
            up(nut_z - boom_top) m4_nut_trap();
            translate([s * (tw_w / 2 - screw_x + 1) / 2, 0, nut_z - boom_top])
                cuboid([tw_w / 2 - screw_x + 1, m4_nut_af, m4_nut_h], anchor = BOTTOM);
        }
        // arm bolts along y from the front face, nuts in side slots 8 ... 11.5 deep
        for (z = [la_z0 - tab_h / 2, ua_z1 + tab_h / 2], x = arm_bolt_x) {
            translate([x, post_yy[1], z]) xrot(90) cyl(d = m4_d, h = 60, anchor = CENTER);
            translate([x, post_yy[1] - 8 - m4_nut_h / 2, z]) {
                xrot(90) cyl(d = m4_nut_af / cos(30), h = m4_nut_h, $fn = 6, anchor = CENTER);
                translate([sign(x) * (tw_w / 2 - abs(x) + 1) / 2, 0, 0]) cuboid([tw_w / 2 - abs(x) + 1, m4_nut_h, m4_nut_af]);
            }
        }
    }
}

module arm_body(z0, t, bd, tab_up = false) {   // plate from the post front to the axis + tab (down, or up)
    hull() {
        translate([-tw_w / 2, tab_y[0], z0]) cube([tw_w, 10, t]);
        translate([0, S, z0]) cyl(d = bd, h = t, anchor = BOTTOM);
    }
    translate([-tw_w / 2, tab_y[0], tab_up ? z0 + t - eps : z0 - tab_h]) cube([tw_w, tab_y[1] - tab_y[0], tab_h + eps]);
}
module arm_bolts(zb) {
    for (x = arm_bolt_x) translate([x, tab_y[1], zb]) {
        xrot(90) cyl(d = m4_d, h = 3 * (tab_y[1] - tab_y[0]), anchor = CENTER);
        xrot(-90) down(m4_head_h) cyl(d = m4_head_d, h = m4_head_h + 1, anchor = BOTTOM);
    }
}

module lower_arm_model() {
    difference() {
        arm_body(la_z0, bridge_arm_t, boss_d);
        translate([0, S, la_z1 - bearing_608_h]) bearing_608_seat();
        translate([0, S, la_z0]) cyl(d = 19, h = 3 * bridge_arm_t);
        arm_bolts(la_z0 - tab_h / 2);
    }
}

module upper_arm_model() {
    difference() {
        union() {
            arm_body(ua_z0, ua_t, 30, tab_up = true);
            translate([0, S, ua_z1 - eps]) cyl(d = sh_col_d, h = sh_col_h + eps, anchor = BOTTOM);
            translate([0, S, ua_z1 + sh_col_h - eps]) cyl(d = sh_sp_d, h = sh_sp_h + eps, chamfer2 = 0.4, anchor = BOTTOM);
        }
        translate([0, S, ua_z0 + 3]) cyl(d = m5_pilot, h = 100, anchor = BOTTOM);   // blind: 3 mm floor
        arm_bolts(ua_z1 + tab_h / 2);
    }
}

// ======================= placement =======================
module upper_link_rot_local() {     // link-1 frame
    color("orchid") upper_link_model();
    color("plum") clamp_model();
    color("violet") for (i = [0, 1]) strut_model(i);
}
module upper_link_rot_assembled(theta1 = 90, z_lift = 0) {
    translate([0, 0, link1_bottom + z_lift]) zrot(theta1) upper_link_rot_local();
}
module tower_assembled(z_lift = 0) {   // inside column_frame()
    up(carriage_z_min + z_lift) {
        color("tomato") tower_model();
        color("orangered") lower_arm_model();
        color("coral") upper_arm_model();
    }
}

echo(str("upper_link: link-1 z ", ul_z0, "..", ul_z1, " (carriage ", ul_z0 + dz, "), lower arm ", la_z0, "..", la_z1,
         ", upper arm ", ua_z0, "..", ua_z1, ", shaft collar ", sh_col_h, ", strut lengths ",
         [for (st = struts) norm(st[1] - st[0])], " angles ", [for (st = struts) atan2(st[0][1] - st[1][1], abs(st[1][0] - st[0][0]))], ", support height 608#1 -> 608#2 = ", (ul_z0 + dz + 3 + 3.5) - (la_z1 - 3.5)));

// print orientations
if (part == "tower")      down(boom_top) tower_model();
if (part == "lower_arm")  up(la_z1) xrot(180) lower_arm_model();
if (part == "upper_arm")  down(ua_z0) upper_arm_model();   // plate on the bed, tab + shaft up
if (part == "upper_link") up(ul_z1) xrot(180) upper_link_model();
if (part == "clamp")      down(cl_bot) clamp_model();
if (part == "strut")      for (i = [0, 1]) translate([0, i * 25, 0]) xrot(90) translate([0, -st_y0, 0]) strut_model(i);
if (part == "assembly_local") { upper_link_rot_local(); }
