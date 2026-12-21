// common.scad -- shared dimensions, tolerances and helper modules (part 0, no geometry)
// Source of truth: CAD_SPEC.md sections 0 and 1.2.
// Usage: include <common.scad>   (it already includes BOSL2 std.scad + joiners.scad)
//
// Frame conventions of the helper modules
//   * "hole" / "pocket" / "seat" modules are meant to be used inside difference().
//   * Cylindrical helpers are along +z, starting at z = 0 (anchor BOTTOM), unless noted.
//   * Servo modules: origin = OUTPUT SHAFT AXIS, z = 0 = servo bottom, housing length along +x
//     (shaft sits servo_shaft_offset from the -x end of the housing), housing width along y.
include <BOSL2/std.scad>
include <BOSL2/joiners.scad>   // dovetail()

$fn = 64;

// ---------------------------------------------------------------------------
// 0. Measurement list (CAD_SPEC.md section 0)
//    Everything marked "TODO measure" is an ESTIMATE until measured with calipers.
// ---------------------------------------------------------------------------

// MG996R servo -- MEASURED with calipers (scara_chess README, "Measured MG996R")
servo_l            = 40.35;  // housing length (without flange)
servo_w            = 19.75;  // housing width
servo_flange_z     = 28.6;   // bottom -> underside of flange
servo_flange_t     = 2.85;   // flange thickness
servo_flange_l     = 54.35;  // flange total length
servo_hole_x       = 49.5;   // flange hole spacing, lengthwise
servo_hole_y       = 9.7;    // flange hole spacing, crosswise
servo_shaft_offset = 8.6;    // shaft axis -> nearest housing end   CHECK: README says "8.6 from the body edge" (taken as axis -> edge)
servo_body_h       = 39.3;   // bottom -> top of housing (without shaft)
servo_spline_h     = 5.8;    // shaft stub above the housing
servo_shaft_d      = 5.75;   // output shaft diameter

// Round servo horn -- MEASURED
horn_d             = 20.9;   // horn disc diameter
horn_t             = 2.3;    // horn disc thickness
horn_hub_d         = 8.7;    // hub under the disc (sits on the spline)
horn_hub_h         = 3.2;
horn_screw_circle  = 14.3;   // diameter of the screw-hole circle
horn_hole_d        = 1.5;    // holes IN the horn (M2 screws tap into them)
horn_screw_d       = 2.2;    // clearance hole for M2 in printed parts
horn_pilot_d       = 1.6;    // pilot hole for M2 self-tapping screws into printed parts
horn_clearance     = 0.3;    // added to horn_d for the pocket (see 1.2 "Servo-Tasche")
// Horn disc top assumed flush with the spline tip (disc 2.3 + hub 3.2 = 5.5 < spline 5.8).  CHECK on the real servo.
horn_bottom_above_housing = servo_spline_h - horn_t;   // housing top -> underside of the horn disc (3.5)

// SK8 shaft support
sk8_hole_spacing   = 32;     // TODO measure
sk8_hole_d         = 5.5;    // TODO measure
sk8_w              = 42;     // TODO measure
sk8_t              = 14;     // TODO measure
sk8_axis_h         = 20;     // TODO measure  shaft centre above foot

// Gripper servo: SG90 -- MEASURED with calipers 2026-11-11 (replaces the datasheet values)
grip_servo_l            = 23.72;  // housing length, top view (shaft offset is measured from this)
grip_servo_pocket_l     = 24.22;  // side view is 0.5 longer -> pocket uses this + clearance
grip_servo_w            = 11.95;  // housing width
grip_servo_h            = 22.72;  // bottom -> top of housing (without flange tabs)
grip_servo_flange_z     = 17.61;  // bottom -> underside of flange (datasheet said 15.9)
grip_servo_flange_t     = 2.62;
grip_servo_flange_l     = 31.42;
grip_servo_hole_x       = 27.76;  // flange hole spacing (open slots, holes 2.6)
grip_servo_hole_d       = 2;      // pilot for the SG90's self-tapping screws
grip_servo_shaft_offset = 5.8;    // shaft axis -> nearest housing end
grip_servo_boss_d       = 11.6;   // round gear boss around the shaft
grip_servo_boss_h       = 4;      // TODO measure  boss height above the housing top (not in the measurements)
grip_servo_spline_h     = 3.0;    // spline above the gear boss
grip_servo_ds_total_h   = 29;     // datasheet: bottom -> spline tip (31 with the horn on)
grip_servo_ds_tab_z     = 16;     // datasheet: bottom -> underside of the flange tabs
grip_servo_shaft_d      = 4.91;
// SG90 single-arm horn (the one that comes in the bag)
grip_horn_hub_d         = 7;      // TODO measure
grip_horn_hub_h         = 4;      // TODO measure  hub height incl. arm
grip_horn_arm_l         = 15;     // TODO measure  shaft axis -> arm tip
grip_horn_arm_w         = 5;      // TODO measure  arm width at the hub
grip_horn_t             = 1.5;    // TODO measure  arm thickness

