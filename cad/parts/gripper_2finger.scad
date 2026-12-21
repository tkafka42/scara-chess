include <common.scad>
include <BOSL2/gears.scad>

part      = "assembly";
opening   = 18;

h0        = grip_mount_bottom - board_h;
function lz(bz) = bz - h0;

mod_g     = 1;
teeth_g   = 14;
pitch_r   = mod_g * teeth_g / 2;
gear_t    = 6;
backing   = 4;
rack_teeth = 6;

ys        = -27;
pitch_a   = ys + pitch_r;
pitch_b   = ys - pitch_r;
root_off  = 1.25 * mod_g;
back_off  = root_off + backing;

a_open    = 18;
a_closed  = 8;
v_half    = 60;
pad_w     = 24;
pad_z     = [15, 42];
col_t     = 10;
col_w     = 12;
wing_back = 3;
v_depth   = (pad_w / 2) / tan(v_half);

skin      = 1.7;
tpu_t     = 1.5;
tpu_cap   = 1.2;
tpu_fit   = 0.1;
pocket_z  = [lz(100.7), -skin];
rack_z    = [pocket_z[0] + 0.05, pocket_z[0] + 0.05 + gear_t];
gear_dz   = 0;
gear_nom  = [pocket_z[0] + 0.15, pocket_z[0] + 0.15 + gear_t];
gear_z    = gear_nom + [gear_dz, gear_dz];
cover_t   = 2;
tab_drop  = 0.5;
arm_t     = 8;
tab_len   = 6;
clear     = 0.25;
finger_pilot = 1.6;
rack_cap  = 0.6;
head_d    = 4.4;
under_head = 4;          // v2: 3 -> 4, fingers cracked when the M2 was overtightened
boss_wall  = 2.2;        // v2: 1.2 -> 2.2 wall round the screw head pocket

base_x    = 30;
base_y    = [-42.5, 16];
pocket_x  = a_open + tab_len + 0.5;
teeth_len = rack_teeth * PI * mod_g;
teeth_end = 4;

spline_len  = grip_servo_spline_h - 0.1;
tip_ref     = 20.6;
tip_z       = gear_nom[1] - 2.9;
flange_under = tip_z + tip_ref;
flange_top  = flange_under - grip_servo_flange_t;
housing_top = flange_under - (grip_servo_h - grip_servo_flange_z);
deck_t      = 3;
servo_cx    = -(grip_servo_l / 2 - grip_servo_shaft_offset);
deck_x      = [servo_cx - grip_servo_flange_l / 2 - 1.5, servo_cx + grip_servo_flange_l / 2 + 1.5];
leg_t       = 3;
leg_y       = [ys - grip_servo_w / 2 - 1 - leg_t, ys + grip_servo_w / 2 + 1];
cover_y1  = -13.4;
cover_screws = [[-base_x + 2.5, base_y[0] + 2.2], [base_x - 2.5, base_y[0] + 2.2],
                [-base_x + 2.5, cover_y1 - 2.5], [base_x - 2.5, cover_y1 - 2.5]];

function rack_x(a) = [a - teeth_end - teeth_len, a + tab_len];

module rack_teeth_2d_body() {
    xrot(90) rack(mod = mod_g, teeth = rack_teeth, thickness = gear_t, backing = backing, anchor = CENTER);
}

module rack_a_model(a) {
    difference() {
        union() {
            translate([0, pitch_a, rack_z[0] + gear_t / 2]) {
                translate([a - teeth_end - teeth_len / 2, 0, 0]) rack_teeth_2d_body();
                translate([a - teeth_end - 0.01, root_off, -gear_t / 2]) cube([teeth_end + tab_len + 0.01, backing, gear_t]);
            }
            translate([a, pitch_a + root_off, rack_z[0] - cover_t - tab_drop]) cube([tab_len, backing, cover_t + tab_drop + 0.01]);
        }
        for (dx = [1.5, tab_len - 1.5]) translate([a + dx, pitch_a + root_off + backing / 2, rack_z[0] - cover_t - tab_drop - 1])
            cyl(d = finger_pilot, h = cover_t + tab_drop + 1 + gear_t - rack_cap, anchor = BOTTOM, $fn = 16);
    }
}
module rack_b_model(a) { zrot(180) translate([0, -2 * ys, 0]) rack_a_model(a); }

