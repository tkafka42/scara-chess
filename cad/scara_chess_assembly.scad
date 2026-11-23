// assembly.scad -- everything built so far, in the BOARD frame (origin = shoulder axis at table height).
// Built: z_gear, z_rack, column_wall, carriage, shoulder_boom, shoulder_bridge, spacer_m8, link1, link2,
// gripper (preview, estimated SG90 values).
// corner_adapter = base plate under column + board (board + king drawn 5 mm higher on it).
// Still missing (not shown): capture tray.  Camera post/boom/strut = bought tube (silver) + printed connectors.
// Reference geometry (board, king, servo dummies) is only there to judge positions.
include <parts/common.scad>
use <parts/z_gear.scad>
use <parts/z_rack.scad>
use <parts/column_wall.scad>
use <parts/carriage.scad>
use <parts/shoulder_boom.scad>
use <parts/shoulder_bridge.scad>
use <parts/spacer_m8.scad>
use <parts/link1.scad>
use <parts/link2.scad>
use <parts/gripper.scad>
use <parts/column_base.scad>
use <parts/camera_mount.scad>
use <parts/camera_support.scad>
use <parts/elbow_bridge.scad>
use <parts/upper_link.scad>
use <parts/corner_adapter.scad>

z_lift       = 0;      // carriage stroke, 0 ... 89 usable
target       = "e4";   // "a1", "h1", "a8", "h8", "e4", "park" or "manual"
theta1_man   = 90;     // used when target = "manual"
theta2_man   = -90;
show_board   = true;
show_wall    = true;
show_king    = true;
show_base    = true;   // base plate (corner_adapter.scad)
show_axis    = false;  // red debug marker on the shoulder axis
base_t       = show_base ? 5 : 0;   // board lies on the plate arms + shims
king_file    = 4;      // 0..7 = a..h
king_rank    = 3;      // 0..7 = 1..8
section_cut  = false;  // cut away x > 0 of the column to see the gear mesh
grip_open    = 0;      // 3-finger gripper: 0 = fully open (34 mm), 4.2 = holding 25 mm, 9 = holding 15 mm
check        = "none"; // collision check: "none", "camera", "boom_carriage", "boom_bridge", "gear", "link1_bridge", "arm"

// ---- kinematics (MATH.md, solution theta1 = beta + alpha, theta2 < 0) ----
L = 260;
function square_xy(f, r) = [70.75 + square_size * f, 70.75 + square_size * r];
function ik(p) = let(d = norm(p), phi = 2 * asin(d / (2 * L)), t2 = -(180 - phi), beta = atan2(p[1], p[0]))
                 [beta - t2 / 2, t2];
sq = ["a1", [0, 0], "h1", [7, 0], "a8", [0, 7], "h8", [7, 7], "e4", [4, 3]];
function lookup_sq(n, i = 0) = i >= len(sq) ? undef : sq[i] == n ? sq[i + 1] : lookup_sq(n, i + 2);
angles = target == "park"   ? [-45, 30]
       : target == "manual" ? [theta1_man, theta2_man]
       : ik(square_xy(lookup_sq(target)[0], lookup_sq(target)[1]));
theta1 = angles[0];
theta2 = angles[1];

// ---- frames ----
module column_frame() {
    translate([-col_shoulder_y * cos(45), -col_shoulder_y * sin(45), col_foot_z]) zrot(-45) children();
}

// ---- reference geometry ----
module board_ref() {
    o = 30;
    up(base_t) color("saddlebrown") translate([o, o, 0]) cube([board_size, board_size, board_h - 0.5]);
    for (f = [0:7], r = [0:7])
        color((f + r) % 2 == 0 ? "dimgray" : "burlywood")
            translate([o + board_border + f * square_size, o + board_border + r * square_size, base_t + board_h - 0.5])
                cube([square_size, square_size, 0.5]);
}
module king_ref() {
    translate([70.75 + square_size * king_file, 70.75 + square_size * king_rank, base_t + board_h])
        color("white") cylinder(d = 30, h = king_h, $fn = 48);
}