// Board and pieces
board_size         = 364.3;  // TODO measure
board_h            = 61.3;   // TODO measure
square_size        = 40.4;   // TODO measure  (spec name `square` would shadow OpenSCAD's square())
board_border       = 20.55;  // TODO measure
king_h             = 69;     // TODO measure
piece_base_max     = 30;     // TODO measure  largest piece foot diameter
piece_grip_d_min   = 15;     // TODO measure  piece diameter at 20..40 mm height (pawn ...)
piece_grip_d_max   = 25;     // TODO measure  (... knight, king) -> where the fingers grip

// Webcam: dimensions and mounting still unknown
cam_w              = undef;  // TODO measure
cam_h              = undef;  // TODO measure
cam_d              = undef;  // TODO measure

led_strip_w        = 10;     // TODO measure

// ---------------------------------------------------------------------------
// 1.2 Tolerances (FDM, Bambu A1, 0.4 mm nozzle)
// ---------------------------------------------------------------------------
m3_d               = 3.3;    // clearance hole
m4_d               = 4.3;
m5_d               = 5.4;
m8_d               = 8.4;

m3_nut_af          = 5.8;    // hex pocket, across flats (nut + 0.3)
m4_nut_af          = 7.3;
m8_nut_af          = 13.3;
m3_nut_h           = 2.7;    // nut height 2.4 + 0.3   (derived from the rule "Mutterhoehe + 0,3")
m4_nut_h           = 3.5;    // nut height 3.2 + 0.3
m8_nut_h           = 6.8;    // nut height 6.5 + 0.3

m3_head_d          = 6.2;    // cylinder head counterbore
m3_head_h          = 3.2;
m4_head_d          = 7.6;
m4_head_h          = 4.2;

lm8uu_d            = 15.1;   // bore; v1 at 15.2 printed LOOSE in PETG (2026-11-12)
lm8uu_rib          = 0.3;    // 6 vertical crush ribs stick this far into the bore -> grip 14.5, they deform on press-in
lm8uu_len          = 24;
lm8uu_chamfer      = 0.5;
bearing_608_d      = 22.2;   // 608ZZ; 22.1 printed too tight in PETG (bridge, 2026-11-13, opening on the bed)
bearing_608_cham   = 0.8;    // lead-in chamfer at the open end (beats elephant foot when the opening is on the bed)
bearing_608_h      = 7;

servo_pocket_clear = 0.3;    // per side, adjust after fit test
servo_hole_d       = m4_d;   // flange holes without rubber grommets
servo_cable_w      = 8;      // cable slot width
servo_cable_h      = 4;      // cable slot height
slide_gap          = 0.3;    // sliding gap between two printed parts
gear_module        = 1;
gear_backlash      = 0.1;
heatset_m3_d       = 4.2;    // heat-set insert M3
heatset_m3_depth   = 5.5;

// ---------------------------------------------------------------------------
// 1.3 Print limits
// ---------------------------------------------------------------------------
bed_size           = 256;    // Bambu A1: 256 x 256 x 256
min_wall           = 2;
load_wall          = 4;
chamfer            = 1;
overhang_limit     = 45;

// Dovetail for split parts.  Spec gives no dimensions -> PROPOSAL, please confirm.
dovetail_w         = 12;     // PROPOSAL  width at the narrow end
dovetail_h         = 6;      // PROPOSAL  height (depth of the joint)

