// corner_adapter.scad -- Part 10: base plate under the whole robot (column base + camera post) AND the board corner
// Why:        with the arm stretched out the robot tipped over (column base footprint too small).  The plate runs
//             under the chess board, so the BOARD'S WEIGHT holds the robot down, and robot + board + camera can
//             never shift against each other (calibration stays valid).
// Parts:      part = "rear"   PLA/PETG 1x  under the column base + camera post foot, 4x M4 into the column base
//                    "front"  PLA/PETG 1x  diagonal web + 2 arms under the board edges + L-fence around the board corner
//                    "splice" PLA/PETG 1x  plate on TOP across the joint rear/front, 6x M3 (nuts in pockets underneath)
//                    "shim"   PLA/PETG 3x  5 mm pads for the other 3 board corners (the corner sits on the arms)
// Hardware:   4x M4x12..16 from BELOW into the column base (nuts in its bottom side slots).  Heads stick out ~1-2 mm
//             under the plate -> put felt / rubber feet (>= 3 mm) under the plate, or use button heads.
//             6x M3x10 + nuts for the splice.
// Note:       plate thickness 5 = what the height chain assumes (col_foot_z = 70 base + 5).  The board now sits 5 mm
//             higher (on the arms + 3 shims): all arm heights over the board drop by 5 (link1 111.9, gripper mount
//             103.7 -- still >= 85).  Z calibration takes care of the rest.
// Board:      fence = L around the board corner at (30, 30), 0.5 clearance.  Board size does not matter here.
// Frame:      BOARD frame (shoulder axis at the origin, board corner at (30, 30), z = 0 = table).
include <common.scad>

part = "assembly";

t        = 5;
c        = sqrt(0.5);
O        = -col_shoulder_y * [c, c];                   // column frame origin (wall front face) in the board frame
function colpt(xc, yc) = O + xc * [c, -c] + yc * [c, c];

// rear plate in the column frame
rear_x   = 62;
rear_y   = [-85, 85];                                   // covers column base (-48 ... 42) and camera post foot (-76)
base_bolts = [[40, -30], [-40, -30], [40, 28], [-40, 28]];   // column_base.scad bot_hole_x / bot_hole_y

// front piece
bc       = 30;                                          // board corner
arm_w    = 40;                                          // 20 outside + 20 inside the board edge
arm_end  = 170;
fence_t  = 6;
fence_h  = 12;
fence_cl = 0.5;

// splice (column frame)
sp_y     = [70, 100];
sp_x     = 50;
sp_t     = 4;
sp_bolts = [for (x = [-40, 0, 40], y = [77, 93]) [x, y]];

module col_place() { translate([O[0], O[1], 0]) zrot(-45) children(); }   // column frame -> board frame

module rear_2d() { col_place() translate([-rear_x, rear_y[0]]) square([2 * rear_x, rear_y[1] - rear_y[0]]); }

module front_2d() {
    a0 = bc - arm_w / 2;
    difference() {
        union() {
            hull() {
                col_place() translate([-rear_x, rear_y[1] - 0.01]) square([2 * rear_x, 0.01]);
                translate([a0, a0]) square([arm_w, arm_w]);
            }
            translate([a0, a0]) square([arm_end - a0, arm_w]);
            translate([a0, a0]) square([arm_w, arm_end - a0]);
        }
        rear_2d();
    }
}

module m3_splice_holes() {
    for (b = sp_bolts) col_place() translate([b[0], b[1], 0]) {
        cyl(d = m3_d, h = 50);
        down(eps) m3_nut_trap(m3_nut_h + eps);               // nut pockets from below
    }
}

module rear_model() {
    difference() {
        linear_extrude(t) rear_2d();
        for (b = base_bolts) col_place() translate([b[0], b[1], 0]) {
            cyl(d = m4_d, h = 50);
            down(eps) cyl(d = m4_head_d + 0.6, h = 2.5 + eps, anchor = BOTTOM);   // shallow head recess
        }
        m3_splice_holes();
    }
}

