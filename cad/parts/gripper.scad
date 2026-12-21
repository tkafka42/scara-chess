// gripper.scad -- Part 8: 3-FINGER gripper (SG90).  Replaces the 2-finger version (kept in gripper_2finger_old.scad).
// Purpose:    3 fingers at 120 deg close around the piece and centre it.  Umbrella mechanism: each finger swings on
//             a pin; a short lever on the finger ends in a round nose that sits in the ring groove of the central
//             SLIDER.  Slider up = noses up = fingers close.  The SG90 lies under the base plate; a printed ARM on its
//             spline (no horn needed) lifts the slider with a pin that runs in a slot of the slider ear.
// Parts:      part = "base"     PETG  1x  upside down (plate on the bed), as exported
//                    "slider"   PETG  1x  lower flange + core, as exported
//                    "ring"     PETG  1x  upper flange + ear, as exported; pushed onto the core and glued
//                    "finger"   PETG  3x  flat on its side, as exported
//                    "arm"      PETG/PLA 1x  v3 clamp hub, flat, spline bore DOWN on the bed (as exported)
//                    "pad"      TPU 95A 3x flat, V-groove up; glued into the finger recess
//                    "assembly" preview (default)
// Hardware:   4x M3x10 base -> link 2 heat-set inserts (from below)
//             4x pins cut from 1.75 mm filament (3x finger pivots ~16 long, 1x arm pin ~9 long) in 1.9 holes (or printed pins, gripper_pins.scad),
//                ends melted or glued so they cannot walk out
//             SG90: NO M2 needed.  2x M3x10 through the flange tabs into 2.6 pilots in the wall (open the SG90's
//                2.6 tab slots to 3 mm with a drill or file first).  Arm (v3): slide onto the spline, M3x10 from the outer
//                side across the clamp hub, then M2x10 into the centre hole (shorten if it bottoms out).  No glue.
// Assembly:   1. base onto link 2 (4x M3)
//             2. slider onto the centre post; fingers in with the nose on the lower flange; pivot pins in;
//                ring onto the core (noses now captured between flange and ring), glue the ring
//             3. SG90 into the wall window (2 flange screws); arm onto the spline with the arm pin in the ear slot;
//                centre screw.  Set the servo so the arm is level when the fingers are half closed.
// Frame:      local: x along link 2 (+x outward), z = 0 = mount plate underside (= base plate top), z up.
//             Heights in the code are OVER THE BOARD and converted with lz().
// Rule:       everything except the fingers stays >= 85 over the board (echo below).
include <common.scad>

part        = "assembly";
grip_angle  = 4.4;            // finger rotation for the preview, 0 = fully open, + = closing

h0          = grip_mount_bottom - board_h;   // base plate top over the board (108.7)
function lz(bz) = bz - h0;

// ---- fingers (heights over the board) ----
plate_t     = 6;
plate_holes = [30, 20];       // must match link2.scad
finger_ang  = [0, 120, 240];  // finger directions; servo in the gap at 180 (-x)
R_p         = 20.5;           // pivot radius
z_p         = 91;             // pivot height
tip_z       = 15;
grip_zone   = [20, 40];       // pad height range
finger_t    = 4;              // radial
finger_w    = 6;              // tangential (between the lugs)
hub_d       = 7;
lever_l     = 12.5;           // pivot -> nose centre
nose_d      = 3;
lever_t     = 2.6;            // thinner than the nose so the tilted lever never binds at the flange rim
alpha_mid   = 4.4;            // lever is level here (about half closed)
pin_d       = 1.9;            // pin holes; pins printed (gripper_pins.scad), filament was too tight
lug_t       = 3;
lug_gap     = 0.3;
pad_t       = 2.5;
pad_recess  = 1;
pad_v       = 1.2;
neighbor    = square_size - piece_base_max / 2;   // nearest neighbour piece edge from the square centre (25.4)

// ---- slider (slider frame z = 0 = bottom of the lower flange; at alpha_mid that is slider_z0 over the board) ----
core_d      = 11;
post_d      = 6;
post_clear  = 0.4;
groove_h    = nose_d + 0.3;
flange_r    = R_p - lever_l + nose_d / 2 + 2;     // 11.5
flange_t    = 2;
ring_t      = 2;
slider_z0   = z_p - groove_h / 2 - flange_t;
zc          = flange_t + groove_h;                // groove top = ring underside (slider frame)
post_bot    = 85.5;