// ---- assembly ----
module column_parts() {
    z_rack_assembled();
    z_gear_assembled(z_lift, z_gear_phase);
    carriage_assembled(z_lift);
    shoulder_boom_assembled(z_lift);
    tower_assembled(z_lift);                 // replaces shoulder_bridge (upper_link.scad)
    if (show_wall) column_wall_assembled();
    column_base_assembled();
}
// camera: post behind the column base, boom along the diagonal, strut on the side (camera_support.scad)
show_camera = true;
module camera_parts() {
    camera_support_assembled();
    camera_mount_placed() {
        color("lightblue") camera_mount_assembled();
        // webcam dummy (Sandberg Flex, rough size), clipped on the tongue edge, lens down
        color("dimgray") translate([70 + 25, 0, -8 - 18]) cuboid([45, 85, 30], rounding = 8, edges = "Z");
        color("black") translate([70 + 25, 0, -8 - 33]) cyl(d = 14, h = 2);
    }
}
module arm_parts() {
    spacer_m8_assembled(z_lift);
    link1_assembled(theta1, z_lift);
    elbow_bridge_assembled(theta1, z_lift, with_arm = false);
    upper_link_rot_assembled(theta1, z_lift);
    link2_assembled(theta1, theta2, z_lift);
    gripper_assembled(theta1, theta2, z_lift, grip_open);
}

if (check == "none") {
    if (show_board) board_ref();
    if (show_king) king_ref();
    column_frame() {
        if (section_cut) intersection() { column_parts(); translate([-100, -50, -10]) cube([100, 300, 300]); }
        else column_parts();
    }
    arm_parts();
    if (show_camera) camera_parts();
    if (show_base) {
        corner_adapter_assembled();
        // 3 shims under the other board corners (centre 20 mm inside the corner)
        for (c = [[1, 0], [0, 1], [1, 1]])
            color("lightslategray") translate([30 + c[0] * board_size + (c[0] ? -20 : 20),
                                               30 + c[1] * board_size + (c[1] ? -20 : 20), 0]) shim_model();
    }
    if (show_axis) color("red") cylinder(d = 4, h = 150, $fn = 24);   // shoulder axis marker
}
// collision checks: each result must be EMPTY
if (check == "boom_carriage") column_frame() intersection() { carriage_assembled(z_lift); shoulder_boom_assembled(z_lift); }
if (check == "boom_bridge")   column_frame() intersection() { shoulder_boom_assembled(z_lift); shoulder_bridge_assembled(z_lift); }
if (check == "gear") column_frame() intersection() {
    z_gear_assembled(z_lift, z_gear_phase);
    union() { carriage_assembled(z_lift); shoulder_boom_assembled(z_lift); }
}
if (check == "upper") intersection() {      // rotating frame + link 2 against the fixed tower, column, camera
    union() { upper_link_rot_assembled(theta1, z_lift); link1_assembled(theta1, z_lift); link2_assembled(theta1, theta2, z_lift);
              gripper_assembled(theta1, theta2, z_lift, grip_open); }
    union() { column_frame() union() { tower_assembled(z_lift); shoulder_boom_assembled(z_lift); column_wall_assembled(); } }
}
if (check == "upper2") intersection() {     // upper link / clamp / strut against link 2 + gripper + elbow frame
    upper_link_rot_assembled(theta1, z_lift);
    union() { link2_assembled(theta1, theta2, z_lift); gripper_assembled(theta1, theta2, z_lift, grip_open);
              link1_assembled(theta1, z_lift); }
}
if (check == "elbow") intersection() {
    elbow_bridge_assembled(theta1, z_lift);
    union() { link2_assembled(theta1, theta2, z_lift); link1_assembled(theta1, z_lift); }
}
if (check == "camera") intersection() {
    camera_support_assembled();
    union() { column_frame() column_parts(); arm_parts(); }
}
if (check == "link1_bridge") intersection() { link1_assembled(theta1, z_lift); column_frame() shoulder_bridge_assembled(z_lift); }
if (check == "arm") intersection() {
    link2_assembled(theta1, theta2, z_lift);
    union() { link1_assembled(theta1, z_lift); column_frame() union() { shoulder_boom_assembled(z_lift); shoulder_bridge_assembled(z_lift); } }
}

echo(str("target = ", target, "  theta1 = ", theta1, "  theta2 = ", theta2, "  z_lift = ", z_lift));
echo(str("lowest arm part over board, except the fingers: mount plate ", link2_bottom - grip_drop - board_h - base_t,
         ", link1 ", link1_bottom - board_h - base_t, "  (need >= 85)"));