module front_model() {
    f0 = bc - fence_cl - fence_t;
    difference() {
        union() {
            linear_extrude(t) front_2d();
            // L-fence outside the board corner
            translate([f0, f0, t - eps]) cube([arm_end - f0, fence_t, fence_h + eps]);
            translate([f0, f0, t - eps]) cube([fence_t, arm_end - f0, fence_h + eps]);
        }
        m3_splice_holes();
    }
}

module splice_model() {
    difference() {
        col_place() translate([-sp_x, sp_y[0], 0]) cube([2 * sp_x, sp_y[1] - sp_y[0], sp_t]);
        for (b = sp_bolts) col_place() translate([b[0], b[1], 0]) cyl(d = m3_d, h = 50);
    }
}

// ---- splice v2 (2026-11-20): v1 only reached 15 mm past the joint (rear/front meet at y 85) -> the plate bent there.
// v2 runs 40 mm onto each piece, has 3 ribs ACROSS the joint (a 12 mm high T-section instead of a 4 mm plate), keeps
// the 6 existing M3 + nut holes and adds 6 M3 SELF-TAPPING screws further out (drill 2.5 into the plate, splice = template).
sp2_y    = [46, 124];                                  // column base ends at y 42
sp2_rib_x = [-30, -20, 20, 30];                       // clear of the bolt heads at x 0 and +-40
sp2_rib_t = 5;
sp2_rib_h = 12;                                        // above the splice plate
sp2_tap  = [for (x = [-40, 0, 40], y = [54, 116]) [x, y]];
sp2_tap_d = 3.4;                                       // clearance in the splice; plate: drill 2.5
module splice2_2d() {
    intersection() {
        offset(r = -2) union() { rear_2d(); front_2d(); }
        col_place() translate([-100, sp2_y[0]]) square([200, sp2_y[1] - sp2_y[0]]);
    }
}
module splice2_model() {
    difference() {
        union() {
            linear_extrude(sp_t) splice2_2d();
            // ribs along y (= across the joint), ends chamfered 45 deg, clipped to the splice outline
            intersection() {
                linear_extrude(sp_t + sp2_rib_h) offset(r = -3) splice2_2d();
                for (x = sp2_rib_x) col_place()
                    translate([x, (sp2_y[0] + sp2_y[1]) / 2, 0])
                        cuboid([sp2_rib_t, sp2_y[1] - sp2_y[0], sp_t + sp2_rib_h],
                               chamfer = sp2_rib_h, edges = [TOP + FRONT, TOP + BACK], anchor = BOTTOM);
            }
        }
        for (b = sp_bolts) col_place() translate([b[0], b[1], 0]) {
            cyl(d = m3_d, h = 50);
            up(sp_t) cyl(d = 6.5, h = 50, anchor = BOTTOM);            // head room where a rib crosses
        }
        for (b = sp2_tap) col_place() translate([b[0], b[1], 0]) {
            cyl(d = sp2_tap_d, h = 50);
            up(sp_t) cyl(d = 6.5, h = 50, anchor = BOTTOM);
        }
    }
}

module shim_model() { cuboid([40, 40, t], chamfer = 1, anchor = BOTTOM); }

module corner_adapter_assembled() {
    color("darkslategray") rear_model();
    color("slategray") front_model();
    color("lightslategray") up(t) splice_model();
}

// size checks
echo(str("corner_adapter: rear ", 2 * rear_x, " x ", rear_y[1] - rear_y[0], " (bed 256)"));
fp0 = colpt(-rear_x, rear_y[1]); fp1 = colpt(rear_x, rear_y[1]);
echo(str("corner_adapter: front bbox x ", min(fp0[0], fp1[0], bc - arm_w / 2), " ... ", arm_end, " = ",
         arm_end - min(fp0[0], fp1[0], bc - arm_w / 2), " (bed 256)"));
echo(str("corner_adapter: column base bolts at board ", [for (b = base_bolts) colpt(b[0], b[1])]));

if (part == "rear")   rear_model();
if (part == "front")  front_model();
if (part == "splice") splice_model();
if (part == "splice2") splice2_model();
if (part == "shim")   for (i = [0 : 2]) translate([i * 45, 0, 0]) shim_model();
if (part == "assembly") corner_adapter_assembled();