// ---- servo + arm (SG90 under the plate, shaft along +y, arm swings in the x-z plane) ----
pin_x       = -14.5;          // arm pin / ear slot, outside the ring (r 11.5)
arm_r       = 16;
shaft_x     = pin_x - arm_r;  // -30.5
arm_plane_y = 4;
arm_t       = 4.5;
arm_w       = 6;
z_s         = 96.5;           // shaft height = arm pin height at alpha_mid
spline_bore = 4.9;            // v2: 4.6 printed far too tight (full circle cannot give).  Now 4.9 + crush ribs
spline_rib  = 0.3;            // 8 ribs stick 0.3 into the bore (grip ~4.3); the spline teeth cut into them
spline_gap  = 0.2;
m2_screw_d  = 2.4;
m2_head_d   = 4.6;
m2_head_h   = 1.6;
ear_y       = [arm_plane_y + arm_t / 2 + 0.3, arm_plane_y + arm_t / 2 + 3.3];
ear_x       = [pin_x - 3.5, -10];        // stops before finger 120's lever (x -8.8)
ear_top     = z_s + 3.5 - slider_z0;              // slider frame
ear_slot_l  = 2.5;

arm_back_y   = arm_plane_y - arm_t / 2;
spline_tip_y = arm_back_y + grip_servo_spline_h - spline_gap;
servo_top_y  = spline_tip_y - grip_servo_spline_h - grip_servo_boss_h;   // housing top (shaft side)
servo_bot_y  = servo_top_y - grip_servo_h;
flange_y1    = servo_bot_y + grip_servo_flange_z + grip_servo_flange_t;  // flange face towards the arm
wall_t       = 3;
wall_y       = [flange_y1, flange_y1 + wall_t];
grip_servo_cx = -grip_servo_shaft_offset + grip_servo_l / 2;   // housing centre from the shaft (servo x)

// ---------------------------------------------------------------- helpers
module at_finger(a) { zrot(a) children(); }   // finger frame: +x radial outward, y tangential
// servo frame -> local: servo x -> -x (housing away from the centre), servo y -> z, servo z (bottom -> shaft) -> +y
module sg90_frame() {
    translate([shaft_x, servo_bot_y, lz(z_s)]) multmatrix([[-1,0,0,0],[0,0,1,0],[0,1,0,0],[0,0,0,1]]) children();
}
module sg90_dummy() {
    color("royalblue") {
        translate([grip_servo_cx, 0, 0]) cuboid([grip_servo_l, grip_servo_w, grip_servo_h], anchor = BOTTOM);
        translate([grip_servo_cx, 0, grip_servo_flange_z]) cuboid([grip_servo_flange_l, grip_servo_w, grip_servo_flange_t], anchor = BOTTOM);
        translate([0, 0, grip_servo_h - eps]) cyl(d = grip_servo_boss_d, h = grip_servo_boss_h + eps, anchor = BOTTOM);
        cyl(d = grip_servo_shaft_d, h = grip_servo_h + grip_servo_boss_h + grip_servo_spline_h, anchor = BOTTOM);
    }
}
function nose_dz(alpha) = lever_l * sin(alpha - alpha_mid);   // nose (= slider) height vs. level
function arm_ang(alpha) = asin(nose_dz(alpha) / arm_r);