tab_tip    = grip_servo_ds_total_h - grip_servo_ds_tab_z - grip_servo_flange_t;
real_tip_z = flange_top - tab_tip;
hub_ext   = real_tip_z + spline_len - gear_nom[1];
hub_d     = 9;
spline_pilot = 4.5;
spline_drill = 4.8;
module gear_model(ext = hub_ext, label = "") {
    H = gear_t + ext;
    difference() {
        union() {
            spur_gear(mod = mod_g, teeth = teeth_g, thickness = gear_t, shaft_diam = 0, profile_shift = 0, anchor = BOTTOM);
            if (ext > 0) up(gear_t - 0.01) cyl(d = hub_d, h = ext + 0.01, anchor = BOTTOM, $fn = 48);
        }
        up(H - spline_len) cyl(d = spline_pilot, h = spline_len + 1, anchor = BOTTOM, $fn = 48);
        up(H - 0.6) cyl(d1 = spline_pilot, d2 = grip_servo_shaft_d + 0.6, h = 0.61, anchor = BOTTOM, $fn = 48);
        cyl(d = 2.4, h = 3 * H, $fn = 24);
        down(0.01) cyl(d = 4.6, h = max(1.7, H - spline_len - 3.1), anchor = BOTTOM, $fn = 32);
        if (label != "") translate([4, 0, -0.01]) linear_extrude(0.5) mirror([1, 0, 0])
            text(label, size = 2.6, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
    }
}
module gear_placed() { translate([0, ys, gear_z[0]]) gear_model(); }

module pad_2d(a) {
    polygon([[a - v_depth, pad_w / 2], [a, 0], [a - v_depth, -pad_w / 2],
             [a + wing_back, -pad_w / 2], [a + wing_back, -pad_w / 2 + 3], [a + col_t, -col_w / 2],
             [a + col_t, col_w / 2], [a + wing_back, pad_w / 2 - 3], [a + wing_back, pad_w / 2]]);
}

rib_h     = 1.6;
rib_pitch = 2.6;
rib_base  = 1.4;
rib_trim  = 1.8;
module rib_band_2d(a, side, d) {
    p1 = [a - v_depth, side * pad_w / 2];
    p2 = [a, 0];
    u = (p2 - p1) / norm(p2 - p1);
    n = [-abs(u[1]), side * -u[0] * sign(u[1]) * -side];
    q1 = p1 + u * rib_trim;
    polygon([q1 - n * 0.3, p2 - n * 0.3, p2 + n * d, q1 + n * d]);
}
module rib_slice(a, side, z, d) { translate([0, 0, z]) linear_extrude(0.01) rib_band_2d(a, side, d); }
module tpu_ribs(a) {
    z0 = lz(pad_z[0]) - tpu_cap + 1;
    z1 = lz(pad_z[1]) - 0.3 - 1;
    for (side = [-1, 1], z = [z0 : rib_pitch : z1 - rib_base]) hull() {
        rib_slice(a, side, z, 0.01);
        rib_slice(a, side, z + rib_base / 2, rib_h);
        rib_slice(a, side, z + rib_base, 0.01);
    }
}
// v3 grip (2026-12-15): thin flexible fins instead of the stiff triangle ribs.
//   - each fin leans UP by fin_tilt: a piece sliding down drags the tips down -> fins stand up and dig in (barb)
//   - tapered: fin_t_root at the skin (strong), fin_t_tip at the edge (soft, conforms)
//   - cut into short segments (seg_l) by slits; a round piece touches each V face along one vertical strip, so
//     short segments bend on their own and hug the curve.  Slits staggered row to row (brick) = never a gap line.
//   - same 1.6 protrusion as v1 (king clearance unchanged); 45 deg underside prints without support in TPU.
fin_h      = 1.6;
fin_t_root = 1.2;
fin_t_tip  = 0.8;
fin_pitch  = 1.9;
fin_tilt   = 45;
seg_l      = 3.0;
slit_w     = 0.7;
module face_frame(a, side) {   // children in face coords: x along the face (from the outer end), y outward normal
    p1 = [a - v_depth, side * pad_w / 2];
    p2 = [a, 0];
    u = (p2 - p1) / norm(p2 - p1);
    n = [-abs(u[1]), side * -u[0] * sign(u[1]) * -side];
    q1 = p1 + u * rib_trim;
    multmatrix([[u[0], n[0], 0, q1[0]], [u[1], n[1], 0, q1[1]], [0, 0, 1, 0], [0, 0, 0, 1]]) children();
}
face_len = norm([v_depth, pad_w / 2]) - rib_trim;
module tpu_fins(a) {
    rise = fin_h * tan(fin_tilt);
    z0 = lz(pad_z[0]) - tpu_cap + 0.6;
    z1 = lz(pad_z[1]) - 0.3 - rise - fin_t_root;
    zs = [z0 : fin_pitch : z1];
    for (side = [-1, 1], k = [0 : len([for (z = zs) z]) - 1]) let(z = z0 + k * fin_pitch) face_frame(a, side) difference() {
        hull() {
            translate([0, -0.3, z]) cube([face_len, 0.31, fin_t_root]);
            translate([0, fin_h - 0.01, z + rise + (fin_t_root - fin_t_tip) / 2]) cube([face_len, 0.01, fin_t_tip]);
        }
        for (x = [(k % 2) * seg_l / 2 + seg_l : seg_l : face_len - 1])
            translate([x - slit_w / 2, 0.05, z - 0.1]) cube([slit_w, fin_h + 1, rise + fin_t_root + 0.2]);
    }
}
module tpu_pad_model(a) {
    difference() {
        union() {
            translate([0, 0, lz(pad_z[0]) - tpu_cap]) linear_extrude(pad_z[1] - pad_z[0] + tpu_cap - 0.3) pad_2d(a);
            tpu_fins(a);
        }
        translate([0, 0, lz(pad_z[0])]) linear_extrude(pad_z[1] - pad_z[0] + 1) offset(delta = -tpu_t + tpu_fit) pad_2d(a);
    }
}
module tpu_pads(a) { tpu_pad_model(a); mirror([1, 0, 0]) tpu_pad_model(a); }

module finger_a_model(a) {
    arm_top = rack_z[0] - cover_t - tab_drop;
    y0 = pitch_a + root_off - 0.5;
    difference() {
        union() {
            translate([a, y0, arm_top - arm_t]) cube([col_t, col_w / 2 - y0, arm_t]);
            translate([a, -col_w / 2, lz(pad_z[1]) - 0.01]) cube([col_t, col_w, arm_top - lz(pad_z[1])]);
            translate([0, pitch_a + root_off + backing / 2, arm_top - arm_t]) hull() for (dx = [1.5, tab_len - 1.5])
                translate([a + dx, 0, 0]) cyl(d = head_d + 2 * boss_wall, h = arm_t, anchor = BOTTOM, $fn = 32);
            translate([0, 0, lz(pad_z[0])]) linear_extrude(pad_z[1] - pad_z[0]) offset(delta = -tpu_t) pad_2d(a);
        }
        for (dx = [1.5, tab_len - 1.5]) translate([a + dx, pitch_a + root_off + backing / 2, arm_top - arm_t - 1])
            cyl(d = 2.4, h = arm_t + 2, anchor = BOTTOM, $fn = 16);
        translate([0, pitch_a + root_off + backing / 2, arm_top - arm_t - 0.01]) hull() for (dx = [1.5, tab_len - 1.5])
            translate([a + dx, 0, 0]) cyl(d = head_d, h = arm_t - under_head + 0.01, anchor = BOTTOM, $fn = 24);
    }
}
module finger_b_model(a) {
    arm_top = rack_z[0] - cover_t - tab_drop;
    y0 = pitch_b - root_off - backing - 0.5;
    mirror([1, 0, 0]) difference() {
        union() {
            translate([a, y0, arm_top - arm_t]) cube([col_t, col_w / 2 - y0, arm_t]);
            translate([a, -col_w / 2, lz(pad_z[1]) - 0.01]) cube([col_t, col_w, arm_top - lz(pad_z[1])]);
            translate([0, pitch_b - root_off - backing / 2, arm_top - arm_t]) hull() for (dx = [1.5, tab_len - 1.5])
                translate([a + dx, 0, 0]) cyl(d = head_d + 2 * boss_wall, h = arm_t, anchor = BOTTOM, $fn = 32);
            translate([0, 0, lz(pad_z[0])]) linear_extrude(pad_z[1] - pad_z[0]) offset(delta = -tpu_t) pad_2d(a);
        }
        for (dx = [1.5, tab_len - 1.5]) translate([a + dx, pitch_b - root_off - backing / 2, arm_top - arm_t - 1])
            cyl(d = 2.4, h = arm_t + 2, anchor = BOTTOM, $fn = 16);
        translate([0, pitch_b - root_off - backing / 2, arm_top - arm_t - 0.01]) hull() for (dx = [1.5, tab_len - 1.5])
            translate([a + dx, 0, 0]) cyl(d = head_d, h = arm_t - under_head + 0.01, anchor = BOTTOM, $fn = 24);
    }
}

module sg90_placed() {
    color("royalblue") translate([0, ys, 0]) {
        translate([servo_cx, 0, housing_top]) cuboid([grip_servo_l, grip_servo_w, grip_servo_h], anchor = BOTTOM);
        translate([servo_cx, 0, flange_top]) cuboid([grip_servo_flange_l, grip_servo_w, grip_servo_flange_t], anchor = BOTTOM);
        translate([0, 0, real_tip_z]) cyl(d = grip_servo_shaft_d, h = housing_top - real_tip_z, anchor = BOTTOM);
        translate([0, 0, housing_top - grip_servo_boss_h]) cyl(d = grip_servo_boss_d, h = grip_servo_boss_h, anchor = BOTTOM);
    }
}

module base_model() {
    difference() {
        union() {
            translate([-base_x, base_y[0], pocket_z[0]]) cube([2 * base_x, base_y[1] - base_y[0], -pocket_z[0]]);
            for (y = leg_y) translate([deck_x[0], y, -0.01]) cube([deck_x[1] - deck_x[0], leg_t, flange_top - deck_t + 0.02]);
            translate([deck_x[0], leg_y[0], flange_top - deck_t]) cube([deck_x[1] - deck_x[0], leg_y[1] + leg_t - leg_y[0], deck_t]);
        }
        translate([-pocket_x - clear, pitch_a - mod_g - clear, pocket_z[0] - 1]) cube([2 * (pocket_x + clear), back_off + mod_g + 2 * clear, pocket_z[1] - pocket_z[0] + 1]);
        translate([-pocket_x - clear, pitch_b - back_off - clear, pocket_z[0] - 1]) cube([2 * (pocket_x + clear), back_off + mod_g + 2 * clear, pocket_z[1] - pocket_z[0] + 1]);
        translate([0, ys, pocket_z[0] - 1]) cyl(r = pitch_r + mod_g + 0.6, h = -pocket_z[0] + 1, anchor = BOTTOM, $fn = 64);
        translate([0, ys, pocket_z[1] - 1]) cyl(d = grip_servo_boss_d + 1, h = 30, anchor = BOTTOM, $fn = 48);
        translate([servo_cx, ys, flange_top - deck_t - 1]) cuboid([grip_servo_pocket_l + 0.6, grip_servo_w + 0.6, deck_t + 2], anchor = BOTTOM);
        for (s = [-1, 1]) translate([servo_cx + s * grip_servo_hole_x / 2, ys, flange_top - deck_t - 1])
            cyl(d = 1.8, h = deck_t + 2, anchor = BOTTOM, $fn = 16);
        for (sx = [-1, 1], sy = [-1, 1]) translate([sx * plate_holes[0] / 2, sy * plate_holes[1] / 2, pocket_z[0] - 1]) {
            cyl(d = m3_d, h = 30, anchor = BOTTOM, $fn = 24);
            cyl(d = m3_head_d, h = m3_head_h + 1, anchor = BOTTOM, $fn = 32);
        }
        for (p = cover_screws) translate([p[0], p[1], pocket_z[0] - 1]) cyl(d = 2.6, h = 7, anchor = BOTTOM, $fn = 16);
    }
}

// cover v2 (2026-12-17): looser, the tabs bound in the slots and the fingers did not close fully.
//   slots 0.6 per side (was 0.3), 1.5 longer at each end (the finger tips now touch before the slot ends),
//   gear hole +1.0 (was +0.6).
slot_clr   = 0.6;
slot_extra = 1.5;
module cover_model() {
    difference() {
        translate([-base_x, base_y[0], pocket_z[0] - cover_t]) cube([2 * base_x, cover_y1 - base_y[0], cover_t]);
        translate([a_closed - slot_extra, pitch_a + root_off - slot_clr, pocket_z[0] - cover_t - 1]) cube([a_open - a_closed + tab_len + 2 * slot_extra, backing + 2 * slot_clr, cover_t + 2]);
        translate([-(a_open + tab_len + slot_extra), pitch_b - back_off - slot_clr, pocket_z[0] - cover_t - 1]) cube([a_open - a_closed + tab_len + 2 * slot_extra, backing + 2 * slot_clr, cover_t + 2]);
        translate([0, ys, pocket_z[0] - cover_t - 1]) cyl(r = pitch_r + mod_g + 1.0, h = cover_t + 2, anchor = BOTTOM, $fn = 64);
        for (p = cover_screws) translate([p[0], p[1], pocket_z[0] - cover_t - 1]) {
            cyl(d = 3.4, h = cover_t + 2, anchor = BOTTOM, $fn = 24);
            cyl(d = 6.2, h = 0.6 + 1, anchor = BOTTOM, $fn = 32);
        }
    }
}

plate_holes = [30, 20];

c0_teeth   = a_closed - teeth_end - teeth_len / 2;
k_tooth    = round(-c0_teeth / (PI * mod_g) - 0.5);
x_tooth    = c0_teeth + (k_tooth + 0.5) * PI * mod_g;
gear_phase = -x_tooth / pitch_r * 180 / PI;
function gear_angle(a) = (a - a_closed) / pitch_r * 180 / PI - gear_phase;

module mechanism(a, with_servo = true) {
    color("orange") base_model();
    color("tan") cover_model();
    color("gold") rack_a_model(a);
    color("gold") rack_b_model(a);
    color("silver") translate([0, ys, gear_z[0]]) zrot(-gear_angle(a)) gear_model();
    color("darkorange") finger_a_model(a);
    color("darkorange") finger_b_model(a);
    color("dimgray") tpu_pads(a);
    if (with_servo) sg90_placed();
}

stroke_deg = (a_open - a_closed) / pitch_r * 180 / PI;
echo(str("gripper2: open apex ", a_open, " closed apex ", a_closed, " stroke per finger ", a_open - a_closed,
         " mm, gear turns ", stroke_deg, " deg"));
echo(str("gripper2: V mouth depth ", v_depth, ", king (25) clearance at open ", a_open * sin(v_half) - 12.5,
         " mm, pawn (15) clearance ", a_open * sin(v_half) - 7.5, " mm"));
echo(str("gripper2: finger outer corners at open: ", norm([a_open + wing_back, pad_w / 2]), " / ",
         norm([a_open + col_t, col_w / 2]), " (neighbour piece at ", square_size - piece_base_max / 2, ")"));
echo(str("gripper2: lowest non-finger part over board ", pocket_z[0] - cover_t + h0, " (need >= 85); servo top ",
         housing_top + grip_servo_h + h0, " over board; servo y ", ys - grip_servo_w / 2, " .. ", ys + grip_servo_w / 2,
         " (mount edge -15)"));
echo(str("gripper2: SG90 tip ", tip_ref, " over the flange underside (8.5 test arm); gear may sit ",
         -gear_nom[1] - 0.05, " mm higher (tip ", tip_ref - (-(gear_nom[1]) - 0.05), ") or ", cover_t - 0.15 - 0.1, " mm lower (tip ", tip_ref + cover_t - 0.25,
         "); rack mesh at the extremes ", gear_t - (-(gear_nom[1]) - 0.05 - 0.1), " / ", gear_t - (cover_t - 0.25) - 0.1, " of ", gear_t));
echo(str("gripper2: datasheet tab face -> spline tip ", tab_tip, "; gear still fits for ", tab_tip - 1.75, " ... ", tab_tip + 1.8));
echo(str("gripper2: real spline tip at ", real_tip_z, " local, hub ", hub_ext, " mm, hub top ", gear_nom[1] + hub_ext, ", boss bottom ", housing_top - grip_servo_boss_h));
echo(str("gripper2: spline tip ", tip_z, ", flange top ", flange_top, ", deck top ", flange_top, " local, gear floor under spline ",
         gear_t - spline_len, " mm (M2x6 with the head counterbored)"));

if (part == "assembly") {
    mechanism(opening);
    %translate([0, 0, -h0]) cube([square_size, square_size, 0.2], center = true);
    %translate([0, 0, -h0]) cylinder(d = piece_grip_d_max, h = 45, $fn = 48);
}

if (part == "base")     up(-pocket_z[0]) base_model();
if (part == "cover")    up(-pocket_z[0] + cover_t) cover_model();
if (part == "rack")     xrot(180) down(rack_z[1]) translate([-a_open, -pitch_a, 0]) rack_a_model(a_open);
if (part == "gear")     gear_model(hub_ext, str(round(hub_ext * 10) / 10));
hub_tests = [1, 2, 3, 4, 5, 6];
if (part == "gear_one") gear_model(hub_ext, str(hub_ext));
if (part == "gear_hub_test") for (i = [0 : len(hub_tests) - 1]) translate([(i % 3) * 20, floor(i / 3) * 20, 0]) gear_model(hub_tests[i], str(hub_tests[i]));
if (part == "tpu_pad")  up(tpu_cap - lz(pad_z[0])) translate([-a_open, 0, 0]) tpu_pad_model(a_open);
if (part == "check_tpu_fit") for (a = [a_open]) intersection() { tpu_pad_model(a); finger_a_model(a); }
if (part == "finger_a") yrot(90) translate([-a_open - col_t, 0, 0]) finger_a_model(a_open);
if (part == "finger_b") yrot(-90) translate([a_open + col_t, 0, 0]) finger_b_model(a_open);

module others_for_finger(a) {
    base_model();
    cover_model();
    up(0.01) rack_a_model(a);
    up(0.01) rack_b_model(a);
    translate([0, ys, gear_z[0]]) zrot(-gear_angle(a)) gear_model();
    sg90_placed();
}
if (part == "check_fingers") for (a = [a_closed, (a_open + a_closed) / 2, a_open]) {
    intersection() { finger_a_model(a); others_for_finger(a); }
    intersection() { finger_b_model(a); others_for_finger(a); }
    intersection() { finger_a_model(a); finger_b_model(a); }
    intersection() { tpu_pads(a); others_for_finger(a); }
    intersection() { tpu_pad_model(a); mirror([1, 0, 0]) tpu_pad_model(a); }
}
if (part == "check_racks") for (a = [a_closed, a_open]) {
    intersection() { union() { rack_a_model(a); rack_b_model(a); } union() { base_model(); cover_model(); sg90_placed(); } }
    intersection() { rack_a_model(a); rack_b_model(a); }
}
if (part == "check_gear") intersection() { gear_placed(); union() { base_model(); cover_model(); } }
if (part == "check_servo") intersection() { up(0.01) sg90_placed(); base_model(); }

module screw_at(p, len, d = 2, head = 3.8) {
    translate(p) { cyl(d = d, h = len, anchor = BOTTOM, $fn = 16); down(1.6) cyl(d = head, h = 1.6, anchor = BOTTOM, $fn = 24); }
}
module hot() { color("crimson") children(); }
module flipped() { xrot(180) children(); }
mid_a = (a_open + a_closed) / 2;
module gear_at(a) { translate([0, ys, gear_z[0]]) zrot(-gear_angle(a)) gear_model(); }

if (part == "step1") {
    color("orange") base_model();
    hot() up(30) sg90_placed();
    color("dimgray") for (s = [-1, 1]) translate([servo_cx + s * grip_servo_hole_x / 2, ys, flange_top + 45]) xrot(180) screw_at([0, 0, 0], 8);
}
if (part == "step2") flipped() {
    color("orange") base_model(); color("royalblue") sg90_placed();
    hot() down(18) { rack_a_model(mid_a); rack_b_model(mid_a); }
}
if (part == "step3") flipped() {
    color("orange") base_model(); color("royalblue") sg90_placed();
    color("gold") { rack_a_model(mid_a); rack_b_model(mid_a); }
    hot() down(20) gear_at(mid_a);
    color("dimgray") translate([0, ys, gear_z[0] - 34]) screw_at([0, 0, 0], 6);
}
if (part == "step4") flipped() {
    color("orange") base_model(); color("royalblue") sg90_placed();
    color("gold") { rack_a_model(mid_a); rack_b_model(mid_a); }
    color("silver") gear_at(mid_a);
    hot() down(15) cover_model();
    color("dimgray") for (p = cover_screws) translate([p[0], p[1], pocket_z[0] - cover_t - 30]) screw_at([0, 0, 0], 10, 3, 5.5);
}
if (part == "step5") {
    %translate([-20, -15, 0]) cube([40, 30, 5]);
    hot() down(25) { base_model(); cover_model(); }
    color("royalblue") down(25) sg90_placed();
    color("gold") down(25) { rack_a_model(mid_a); rack_b_model(mid_a); }
    color("dimgray") for (sx = [-1, 1], sy = [-1, 1]) translate([sx * plate_holes[0] / 2, sy * plate_holes[1] / 2, pocket_z[0] - 45]) screw_at([0, 0, 0], 8, 3, 5.5);
}
if (part == "step6") {
    %translate([-20, -15, 0]) cube([40, 30, 5]);
    color("orange") { base_model(); cover_model(); }
    color("royalblue") sg90_placed();
    color("gold") { rack_a_model(mid_a); rack_b_model(mid_a); }
    hot() down(20) { finger_a_model(mid_a); finger_b_model(mid_a); }
    color("dimgray") for (dx = [1.5, tab_len - 1.5]) {
        translate([mid_a + dx, pitch_a + root_off + backing / 2, rack_z[0] - cover_t - tab_drop - arm_t - 45]) screw_at([0, 0, 0], 10);
        translate([-mid_a - dx, pitch_b - root_off - backing / 2, rack_z[0] - cover_t - tab_drop - arm_t - 45]) screw_at([0, 0, 0], 10);
    }
}
if (part == "step7") {
    %translate([-20, -15, 0]) cube([40, 30, 5]);
    mechanism(opening);
    %translate([0, 0, -h0]) cylinder(d = 20, h = 40, $fn = 48);
}
