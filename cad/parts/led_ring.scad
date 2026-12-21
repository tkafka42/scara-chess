// led_ring.scad -- RING LIGHT around the webcam, for ONE LED strip.
// The camera looks DOWN through the 80 mm hole in the middle.  A strip cannot bend flat in a circle, so it wraps
// round the OUTSIDE of the centre tube (LEDs facing out, up to 2 turns); the white 45 deg cone shade around it
// throws the light down onto the board -> soft, even light, the camera never sees an LED directly.
// Parts:  part = "ring"     WHITE PLA, printed as it hangs (no supports: all slopes 45 deg)
//              = "bracket"  PLA, flat on its side.  Zip-tied to the boom / camera tongue, M3 into the fin slot:
//                           the slot gives 30 mm height adjustment, the zip ties slide along for position.
//              = "assembly" preview
// Hardware: 1x M3x12 + nut, 2-4 zip ties.
include <BOSL2/std.scad>

part     = "assembly";

hole_d   = 80;           // clear view for the camera
core_t   = 2;
strip_w  = 10;           // 8 or 10 mm strip
turns    = 2;            // 1 turn ~ 264 mm, 2 turns ~ 528 mm
lip      = 1.5;
cone_c   = 10;           // inner cone (roof over the strip)
wall     = 2;
s2       = wall * sqrt(2);

R_in     = hole_d / 2;
R_c      = R_in + core_t;                    // strip face
H_core   = lip + turns * (strip_w + 1) + 1;   // strip zone height
r_top    = R_c + cone_c;
z_top    = H_core + cone_c;
r_rim    = r_top + z_top;                    // shade outer at the bottom (45 deg)
// apexes
z_cav    = (r_rim - s2 - R_c + H_core) / 2;   r_cav = R_c + z_cav - H_core;
z_apx    = (r_rim - R_c + H_core + s2) / 2;   r_apx = r_rim - z_apx;

module ring_profile() polygon([
    [R_in, 0], [R_c + lip, 0], [R_c + lip, 0.6], [R_c, 0.6 + lip],
    [R_c, H_core], [r_cav, z_cav], [r_rim - s2, 0], [r_rim, 0],
    [r_apx, z_apx], [R_in, R_in + s2 - R_c + H_core]]);

// mounting fin on the -x side, standing on the shade
fin_r    = [r_rim - 26, r_rim - 21];
fin_w    = 24;
fin_top  = z_apx + 45;
slot     = [z_apx + 12, fin_top - 6];
module ring() {
    rotate_extrude($fn = 180) ring_profile();
    difference() {
        intersection() {
            translate([-fin_r[1], -fin_w / 2, 0]) cube([fin_r[1] - fin_r[0], fin_w, fin_top]);
            rotate_extrude($fn = 180) polygon([[0, r_rim - s2], [r_rim - s2, 0], [300, 0], [300, 300], [0, 300]]);
        }
        hull() for (z = slot) translate([-fin_r[1] - 1, 0, z]) yrot(90) cylinder(d = 3.4, h = 10, $fn = 20);
    }
    // wire hole: notch in the inner cone next to the fin
}
module ring_wire_cut() translate([-(R_c + 6), 0, H_core]) yrot(-45) cylinder(d = 6, h = 30, center = true, $fn = 24);
module ring_final() difference() { ring(); ring_wire_cut(); }

// L bracket: vertical leg bolts to the fin, horizontal leg zip-tied on top of the boom / under the tongue
br_t     = 5;
br_w     = 40;
br_leg   = 45;           // vertical
br_arm   = 90;           // horizontal
module bracket() {       // frame as mounted: vertical leg face at x = 0 (touches the fin's outer face), top at z = 0
    difference() {
        union() {
            translate([-br_t, -fin_w / 2, -br_leg]) cube([br_t, fin_w, br_leg]);
            translate([-br_arm, -br_w / 2, -br_t]) cube([br_arm, br_w, br_t]);
            translate([-br_t, 0, -br_t]) xrot(90) linear_extrude(fin_w, center = true) polygon([[0, 0], [-12, 0], [0, -12]]);
        }
        translate([-br_t - 1, 0, -br_leg + 8]) yrot(90) cylinder(d = 3.4, h = br_t + 2, $fn = 20);
        // zip-tie slots: inner pair for the 20 boom, outer pair for the 50 camera tongue
        for (x = [-30, -70], y = [13, 28], s = [-1, 1]) translate([x, s * y, -br_t / 2]) cube([5, 2.8, br_t + 2], center = true);
    }
}

echo(str("led_ring: shade d ", 2 * r_rim, ", hole d ", hole_d, ", 1 turn ", round(PI * 2 * R_c), " mm, ", turns,
         " turns ", round(turns * PI * 2 * R_c), " mm, ring height ", z_apx));

if (part == "ring")    ring_final();
if (part == "bracket") xrot(90) bracket();
if (part == "assembly") {
    color("white") ring_final();
    color("silver") translate([-fin_r[1], 0, fin_top - 4]) bracket();
}
