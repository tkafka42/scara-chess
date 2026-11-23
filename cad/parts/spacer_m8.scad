// spacer_m8.scad -- Part 5d: M8 spacer between the 608ZZ inner ring and the link-1 hub
// Purpose:    clamps the bearing inner ring to link 1 (touches ONLY the inner ring: OD 12 < inner ring OD ~12.1).
// Material:   PETG.  Print 2 (one spare), flat.
// Height:     spacer_h from common.scad (bearing underside -> hub top).
include <common.scad>

spacer_od = 12;
spacer_id = m8_d;

module spacer_m8_model() { difference() { cyl(d = spacer_od, h = spacer_h, anchor = BOTTOM); cyl(d = spacer_id, h = 3 * spacer_h); } }

module spacer_m8_assembled(z_lift = 0) {
    translate([0, 0, link1_hub_top + z_lift]) color("white") spacer_m8_model();
}

echo(str("spacer_m8: h = ", spacer_h));

// two pieces for printing
for (x = [-8, 8]) right(x) spacer_m8_model();
