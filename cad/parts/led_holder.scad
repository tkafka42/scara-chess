// led_holder.scad -- LED strip light bars for the printed camera boom (20x20 bar, camera_stock.scad).
// Idea:   two light bars, one each side of the boom near the camera, ~led_v out to the side, aimed at the board
//         centre (500 below) -> even light from two directions, few shadows, no glare straight into the lens.
// Parts:  part = "holder"   PLA 2x  same part; for the other side turn it round (clip is symmetric).
//                           Printed upside down (flat top on the bed), no supports.
//              = "diffuser" WHITE PLA 2x, 0.8 thick, slides into the groove from the channel end.
//              = "plate"    both holders nested on one plate
//              = "assembly" preview on a piece of boom (default)
// Fit:    U-clip snaps onto the boom from below (0.8 snap lip each side).  Put it ~10 cm before the camera end,
//         clear of the boom-end sleeve and the strut bolt.  Strip (8 or 10 wide) self-adhesive on the channel floor,
//         wire out of the channel end and along the arm / boom (zip ties).
include <BOSL2/std.scad>

part      = "assembly";

bar       = 20;          // boom size (printed bars are 20.0)
clr       = 0.2;
wall      = 2.5;
snap      = 0.8;         // lip under the boom, each side
clip_l    = 25;          // clip length along the boom

led_v     = 120;         // light bar centre from the boom axis (sideways)
lens_h    = 500;         // board is ~500 below
tilt      = atan(led_v / lens_h);   // ~13.5 deg: aim at the board centre under the camera
arm_t     = 5;
led_len   = 150;         // light bar length (cut the strip to ~140)

ch_w      = 10.6;        // channel: fits 8 or 10 mm strip
ch_depth  = 8;           // strip floor -> mouth (distance gives the diffuser something to spread)
floor_t   = 2;
side_t    = 2;
dif_t     = 0.8;         // diffuser thickness
dif_gap   = 0.25;
dif_y     = 1.5;         // groove starts 1.5 in from the mouth
groove_d  = 1.0;         // groove depth into each wall
body_w    = ch_w + 2 * side_t + 2 * groove_d;
body_h    = ch_depth + floor_t;

ci        = bar / 2 + clr;           // clip inner half-width
co        = ci + wall;               // clip outer half-width
top       = bar + clr + wall;        // clip top (z = 0: boom underside)
mouth_c   = [led_v, top - arm_t - body_h - 3];   // centre of the channel mouth

// ---- 2D profiles in the (v, z) plane, extruded along the boom (x) ----
module ext(l) multmatrix([[0, 0, 1, -l / 2], [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 1]]) linear_extrude(l) children();

module clip_2d() {
    difference() {
        translate([-co, -1.8]) square([2 * co, top + 1.8]);
        translate([-ci, 0]) square([2 * ci, bar + clr]);
        // mouth: lead-in chamfer, then a flat ledge under the boom (holds it)
        polygon([[-ci - 0.4, -2], [ci + 0.4, -2], [ci - snap, -0.4], [ci - snap, 0.1], [-ci + snap, 0.1], [-ci + snap, -0.4]]);
    }
}
module arm_2d() translate([co - 0.5, top - arm_t]) square([led_v - co + 0.5, arm_t]);

module chan_local(r) {        // channel frame: mouth on y = 0, opening towards -y, floor at y = ch_depth
    if (r == "body") translate([-body_w / 2, 0]) square([body_w, body_h]);
    if (r == "cut") {
        translate([-ch_w / 2, -1]) square([ch_w, ch_depth + 1]);
        translate([-ch_w / 2 - groove_d, dif_y]) square([ch_w + 2 * groove_d, dif_t + dif_gap]);
    }
}
module chan_placed(r) translate(mouth_c) rotate(-tilt) chan_local(r);   // mouth turned towards the boom side
module bar_2d() {
    difference() {
        hull() { chan_placed("body"); translate([led_v - body_w / 2 - 3, top - arm_t]) square([body_w + 6, arm_t]); }
        chan_placed("cut");
    }
}

module holder() {
    difference() {
        union() {
            ext(clip_l) clip_2d();
            ext(clip_l) arm_2d();
            ext(led_len) bar_2d();
        }
        // zip-tie slots across the arm for the wire
        for (v = [40, 80]) translate([0, v, top - arm_t / 2]) cube([clip_l + 2, 4, 1.8], center = true);
    }
}
module holder_print() up(top) xrot(180) holder();
module diffuser() cube([led_len - 1, ch_w + 2 * groove_d - 0.4, dif_t]);

echo(str("led_holder: tilt ", tilt, " deg, bar centre ", led_v, " mm from the boom axis, channel mouth ",
         -mouth_c[1], " mm under the boom underside"));

if (part == "holder")   holder_print();
if (part == "diffuser") diffuser();
if (part == "plate") {                     // the two T-shapes nest (diffusers: separate file, white)
    holder_print();
    translate([40, -93, 0]) zrot(180) holder_print();
}
if (part == "assembly") {
    color("peru") translate([-150, -bar / 2, 0]) cube([300, bar, bar]);
    color("silver") holder();
    color("silver") translate([clip_l + 5, 0, 0]) zrot(180) holder();   // second clip next to the first
    color("white", 0.6) for (s = [0, 180]) translate([s == 0 ? 0 : clip_l + 5, 0, 0]) zrot(s) translate(concat([0], mouth_c)) xrot(-tilt)
        translate([-(led_len - 1) / 2, -(ch_w + 2 * groove_d - 0.4) / 2, dif_y]) diffuser();
}
