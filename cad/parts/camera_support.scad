// camera_support.scad -- Part 11 (CHANGED): camera post + boom + strut from BOUGHT square stock, printed connectors only
// Purpose:    holds camera_mount.scad (part 12) so the lens is ~500 above the board centre.
// Stock:      aluminium square tube (OBI "Alu-Vierkantrohr") stock x stock, default 20 x 20 x 1.5.  Wood works the same.
//             Cut lengths are echoed (post ~58 cm, boom ~44 cm, strut ~40 cm).  Set `stock` to the MEASURED size.
// Printed:    post_foot      -- sleeve behind the column base, 4x M4 into the base back wall (drill 4.3, nuts from
//                               inside through the open bottom), 1x M5 across through foot + post
//             corner_block   -- on top of the post, the boom runs through it; 2x M5 across (post, boom)
//             boom_end       -- sleeve on the boom end, closed cap; floor carries camera_mount with 2x M3 (heads sunk in
//                               the floor INSIDE the sleeve -> fit the camera mount BEFORE sliding the sleeve on)
//             Strut: NO printed part.  Tube bolted flat against the SIDE of post and boom, 1x M5x50 at each end.
// Tube:       through-bolts with washers, tighten only snug (a hollow tube crushes).  Drill 5.5 through the tube
//             THROUGH the printed holes, so they line up.
// Material:   PETG, 5 walls, 30 %.  Print as exported, no supports: foot socket opens up, corner block post socket
//             opens down onto the bed, the horizontal boom sockets are plain 20.4 bridges.
// Frame:      DIAG frame for the assembled parts: u = along the board diagonal (shoulder -> board centre), v = across,
//             z = table height.  camera_support_assembled() rotates it into the board frame.
include <common.scad>

stock      = 20;              // MEASURED outer size of the tube / batten
clr        = 0.4;             // socket = stock + clr
wall       = 4;
sock       = stock + clr;
outer      = sock + 2 * wall; // 28.4 for 20 stock

// ---- positions (diag frame) ----
base_back_u = -col_shoulder_y - 48;           // back face of column_base (column y = -48)
u_post      = base_back_u - outer / 2;        // post axis right behind the base
cam_u       = 212.15 * sqrt(2);               // board centre on the diagonal (300)
lens_z      = board_h + 500;
mount_top   = lens_z + 35;                    // camera_mount top (lens ~35 under it, see camera_mount.scad)
end_floor   = 6;
u_plate     = cam_u - 95;                     // camera_mount plate centre (lens ~95 further out)
boom_bot    = mount_top + end_floor;          // boom underside
boom_ax     = boom_bot + stock / 2;

// foot
foot_floor  = 5;
foot_z0     = col_foot_z - 70;                // = column base bottom (on the corner adapter plate)
foot_h      = 70;
wing_t      = 6;
wing_v      = 42;
wing_bolts  = [[35, 20], [35, 55]];           // [v, z] (+ mirror in v); z 55 is still inside the base cavity (<63)
post_z0     = foot_z0 + foot_floor;

// corner block
cb_floor    = 4;
cb_sock_d   = 45;
post_top    = boom_bot - clr / 2 - cb_floor;
cb_z0       = post_top - cb_sock_d;
cb_z1       = boom_bot + stock + clr / 2 + wall;
boom_tail   = 5;                              // boom sticks out behind the block

// boom end
end_len     = 54;                             // sleeve length incl. 4 cap
cam_m3_x    = 15;                             // camera_mount holes at +-15 along the boom
boom_u0     = u_post - outer / 2 - boom_tail;
boom_u1     = u_plate + end_len / 2 - wall;

// strut (bolted to the +v side faces)
strut_l     = 260;                            // bolt points: post 260 below the boom axis, boom 260 out from the post
strut_over  = 15;

post_len  = post_top - post_z0;
boom_len  = boom_u1 - boom_u0;
strut_len = strut_l * sqrt(2) + 2 * strut_over;

// ---- printed parts, PRINT frame (bottom on the bed) ----
module post_foot_model() {                    // local: x = u - u_post, y = v, z = 0 at foot bottom
    difference() {
        union() {
            cuboid([outer, outer, foot_h], chamfer = 1, anchor = BOTTOM);
            // wings against the base back face (at x = +outer/2)
            translate([outer / 2 - wing_t, -wing_v, 0]) cube([wing_t, 2 * wing_v, foot_h]);
        }
        up(foot_floor) cuboid([sock, sock, foot_h], anchor = BOTTOM);
        // M5 across (y) through foot + post
        up(foot_floor + 30) xrot(90) cyl(d = m5_d, h = 3 * outer);
        // 4x M4 into the base back wall, heads on the post side
        for (b = wing_bolts, s = [-1, 1]) translate([outer / 2, s * b[0], b[1] - foot_z0])
            yrot(90) cyl(d = m4_d, h = 3 * wing_t);
    }
}

