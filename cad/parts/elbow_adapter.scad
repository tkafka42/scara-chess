// elbow_adapter.scad -- hub adapter for the ELBOW 608ZZ (link 2 -> bearing #3 in the upper link / elbow bridge arm)
// v2 (2026-11-19): M5 NUT in a side slot + 5.6 clearance hole (v1 had a 4.2 self-tap hole: too tight, no nut).
// Stack (bottom -> top):
//   - lower spigot d7.6 x 5   into link 2's centre hole (d8), centres link 2 under the bearing
//   - collar 5 high            rests on the link-2 hub; d17 in the middle (inside the d19 floor hole of the upper link,
//                              1 mm air), 45 deg taper underneath (prints without supports), top 1 mm d12 = presses
//                              ONLY the bearing inner ring.  M5 nut slides in from the side, sits on the spigot shoulder.
//   - top spigot d7.8 x 6.4    fills the 608 bore
// Hardware:  1x M5 nut, 1x M5x16 + m5_cap (m5_adapter.scad) from the top.  Snug only.
// Print:     as exported (lower spigot on the bed) WITH the built-in break-away ring, PLA or PETG, 100 % infill,
//            no slicer supports.  1x.  Snap the ring off afterwards.
include <common.scad>

// heights in the link-1 frame (same as elbow_bridge.scad)
ad_hub2_top = link2_top - link1_bottom;                           // 66.8
ad_arm_z0   = ad_hub2_top + bridge_gap;                           // 68.8

ad_low_d  = 7.6;
ad_low_h  = 5;
ad_col_h  = ad_arm_z0 + bridge_floor_t - ad_hub2_top;            // 5
ad_col_d  = 12;
ad_wide_d = 17;
ad_top_h  = 1;
ad_taper  = (ad_wide_d - ad_col_d) / 2;                          // 2.5, 45 deg
ad_up_d   = 7.8;
ad_up_h   = bearing_608_h - 0.6;
ad_m5_d   = 5.6;
ad_nut_af = 8.4;                                                  // M5 nut 8 AF + 0.4
ad_nut_h  = 4.3;                                                  // M5 nut 4 + 0.3

module elbow_adapter_model() {   // z = 0 = spigot bottom
    difference() {
        union() {
            cyl(d = ad_low_d, h = ad_low_h, chamfer1 = 0.4, anchor = BOTTOM);
            up(ad_low_h - eps) cyl(d = ad_col_d, h = ad_col_h + eps, anchor = BOTTOM);
            up(ad_low_h) cyl(d1 = ad_col_d, d2 = ad_wide_d, h = ad_taper, anchor = BOTTOM);
            up(ad_low_h + ad_taper - eps) cyl(d = ad_wide_d, h = ad_col_h - ad_top_h - ad_taper + eps, anchor = BOTTOM);
            up(ad_low_h + ad_col_h - eps) cyl(d = ad_up_d, h = ad_up_h + eps, chamfer2 = 0.4, anchor = BOTTOM);
        }
        cyl(d = ad_m5_d, h = 100);
        up(ad_low_h) {   // nut slot: hex on the axis (flats parallel to x) + straight slot out to -x
            cyl(d = ad_nut_af / cos(30), h = ad_nut_h, $fn = 6, anchor = BOTTOM);
            translate([-20, -ad_nut_af / 2, 0]) cube([20, ad_nut_af, ad_nut_h]);
        }
    }
}

echo(str("elbow_adapter: total ", ad_low_h + ad_col_h + ad_up_h, ", nut roof ", ad_col_h - ad_nut_h,
         ", M5 under the cap ", 1.2 + bearing_608_h + ad_col_h + ad_low_h, " deep -> M5x16"));

// Break-away support ring (print only): the collar starts 0.4 ... 2.2 mm outside the thin lower spigot = in mid-air
// (v2 failed as spaghetti).  This C-ring holds it up with a 1-layer (0.2) gap.  Twist it off with pliers after printing.
sup_od  = ad_col_d;
sup_id  = 9;                                                      // 0.7 air to the spigot
sup_gap = 0.2;                                                    // = 1 layer at 0.2 mm
module ad_print_support() {
    difference() {
        cyl(d = sup_od, h = ad_low_h - sup_gap, anchor = BOTTOM);
        down(1) cyl(d = sup_id, h = 20, anchor = BOTTOM);
        translate([-20, -2, -1]) cube([20, 4, 20]);                   // gap on the slot side: start the pliers here
    }
}

part = "print";
if (part == "print") { elbow_adapter_model(); ad_print_support(); }
if (part == "single") elbow_adapter_model();
