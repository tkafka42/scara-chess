// shoulder_bridge.scad -- Part 5c: 608ZZ bridge over the shoulder ("Gegenlager-Buegel")
// Purpose:    holds a 608ZZ coaxial ABOVE the shoulder axis, so link 1 does not hang on the servo alone.
//             One post at the back (towards the column), the arm reaches forward over the axis.
// Material:   PETG, 5 walls, 50 %
// Print:      UPSIDE DOWN (arm top with the bearing opening on the bed), as exported.
// Interfaces: - shoulder_boom.scad: 2x M4x16 from below through the boom, nuts slid into the foot from the sides
//             - 608ZZ pressed in from the top, 3 mm floor (hole 19) underneath
//             - M8x20 from the top through the inner ring + washer, spacer_m8.scad, nut trap in link1.scad
// Frame:      COLUMN frame, z = 0 = carriage bottom.
// CHANGED vs spec: arm 30 wide (24 left only 1 mm around the 22.1 bearing seat) with a 34 mm boss, post moved to
//                  40 ... 50 mm behind the axis (servo-1 flange is in the way further forward), foot 10 thick with
//                  side nut slots, full-width gusset.
include <common.scad>

S             = col_shoulder_y;
z_off         = -(col_foot_z + carriage_z_min);    // table height -> carriage frame
bw            = 30;                                // width (x)
foot_y        = [S - 64, S - 40];
foot_t        = 10;
post_y        = [S - 50, S - 40];
arm_y1        = S + 18;
boss_d        = 34;
arm_z0        = bridge_arm_bottom + z_off;         // 105.2
arm_z1        = arm_z0 + bridge_arm_t;
gusset_h      = 20;
screw_x       = 8;                                 // must match shoulder_boom.scad
screw_y       = S - 57;
nut_z         = boom_top + 3;                      // nut slot bottom inside the foot

module shoulder_bridge_model() {
    difference() {
        union() {
            // foot on the boom
            translate([-bw / 2, foot_y[0], boom_top]) cube([bw, foot_y[1] - foot_y[0], foot_t]);
            // post
            translate([-bw / 2, post_y[0], boom_top]) cube([bw, post_y[1] - post_y[0], arm_z1 - boom_top]);
            // gusset between foot and post (full width -> prints without overhang)
            translate([bw / 2, 0, 0]) rotate([0, -90, 0]) linear_extrude(bw)
                polygon([[boom_top + foot_t - eps, foot_y[0]], [boom_top + foot_t - eps, post_y[0] + eps],
                         [boom_top + foot_t + gusset_h, post_y[0] + eps]]);
            // arm + boss around the bearing
            translate([-bw / 2, post_y[0], arm_z0]) cube([bw, arm_y1 - post_y[0], bridge_arm_t]);
            translate([0, S, arm_z0]) cyl(d = boss_d, h = bridge_arm_t, anchor = BOTTOM);
        }
        // 608ZZ seat from the top, floor with hole 19 below
        translate([0, S, arm_z1 - bearing_608_h]) bearing_608_seat();
        translate([0, S, arm_z0]) cyl(d = 19, h = 3 * bridge_arm_t);
        // foot screws from below + nut slots from the sides
        for (s = [-1, 1]) translate([s * screw_x, screw_y, boom_top]) {
            cyl(d = m4_d, h = 2 * foot_t + 2);
            up(nut_z - boom_top) m4_nut_trap();
            translate([s * (bw / 2 - screw_x + 1) / 2, 0, nut_z - boom_top])
                cuboid([bw / 2 - screw_x + 1, m4_nut_af, m4_nut_h], anchor = BOTTOM);
        }
    }
}

module shoulder_bridge_assembled(z_lift = 0) {
    up(carriage_z_min + z_lift) color("tomato") shoulder_bridge_model();
}

// print orientation: upside down, arm top on z = 0
module shoulder_bridge_print() { up(arm_z1) xrot(180) shoulder_bridge_model(); }

echo(str("shoulder_bridge: arm z (carriage frame) = ", arm_z0, " ... ", arm_z1, ", link-1 hub top = ",
         link1_hub_top + z_off, " -> gap ", arm_z0 - (link1_hub_top + z_off), ", bearing underside = ",
         arm_z1 - bearing_608_h));

shoulder_bridge_print();