// ---------------------------------------------------------------------------
// 2. Assembly frames (CAD_SPEC section 2).  Column frame: origin = middle of the wall front face
//    at the wall foot; x sideways, y towards the board, z up.
// ---------------------------------------------------------------------------
col_foot_z         = 75;     // wall foot above table
// PROPOSAL (spec: 90).  At 90 the shoulder servo housing (y = 58 ... 99) runs into the Z gear (tip at y = 81)
// and the Z servo (y up to 87).  At 125 it sits at y = 93 ... 134, clear of both.  Only the column moves
// back relative to the shoulder; board position and kinematics are unchanged.
col_shoulder_y     = 125;    // shoulder axis in the column frame (x = 0)
rack_back_y        = 5;      // rack back face
col_pitch_y        = 16;     // rack pitch line
rack_z_start       = 26;     // rack lower end
carriage_z_min     = 16;     // carriage bottom, lowest position
gear_axis_dz       = 30;     // gear axis above carriage bottom
z_travel           = 100;    // carriage stroke
z_roll_sign        = 1;      // gear turn direction when the carriage rises (verified: 0 mm3 overlap at lift 20 and 100)
z_gear_phase       = 3.25;   // deg, gear angle at lift 0 so the teeth fall into the rack gaps (0 mm3 overlap for 3.1 ... 3.4)

// ---------------------------------------------------------------------------
// 3. Height chain (CAD_SPEC "Die Hoehenkette", parts 5b-8).  All heights above the TABLE,
//    carriage at its lowest position.  Computed from the measured servo values, never typed in.
// ---------------------------------------------------------------------------
// CHANGED vs spec: the spec fixes link1_bottom = 151, but then the shoulder boom would have to sit in front of the
// carriage at the height of the Z gear (gear tip reaches 63 above the carriage bottom).  Now the boom lies ON TOP of
// the carriage, above the gear, and link1_bottom follows from it.  grip_drop changes from 55 to 63 to keep the gripper
// mount 85 ... 110 over the board (see grip_drop below).
carriage_h             = 60;     // carriage body height (part 5)
boom_z0                = 65;     // boom plate underside, above carriage bottom (gear tip at 63 -> 2 mm air)
boom_t                 = 8;      // boom plate (spec 6; longer boom now -> 8)
boom_top               = boom_z0 + boom_t;   // 73, servo-1 flange rests here
link_h                 = 12;
link1_hub_h            = 16;     // shoulder hub of link 1 (spec 12): room for the M8 nut trap AND the horn screws
grip_drop              = 63;     // link 2 -> gripper mount (spec 55).  63 puts the mount 108.7 over the board, so the
                                 // SG90 (lying, 12.2 high) fits ABOVE 85 as rule 2.3/1 demands -- only fingers below 85
servo_top_above_flange = servo_body_h - servo_flange_z - servo_flange_t;   // housing above the flange (7.85)
servo_total_h          = servo_body_h + servo_spline_h;                    // bottom -> shaft end
servo_horn_seat        = servo_body_h + horn_bottom_above_housing;         // servo bottom -> horn underside (42.8)
// heights above the TABLE, carriage at its lowest position
shoulder_flange_bottom = col_foot_z + carriage_z_min + boom_top;           // servo 1 flange lies on the boom
shoulder_flange_top    = shoulder_flange_bottom + servo_flange_t;
servo1_bottom          = shoulder_flange_bottom - servo_flange_z;
link1_bottom           = servo1_bottom + servo_horn_seat;                  // link sits on the horn, horn in its pocket
link1_top              = link1_bottom + link_h;
link1_hub_top          = link1_bottom + link1_hub_h;
link2_bottom           = link1_top + servo_horn_seat;                      // servo 2 stands ON link 1
link2_top              = link2_bottom + link_h;
grip_mount_bottom      = link2_bottom - grip_drop;
// 608ZZ bridge over the shoulder (part 5c) and M8 spacer (part 5d)
bridge_gap             = 2;      // air between link-1 hub and bridge arm
bridge_arm_t           = 10;
bridge_floor_t         = bridge_arm_t - bearing_608_h;   // 3 mm shoulder under the bearing
bridge_arm_bottom      = link1_hub_top + bridge_gap;
spacer_h               = bridge_arm_bottom + bridge_floor_t - link1_hub_top;   // bearing underside -> hub top
// Checks: link1_bottom - board_h >= 85 ; 85 <= grip_mount_bottom - board_h <= 110
echo(str("height chain: shoulder_flange_top=", shoulder_flange_top, " link1 ", link1_bottom, "..", link1_top,
         " link2 ", link2_bottom, "..", link2_top, " grip_mount_bottom=", grip_mount_bottom, " spacer_h=", spacer_h));
