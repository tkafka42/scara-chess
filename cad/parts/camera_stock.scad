// camera_stock.scad -- PRINTED replacement for the bought 20x20 tubes of camera_support.scad (post, boom, strut).
// Solid 20x20 bars in segments (bed 256), joined with a 10x10 plug + socket (glue) and 1x M3x25 across.
// The M5 holes for the printed connectors and the strut are already in the bars (no drilling).
// Print: PLA, lying flat, strong profile (6 walls, 50 %), no supports.
// Frame of a bar: along +x from 0 (post: bottom, boom: post end, strut: lower end), M5 holes along z (print: vertical).
include <camera_support.scad>
cs_part = "none";

bar        = 20.0;               // sockets are 20.4
bar_ch     = 0.6;
plug       = 10;
plug_l     = 25;
plug_clr   = 0.5;
m3_x       = plug_l / 2;          // M3 cross hole, from the joint face

// M5 hole positions along each bar (mm from its start), see camera_support.scad
post_holes  = [foot_floor + 30 - foot_floor,             // foot M5 (post stands on the foot floor)
               post_len - cb_sock_d / 2,                  // corner block
               boom_ax - strut_l - post_z0];              // strut
boom_holes  = [u_post - boom_u0,                          // corner block (over the post axis)
               u_plate - end_len / 2 + 15 - boom_u0,      // boom end sleeve
               u_post + strut_l - boom_u0];               // strut
strut_holes = [strut_over, strut_len - strut_over];

module bar_piece(x0, x1, holes, plug_end, sock_start) {   // piece from x0 to x1 of the full bar, translated to start at 0
    difference() {
        union() {
            translate([0, 0, 0]) cuboid([x1 - x0, bar, bar], chamfer = bar_ch, anchor = LEFT + BOTTOM + CENTER);
            if (plug_end) translate([x1 - x0 - 0.01, 0, bar / 2]) cuboid([plug_l + 0.01, plug, plug], chamfer = 0.8, edges = RIGHT, anchor = LEFT);
        }
        for (h = holes) if (h > x0 && h < x1) translate([h - x0, 0, 0]) cyl(d = m5_d, h = 3 * bar, $fn = 32);
        if (sock_start) translate([-0.01, 0, bar / 2]) cuboid([plug_l + 1, plug + plug_clr, plug + plug_clr], anchor = LEFT);
        // M3 across (y) through plug / socket
        if (plug_end) translate([x1 - x0 + m3_x, 0, bar / 2]) xrot(90) cyl(d = m3_d, h = 3 * bar, $fn = 20);
        if (sock_start) translate([m3_x, 0, bar / 2]) xrot(90) cyl(d = m3_d, h = 3 * bar, $fn = 20);
    }
}
module bar_split(len, holes, n) {
    for (i = [0 : n - 1]) {
        x0 = len * i / n;  x1 = len * (i + 1) / n;
        back(i * (bar + 6)) bar_piece(x0, x1, holes, i < n - 1, i > 0);
    }
}
cs_stock_part = "all";
if (cs_stock_part == "all" || cs_stock_part == "post")  bar_split(post_len, post_holes, 3);
if (cs_stock_part == "all" || cs_stock_part == "boom")  back(3 * (bar + 6)) bar_split(boom_len, boom_holes, 2);
if (cs_stock_part == "all" || cs_stock_part == "strut") back(5 * (bar + 6)) bar_split(strut_len, strut_holes, 2);
echo(str("camera_stock: post ", post_len, " holes ", post_holes, " | boom ", boom_len, " holes ", boom_holes, " | strut ", strut_len, " holes ", strut_holes));