// ---------------------------------------------------------------- base
wall_x = [shaft_x - (grip_servo_cx + grip_servo_flange_l / 2) - 3, shaft_x - (grip_servo_cx - grip_servo_flange_l / 2) + 2.5];
wall_z0 = lz(z_s) - grip_servo_w / 2 - 2;
module gripper_base_model() {
    difference() {
        union() {
            down(plate_t) linear_extrude(plate_t) hull() {
                circle(r = R_p + hub_d / 2 + 1.5, $fn = 96);
                translate([wall_x[0], wall_y[0] - 3]) square([1, wall_t + 6]);
            }
            // lugs (2 per finger)
            for (a = finger_ang, s = [-1, 1]) at_finger(a)
                translate([R_p - hub_d / 2 - 0.5, s > 0 ? finger_w / 2 + lug_gap : -finger_w / 2 - lug_gap - lug_t, lz(z_p) - hub_d / 2 - 1])
                    cube([hub_d + 1, lug_t, -plate_t - (lz(z_p) - hub_d / 2 - 1) + eps]);
            // centre post
            translate([0, 0, lz(post_bot)]) cyl(d = post_d, h = -lz(post_bot) - plate_t + eps, anchor = BOTTOM, $fn = 48);
            // servo wall
            translate([wall_x[0], wall_y[0], wall_z0]) cube([wall_x[1] - wall_x[0], wall_t, -plate_t - wall_z0 + eps]);
        }
        // M3 to link 2, heads counterbored from below
        for (sx = [-1, 1], sy = [-1, 1]) translate([sx * plate_holes[0] / 2, sy * plate_holes[1] / 2, -plate_t]) {
            cyl(d = m3_d, h = 30, $fn = 24);
            down(eps) cyl(d = m3_head_d, h = m3_head_h, anchor = BOTTOM, $fn = 32);
        }
        // pivot pin holes
        for (a = finger_ang) at_finger(a) translate([R_p, 0, lz(z_p)]) xrot(90) cyl(d = pin_d, h = 40, $fn = 16);
        // servo window + 2 flange screw pilots
        sg90_frame() {
            translate([grip_servo_cx, 0, 0]) cuboid([grip_servo_pocket_l + 0.6, grip_servo_w + 0.6, 2 * grip_servo_h], anchor = BOTTOM);
            for (s = [-1, 1]) translate([grip_servo_cx + s * grip_servo_hole_x / 2, 0, 0])
                cyl(d = 2.6, h = 3 * grip_servo_h, anchor = BOTTOM, $fn = 16);
        }
    }
}

// ---------------------------------------------------------------- slider + ring
module gripper_slider_model() {
    difference() {
        union() {
            cyl(r = flange_r, h = flange_t, anchor = BOTTOM, $fn = 64);
            cyl(d = core_d, h = zc + ring_t, anchor = BOTTOM, $fn = 48);
        }
        down(1) cyl(d = post_d + post_clear, h = 50, anchor = BOTTOM, $fn = 48);
    }
}
// ring frame: z = 0 = ring underside (= groove top)
module gripper_ring_model() {
    difference() {
        union() {
            cyl(r = flange_r, h = ring_t, anchor = BOTTOM, $fn = 64);
            translate([ear_x[0], ear_y[0], 0]) cube([ear_x[1] - ear_x[0], ear_y[1] - ear_y[0], ear_top - zc]);
            // web ear -> ring (v1 ear ended 0.5 short of the ring rim = printed as a loose piece): full-height block
            // standing ON the ring next to the ear, y <= 8.85 keeps it clear of finger 120 (checked: part="ring_check")
            translate([ear_x[1] - 0.1, ear_y[0], 0]) cube([3.6, 2.3, ear_top - zc]);   // x -10 ... -6.5, on the ring
        }
        down(1) cyl(d = core_d + 0.1, h = 50, anchor = BOTTOM, $fn = 48);
        // horizontal slot for the arm pin
        translate([pin_x, (ear_y[0] + ear_y[1]) / 2, z_s - slider_z0 - zc])
            cuboid([ear_slot_l + pin_d, 10, pin_d + 0.1], rounding = pin_d / 2 - 0.01, edges = "Y", $fn = 16);
    }
}

// ---------------------------------------------------------------- finger
// 2D profile in the (radial, z) plane, pivot at the origin, finger at alpha = 0 (fully open, hanging straight)
module finger_2d() {
    nose = [-lever_l * cos(alpha_mid), -lever_l * sin(alpha_mid)];
    difference() {
        union() {
            circle(d = hub_d, $fn = 48);
            translate([-finger_t / 2, tip_z - z_p]) square([finger_t, z_p - tip_z]);
            hull() { circle(d = lever_t, $fn = 24); translate(nose) circle(d = lever_t, $fn = 24); }
            translate(nose) circle(d = nose_d, $fn = 32);
        }
        circle(d = pin_d, $fn = 16);
        translate([-finger_t / 2 - eps, grip_zone[0] - z_p]) square([pad_recess + eps, grip_zone[1] - grip_zone[0]]);
        translate([finger_t / 2, tip_z - z_p]) rotate(45) square(2, center = true);
    }
}
module finger_model() { xrot(90) linear_extrude(finger_w, center = true) finger_2d(); }