echo(str("  link1_bottom over board = ", link1_bottom - board_h, " (need >= 85)   grip_mount_bottom over board = ",
         grip_mount_bottom - board_h, " (need 85..110)"));

// ---------------------------------------------------------------------------
// Fasteners
// ---------------------------------------------------------------------------
eps = 0.01;

// Through hole of length h, centred on z = 0 (so it cuts through anything around the origin).
module m3_hole(h = 100) { cyl(d = m3_d, h = h); }
module m4_hole(h = 100) { cyl(d = m4_d, h = h); }
module m8_hole(h = 100) { cyl(d = m8_d, h = h); }

// Hex nut pocket, from z = 0 up by `depth` (default = nut height).  Hex flats are parallel to x.
module m3_nut_trap(depth = m3_nut_h) { cyl(d = m3_nut_af / cos(30), h = depth, $fn = 6, anchor = BOTTOM); }
module m4_nut_trap(depth = m4_nut_h) { cyl(d = m4_nut_af / cos(30), h = depth, $fn = 6, anchor = BOTTOM); }
module m8_nut_trap(depth = m8_nut_h) { cyl(d = m8_nut_af / cos(30), h = depth, $fn = 6, anchor = BOTTOM); }

// Through hole z = 0 .. depth with a cylinder-head counterbore at the TOP (z = depth).
module m3_counterbore(depth) {
    down(eps) cyl(d = m3_d, h = depth + 2 * eps, anchor = BOTTOM);
    up(depth - m3_head_h) cyl(d = m3_head_d, h = m3_head_h + eps, anchor = BOTTOM);
}
module m4_counterbore(depth) {
    down(eps) cyl(d = m4_d, h = depth + 2 * eps, anchor = BOTTOM);
    up(depth - m4_head_h) cyl(d = m4_head_d, h = m4_head_h + eps, anchor = BOTTOM);
}
// NOTE: no m8_counterbore(): the M8 bolt goes from above through the 608ZZ inner ring (head + washer on the
// inner ring) and is held by a nut in link 1 -> only m8_hole() and m8_nut_trap() are needed.

// ---------------------------------------------------------------------------
// Bearings
// ---------------------------------------------------------------------------

// LM8UU bore, z = 0 .. length (overshoots 0.01 at both ends so faces cut cleanly),
// with a 0.5 mm lead-in chamfer at both ends.
// `d` defaults to lm8uu_d; the fit test passes other diameters.
module lm8uu_seat(length = lm8uu_len, d = lm8uu_d, rib = lm8uu_rib) {
    rib_d = 1.6;
    difference() {
        down(eps) cyl(d = d, h = length + 2 * eps, anchor = BOTTOM);
        // crush ribs, start 1.5 in from each end so the bearing enters straight
        if (rib > 0) for (a = [0 : 60 : 359]) zrot(a + 30)
            translate([d / 2 + rib_d / 2 - rib, 0, 1.5]) cyl(d = rib_d, h = length - 3, anchor = BOTTOM, $fn = 16);
    }
    down(eps) cyl(d1 = d + 2 * lm8uu_chamfer + 2 * eps, d2 = d, h = lm8uu_chamfer + eps, anchor = BOTTOM);
    up(length - lm8uu_chamfer)
        cyl(d1 = d, d2 = d + 2 * lm8uu_chamfer + 2 * eps, h = lm8uu_chamfer + eps, anchor = BOTTOM);
}

// 608ZZ seat, z = 0 .. 7.
// `d` defaults to bearing_608_d; the fit test passes other diameters.
module bearing_608_seat(d = bearing_608_d) {   // open end at z = 7 (top) gets the lead-in chamfer
    down(eps) cyl(d = d, h = bearing_608_h + 2 * eps, anchor = BOTTOM);
    up(bearing_608_h - bearing_608_cham)
        cyl(d1 = d, d2 = d + 2 * bearing_608_cham + 2 * eps, h = bearing_608_cham + eps, anchor = BOTTOM);
}

