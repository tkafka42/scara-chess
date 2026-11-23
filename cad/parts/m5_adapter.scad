// m5_adapter.scad -- replaces spacer_m8 + M8 bolt/nut at the shoulder with ONE M5 bolt (user has no M8 hardware)
// Purpose:    one printed part from the link-1 hub up into the 608ZZ:
//               - hex PLUG (bottom) sits in link 1's M8 nut pocket, holds an M5 nut from below, cannot turn
//               - COLLAR (= the old spacer, OD 12, touches only the bearing inner ring)
//               - SPIGOT (top) fills the 608ZZ bore (8) so the M5 bolt is centred and the bearing has no play
// Bolt:       M5x20 from the top, head DIRECTLY on the bearing inner ring (no washer; the 8.5 head only touches the
//             inner ring).  Not longer than 20: the tip must stay above the horn centre screw inside the hub.
// Order:      M5 nut into the plug from below -> plug into the hub pocket -> bridge with 608ZZ on top
//             -> M5x20 down through the bearing into the nut.  Snug only, the arm must still turn freely.
// Print:      as exported, plug on the bed (nut pocket opens to the bed), PETG, 100 % infill.  Print 2 (one spare).
include <common.scad>

plug_af    = m8_nut_af - 0.3;      // 13.0 in the 13.3 pocket
plug_h     = m8_nut_h - 0.2;       // 6.6 in the 6.8 pocket
collar_d   = 12;
collar_h   = spacer_h;             // bearing underside -> hub top (5)
spigot_d   = 7.8;                  // 608ZZ bore 8.0
spigot_h   = bearing_608_h - 0.6;  // ends below the bearing top, so the bolt head clamps the inner ring
m5_nut_af  = 8.3;                  // M5 nut 8 + 0.3
m5_nut_h   = 4.3;

module m5_adapter_model() {
    difference() {
        union() {
            cyl(d = plug_af / cos(30), h = plug_h, $fn = 6, anchor = BOTTOM);
            up(plug_h - eps) cyl(d = collar_d, h = collar_h + eps, anchor = BOTTOM);
            up(plug_h + collar_h - eps) cyl(d = spigot_d, h = spigot_h + eps, chamfer2 = 0.4, anchor = BOTTOM);
        }
        cyl(d = m5_d, h = 100);
        down(eps) cyl(d = m5_nut_af / cos(30), h = m5_nut_h + eps, $fn = 6, anchor = BOTTOM);
    }
}

// top cap: small washer ON the bearing, so any M5 head (also small pan / button heads) clamps the inner ring.
// Flange OD 11.5 < inner ring OD ~12.1 (must not touch the outer ring), short spigot centres it in the 8 bore.
cap_d   = 11.5;
cap_t   = 1.2;
cap_sp  = 0.5;                      // the adapter spigot leaves 0.6 of the bore free at the top
module m5_cap_model() {
    difference() {
        union() {
            cyl(d = cap_d, h = cap_t, anchor = BOTTOM);
            up(cap_t - eps) cyl(d = spigot_d, h = cap_sp + eps, anchor = BOTTOM);
        }
        cyl(d = m5_d, h = 20);
    }
}

echo(str("m5_adapter: total ", plug_h + collar_h + spigot_h, ", bolt M5x20: head on bearing top -> nut bottom = ",
         bearing_608_h + collar_h + plug_h, " (thread past the nut ", 20 - (bearing_608_h + collar_h + plug_h), ")"));

part = "adapter";   // "adapter" or "cap"
if (part == "adapter") for (x = [-10, 10]) right(x) m5_adapter_model();
if (part == "cap") for (x = [-8, 8]) right(x) m5_cap_model();