// ---------------------------------------------------------------- arm on the SG90 spline
module spline_socket(d) {      // bore from z = 0 with 8 crush ribs left standing + lead-in chamfer
    h = grip_servo_spline_h - spline_gap + 0.1;
    difference() {
        down(eps) cyl(d = d, h = h + eps, anchor = BOTTOM, $fn = 48);
        for (i = [0 : 7]) zrot(i * 45) right(d / 2) cuboid([2 * spline_rib, 0.8, 2 * h], anchor = CENTER);
    }
    down(eps) cyl(d1 = d + 0.8, d2 = d, h = 0.4, anchor = BOTTOM, $fn = 48);
}
// fit test: 4 hubs, bore 4.8 / 4.9 / 5.0 / 5.1, marked with 1 ... 4 notches.  Pick the one that pushes on firmly.
module spline_test_model() {
    for (i = [0 : 3]) translate([i * 13, 0, 0]) difference() {
        cyl(d = 10, h = arm_t, anchor = BOTTOM, $fn = 48);
        spline_socket(4.8 + 0.1 * i);
        cyl(d = m2_screw_d, h = 3 * arm_t, $fn = 24);
        for (k = [0 : i]) zrot(90 + k * 25) right(5) cuboid([1.2, 1, 3 * arm_t]);
    }
}
// v3 (2026-12-04): v2 (press fit + glue on the 3 mm spline) was not good enough.  Now a CLAMP hub:
//   - bore 4.9 over the spline, slotted towards local +y (= down, towards the board), M3x10 from the outer side
//     squeezes it shut (self-taps into the inner jaw)
//   - hub 8 high: the SG90 centre hole takes an M2x10 from the top (5.2 floor -> ~4.8 into the shaft)
clamp_h     = 8;              // hub height (local z, away from the servo)
clamp_bore  = 4.9;
clamp_slot  = 1.2;
clamp_jaw   = 10;             // jaws reach local y 0 ... 10 (lowest point stays >= 85 over the board)
clamp_bolt_y = 7.2;           // clears the arm lever
// v4 (2026-12-05): the real SG90 shaft tip sits 19 mm over the UNDERSIDE of the flange tabs (model had 12.1:
//   boss height was never measured).  The hub therefore sits arm_step further out along the shaft; the lever
//   steps back down to the old plane (pin / ear unchanged) through a web outside the gear boss (r 5.8).
arm_step    = 8.5;            // measured 19 - modelled 12.1 ~ 7; the 8.5 test arm fitted best
arm_reach   = arm_r;          // shaft -> pin; the real arm needed more (test plate 18 / 20 / 22)
arm_web_x   = [7, 11.5];      // web outside the boss
// v5 (2026-12-08): the hub did not come down far enough onto the shaft -> hub_ext lengthens the hub (and bore)
//   towards the servo; lever plane / pin unchanged.  Test plate 2 / 3.5 / 5.
arm_hub_ext  = 0;
arm_test_ext = [2, 3.5, 5];
module gripper_arm_model(step = arm_step, label = "", reach = arm_reach, ext = arm_hub_ext) {   // shaft along z, lever plane z 0..arm_t, hub from z = step - ext
    difference() {
        union() {
            if (ext > 0) up(step - ext) {
                cyl(d = 11, h = ext + eps, anchor = BOTTOM, $fn = 48);
                translate([-6, 0, 0]) cube([12, clamp_jaw, ext + eps]);
            }
            up(step) {
                hull() { cyl(d = 9, h = arm_t, anchor = BOTTOM, $fn = 48); right(arm_web_x[1] - arm_w / 2) cyl(d = arm_w, h = arm_t, anchor = BOTTOM, $fn = 32); }
                cyl(d = 11, h = clamp_h, anchor = BOTTOM, $fn = 48);
                translate([-6, 0, 0]) cube([12, clamp_jaw, clamp_h]);
            }
            translate([arm_web_x[0], -arm_w / 2, 0]) cube([arm_web_x[1] - arm_web_x[0], arm_w, step + arm_t]);
            hull() { right(arm_web_x[0] + arm_w / 2) cyl(d = arm_w, h = arm_t, anchor = BOTTOM, $fn = 32); right(reach) cyl(d = arm_w, h = arm_t, anchor = BOTTOM, $fn = 32); }
        }
        up(step - ext) {
            // spline bore (lead-in chamfer), deeper by ext, + M2 centre screw, head on the top face
            down(eps) cyl(d = clamp_bore, h = ext + grip_servo_spline_h - spline_gap + 0.1 + eps, anchor = BOTTOM, $fn = 48);
            down(eps) cyl(d1 = clamp_bore + 0.8, d2 = clamp_bore, h = 0.4, anchor = BOTTOM, $fn = 48);
            // clamp slot over the full hub length
            translate([-clamp_slot / 2, 0, -1]) cube([clamp_slot, clamp_jaw + 1, ext + clamp_h + 2]);
        }
        up(step) {
            cyl(d = m2_screw_d, h = 3 * clamp_h, $fn = 24);
            // M3x10 across the jaws, head from the outer side (-x), 2.6 pilot in the inner jaw
            translate([0, clamp_bolt_y, clamp_h / 2]) {
                left(eps) yrot(-90) cyl(d = m3_d, h = 10, $fn = 24, anchor = BOTTOM);
                yrot(90) cyl(d = 2.6, h = 10, $fn = 24, anchor = BOTTOM);
                translate([-4, 0, 0]) yrot(-90) cyl(d = 6, h = 5, $fn = 32, anchor = BOTTOM);
            }
        }
        right(reach) cyl(d = pin_d, h = 3 * arm_t, $fn = 16);
        // size label engraved in the lever's servo-side face
        if (label != "") translate([11, 0, -eps]) linear_extrude(0.5)
            mirror([1, 0, 0]) text(label, size = 3, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
    }
}
// print: hub top on the bed (bore at the top), lever needs a little support.  Three step sizes to try.
arm_test_steps = [5.5, 7, 8.5];
module gripper_arm_print(step, label = "", reach = arm_reach, ext = arm_hub_ext) up(step + clamp_h) xrot(180) gripper_arm_model(step, label, reach, ext);
arm_test_reach = [18, 20, 22];
arm_test_reach_pick = 20;     // reach used on the hub-extension test plate

// ---------------------------------------------------------------- TPU pad
pad_size = [pad_t, finger_w, grip_zone[1] - grip_zone[0]];
module gripper_pad_model() {
    difference() {
        cube(pad_size);
        translate([0, 0, -1]) linear_extrude(pad_size[2] + 2)
            polygon([[pad_t + eps, finger_w / 2 - pad_v - eps], [pad_t - pad_v, finger_w / 2], [pad_t + eps, finger_w / 2 + pad_v + eps]]);
    }
}

// ---------------------------------------------------------------- opening / checks
pf = finger_t / 2 - pad_recess + pad_t;   // pad face, inward from the finger centre line
function contact_r(alpha, bz = 30) = R_p - pf * cos(alpha) - (z_p - bz) * sin(alpha);
function solve_d(dia, lo = -10, hi = 30, n = 40) = let(m = (lo + hi) / 2)
    n == 0 ? m : 2 * contact_r(m) > dia ? solve_d(dia, m, hi, n - 1) : solve_d(dia, lo, m, n - 1);
a_15 = solve_d(piece_grip_d_min);
a_25 = solve_d(piece_grip_d_max);
tip_out = R_p + finger_t / 2;
echo(str("gripper3: open = ", 2 * contact_r(0), " mm between the pads (30 over board); finger angle 25 mm = ", a_25,
         ", 15 mm = ", a_15, " deg"));
echo(str("gripper3: slider travel open -> 15 mm = ", nose_dz(a_15) - nose_dz(0), " mm, servo turns ",
         arm_ang(a_15) - arm_ang(0), " deg"));
echo(str("gripper3: open fingers reach ", tip_out, " from the centre, neighbour piece at ", neighbor, tip_out < neighbor ? "  OK" : "  TOO WIDE"));
echo(str("gripper3: lowest non-finger parts over board: slider ", slider_z0 + nose_dz(0), ", post ", post_bot,
         ", servo ", z_s - grip_servo_w / 2, ", wall ", wall_z0 + h0, ", lugs ", z_p - hub_d / 2 - 1, " (need >= 85)"));
echo(str("gripper3: SG90 housing x = ", shaft_x - grip_servo_l + grip_servo_shaft_offset, " ... ", shaft_x + grip_servo_shaft_offset,
         ", wall x = ", wall_x, " (M3 heads at x = -15 +- 3.1)"));

// ---------------------------------------------------------------- placement
module gripper_assembled_local(angle = alpha_mid) {
    dz = nose_dz(angle);
    color("orange") gripper_base_model();
    sg90_frame() sg90_dummy();
    translate([0, 0, lz(slider_z0) + dz]) {
        color("gold") gripper_slider_model();
        color("khaki") up(zc) gripper_ring_model();
    }
    color("gold") translate([shaft_x, arm_back_y, lz(z_s)]) yrot(-arm_ang(angle)) xrot(-90) gripper_arm_model();
    for (a = finger_ang) at_finger(a) translate([R_p, 0, lz(z_p)]) yrot(angle) {
        color("darkorange") finger_model();
        color("black") translate([-finger_t / 2 + pad_recess - pad_t, -finger_w / 2, grip_zone[0] - z_p]) gripper_pad_model();
    }
}

// in the BOARD frame, below link 2 (same arguments as link2_assembled)
module gripper_assembled(theta1 = 90, theta2 = -90, z_lift = 0, angle = alpha_mid) {
    translate([260 * cos(theta1), 260 * sin(theta1), link2_bottom + z_lift]) zrot(theta1 + theta2)
        translate([260, 0, -grip_drop]) gripper_assembled_local(angle);
}

if (part == "assembly") {
    gripper_assembled_local(grip_angle);
    %translate([0, 0, -h0]) cube([square_size, square_size, 0.2], center = true);
    %translate([0, 0, -h0]) cylinder(d = piece_grip_d_max, h = 45, $fn = 48);
}
if (part == "base")   xrot(180) gripper_base_model();
if (part == "slider") gripper_slider_model();
if (part == "ring")   gripper_ring_model();
if (part == "ring_mirrored") mirror([0, 1, 0]) gripper_ring_model();   // tab on the other side (built ring came out mirrored)
if (part == "finger") xrot(90) finger_model();
if (part == "arm")    gripper_arm_print(arm_step);
if (part == "arm_reach") for (i = [0 : 2]) back(i * 16) gripper_arm_print(arm_step, str(arm_test_reach[i]), arm_test_reach[i]);
if (part == "arm_ext") for (i = [0 : 2]) back(i * 18) gripper_arm_print(arm_step, str("+", arm_test_ext[i]), arm_test_reach_pick, arm_test_ext[i]);
if (part == "arm_steps") for (i = [0 : 2]) back(i * 16) gripper_arm_print(arm_test_steps[i], str(arm_test_steps[i]));
// clamp-hub arm against everything else, at open / half / 15 mm closed: must be EMPTY
module placed_arm(angle) { translate([shaft_x, arm_back_y, lz(z_s)]) yrot(-arm_ang(angle)) xrot(-90) gripper_arm_model(); }
if (part == "arm_check") for (angle = [0, alpha_mid, a_15]) intersection() {
    placed_arm(angle);
    union() {
        gripper_base_model();
        sg90_frame() sg90_dummy();
        translate([0, 0, lz(slider_z0) + nose_dz(angle)]) { gripper_slider_model(); up(zc) gripper_ring_model(); }
        for (a = finger_ang) at_finger(a) translate([R_p, 0, lz(z_p)]) yrot(angle) finger_model();
    }
}
if (part == "ring_check") for (angle = [0, alpha_mid, a_15]) intersection() {
    translate([0, 0, lz(slider_z0) + nose_dz(angle) + zc]) gripper_ring_model();
    for (a = finger_ang) at_finger(a) translate([R_p, 0, lz(z_p)]) yrot(angle) finger_model();
}
if (part == "arm_low") for (angle = [0, a_15]) placed_arm(angle);
if (part == "spline_test") spline_test_model();
if (part == "pad")    for (y = [0, 10, 20]) back(y) yrot(-90) gripper_pad_model();