module corner_block_model() {                 // local: x = u - u_post, z = 0 at block bottom, post socket from below
    h = cb_z1 - cb_z0;
    bz = boom_ax - cb_z0;
    difference() {
        cuboid([outer, outer, h], chamfer = 1, anchor = BOTTOM);
        down(eps) cuboid([sock, sock, cb_sock_d + eps], anchor = BOTTOM);
        down(eps) prismoid([sock + 1.6, sock + 1.6], [sock, sock], h = 0.8 + eps, anchor = BOTTOM);   // lead-in (mouth on the bed)
        translate([0, 0, bz]) cuboid([3 * outer, sock, sock]);
        // M5 across: one through the post, one through the boom
        for (z = [cb_sock_d / 2, bz]) up(z) xrot(90) cyl(d = m5_d, h = 3 * outer);
    }
}

module boom_end_model() {                     // local: x = u - u_plate, z = 0 at the floor underside
    difference() {
        translate([-end_len / 2, -outer / 2, 0]) cube([end_len, outer, end_floor + sock + wall]);
        // boom socket, open towards the post (-x), cap at +x
        translate([-end_len / 2 - 1, -sock / 2, end_floor]) cube([end_len - wall + 1, sock, sock]);
        // M3 to camera_mount: heads sunk into the floor top (inside the socket)
        for (x = [-cam_m3_x, cam_m3_x]) translate([x, 0, 0]) {
            cyl(d = m3_d, h = 3 * end_floor);
            up(end_floor - m3_head_h) cyl(d = m3_head_d, h = m3_head_h + 1, anchor = BOTTOM);
        }
        // M5 across through sleeve + boom
        translate([-end_len / 2 + 15, 0, end_floor + sock / 2]) xrot(90) cyl(d = m5_d, h = 3 * outer);
    }
}


// ---- assembly (diag frame -> board frame) ----
module diag_frame() { zrot(45) children(); }

module stock_bar(p0, p1) {                    // square bar between two points (axis), dummy
    d = p1 - p0;
    l = norm(d);
    translate(p0) rot(from = [0, 0, 1], to = d) cuboid([stock, stock, l], anchor = BOTTOM);
}

module camera_support_assembled(show_stock = true) {
    diag_frame() {
        color("peru") translate([u_post, 0, foot_z0]) post_foot_model();
        color("peru") translate([u_post, 0, cb_z0]) corner_block_model();
        color("peru") translate([u_plate, 0, mount_top]) boom_end_model();
        if (show_stock) color("silver") {
            stock_bar([u_post, 0, post_z0], [u_post, 0, post_top]);
            stock_bar([boom_u0, 0, boom_ax], [boom_u1, 0, boom_ax]);
            a = [u_post, stock, boom_ax - strut_l];
            b = [u_post + strut_l, stock, boom_ax];
            dir = (b - a) / norm(b - a);
            stock_bar(a - strut_over * dir, b + strut_over * dir);
        }
        // M5 strut bolts (markers)
        color("black") for (p = [[u_post, boom_ax - strut_l], [u_post + strut_l, boom_ax]])
            translate([p[0], stock / 2, p[1]]) xrot(90) cyl(d = 5, h = 2 * stock + 8, anchor = CENTER);
    }
}

// camera_mount position in the board frame (used by assembly.scad)
module camera_mount_placed() { diag_frame() translate([u_plate, 0, mount_top]) children(); }

echo(str("camera_support: CUT post ", round(post_len), ", boom ", round(boom_len), ", strut ", round(strut_len),
         " (stock ", stock, ", total ", round(post_len + boom_len + strut_len), " mm)"));
echo(str("camera_support: post axis at board (", u_post / sqrt(2), ", ", u_post / sqrt(2), "), boom underside ",
         boom_bot, " over table, lens ~", lens_z - board_h, " over board"));

cs_part = "print";              // files that include this one set cs_part = "none"
if (cs_part == "print") {
    post_foot_model();
    translate([60, 0, 0]) corner_block_model();
    translate([0, 90, 0]) boom_end_model();
}