// ---------------------------------------------------------------------------
// Servo MG996R
// ---------------------------------------------------------------------------

// centre of the housing in the servo frame (x)
servo_center_x = -servo_shaft_offset + servo_l / 2;

// Pocket for the housing, z = 0 .. depth (overshoots 0.01 at both ends), plus 4 flange holes (through) and a cable slot.
// Flange holes are symmetric about the housing centre (confirmed); only the shaft is off-centre.
// cable_side:  1 = slot on the +x narrow side (away from the shaft, default),
//             -1 = slot on the shaft-side narrow end.  Real servo still to be checked.
module servo_mg996r_pocket(depth, cable_side = 1) {
    pl = servo_l + 2 * servo_pocket_clear;
    pw = servo_w + 2 * servo_pocket_clear;
    // housing pocket
    translate([servo_center_x, 0, -eps]) cuboid([pl, pw, depth + 2 * eps], anchor = BOTTOM);
    // 4 flange holes, through everything above the pocket
    for (sx = [-1, 1], sy = [-1, 1])
        translate([servo_center_x + sx * servo_hole_x / 2, sy * servo_hole_y / 2, 0])
            cyl(d = servo_hole_d, h = 3 * (depth + servo_flange_t), anchor = BOTTOM);
    // cable slot through the +x narrow wall, at the bottom of the pocket
    translate([servo_center_x + cable_side * pl / 2, 0, -eps])
        cuboid([2 * load_wall, servo_cable_w, servo_cable_h + eps], anchor = BOTTOM);
}

// Grey placeholder servo for the assembly (housing, flange, shaft).
module servo_mg996r_dummy() {
    color("gray") {
        translate([servo_center_x, 0, 0]) cuboid([servo_l, servo_w, servo_body_h], anchor = BOTTOM);
        translate([servo_center_x, 0, servo_flange_z]) difference() {
            cuboid([servo_flange_l, servo_w, servo_flange_t], anchor = BOTTOM);
            for (sx = [-1, 1], sy = [-1, 1])
                translate([sx * servo_hole_x / 2, sy * servo_hole_y / 2, 0])
                    cyl(d = servo_hole_d, h = 3 * servo_flange_t, anchor = CENTER);
        }
        cyl(d = servo_shaft_d, h = servo_total_h, anchor = BOTTOM);
    }
    up(servo_body_h + horn_bottom_above_housing - horn_hub_h) servo_horn_dummy();
}

// Round MG996R horn, from the user's Creo model (Downloads/Servohorn.zip.zip -> servohorn.stp):
// hub 8.7 x 3.2 (z 0 ... 3.2), disc 20.9 x 2.3 on top, 4 holes 1.5 on a 14.3 circle at 0/90/180/270 deg,
// bore 5.75.  Origin = shaft axis, z = 0 = hub underside.  Reference only -- the real horn comes with the servo.
module servo_horn_dummy() {
    color("white") difference() {
        union() {
            cyl(d = horn_hub_d, h = horn_hub_h, anchor = BOTTOM);
            up(horn_hub_h) cyl(d = horn_d, h = horn_t, anchor = BOTTOM);
        }
        cyl(d = servo_shaft_d, h = 3 * (horn_hub_h + horn_t));
        for (i = [0 : 3]) zrot(90 * i) right(horn_screw_circle / 2) cyl(d = horn_hole_d, h = 3 * (horn_hub_h + horn_t));
    }
}

// ---------------------------------------------------------------------------
// Dovetail for split parts (BOSL2 dovetail()), sliding along z, z = 0 .. l.
// ---------------------------------------------------------------------------
module dovetail_male(l) {
    dovetail("male", w = dovetail_w, h = dovetail_h, slide = l, anchor = BOTTOM);
}
module dovetail_female(l) {
    // female gets the sliding gap through BOSL2's $slop
    dovetail("female", w = dovetail_w, h = dovetail_h, slide = l, anchor = BOTTOM, $slop = slide_gap);
}
