// link2.scad -- Part 7: arm link 2 (elbow -> gripper), axis distance 260
// Purpose:    sits on the servo-2 horn, carries the gripper below its outer end.
// Material:   PETG or PLA.  Print like link 1.
// Print:      UPSIDE DOWN (web top on the bed, holder pointing up), as exported.  Diagonal on the bed.
// Interfaces: - elbow hub, bottom: horn pocket; 4x M2x12 from the top through the hub into the horn holes,
//               centre hole 8 for the horn centre screw.
//             - gripper mount: plate 40 x 30 x 5, centred under (260, 0), 4x M3 heat-set inserts (4.2 x 8)
//               from below in a 30 x 20 pattern for gripper_base.scad.
// Frame:      local: elbow axis (0, 0), gripper axis (260, 0), underside z = 0 (holder hangs below z = 0).
// CHANGED vs spec: grip_drop 77 (spec 55, see common.scad), full-width 45 deg wedge under the mount plate so it
//                  prints without support, heat-set inserts because nut traps would sit inside the wedge.
include <common.scad>

L             = 260;
hub_d         = 32;
web_w         = 20;
web_wall      = 2.5;
holder_x      = [L + 14, L + 20];     // vertical plate (6 thick) at the outer end of the mount plate
holder_w      = 30;
mount         = [40, 30, 5];          // x, y, z
mount_holes   = [30, 20];
rib_t         = 5;
rib_size      = 30;
wedge         = holder_x[0] - (L - mount[0] / 2);   // 34
web_x         = [10, holder_x[1]];

module link2_model() {
    difference() {
        union() {
            cyl(d = hub_d, h = link_h, anchor = BOTTOM);
            translate([web_x[0], -web_w / 2, 0]) cube([web_x[1] - web_x[0], web_w, link_h]);
            // vertical holder plate
            translate([holder_x[0], -holder_w / 2, -grip_drop]) cube([holder_x[1] - holder_x[0], holder_w, grip_drop + link_h]);
            // mount plate
            translate([L - mount[0] / 2, -mount[1] / 2, -grip_drop]) cube([holder_x[1] - (L - mount[0] / 2), mount[1], mount[2]]);
            // rib under the web
            translate([0, rib_t / 2, 0]) rotate([90, 0, 0]) linear_extrude(rib_t)
                polygon([[holder_x[0] - rib_size, eps], [holder_x[0] + eps, eps], [holder_x[0] + eps, -rib_size]]);
            // 45 deg wedge on the mount plate, full width
            translate([0, holder_w / 2, 0]) rotate([90, 0, 0]) linear_extrude(holder_w)
                polygon([[L - mount[0] / 2, -grip_drop + mount[2] - eps], [holder_x[0] + eps, -grip_drop + mount[2] - eps],
                         [holder_x[0] + eps, -grip_drop + mount[2] + wedge]]);
        }
        // hollow web
        translate([web_x[0] + 8, -web_w / 2 + web_wall, web_wall]) cube([holder_x[0] - rib_size - web_x[0] - 8, web_w - 2 * web_wall, link_h - 2 * web_wall]);
        // elbow hub: horn pocket, centre hole, horn screws with small counterbores on top
        down(eps) cyl(d = horn_d + horn_clearance, h = horn_t + eps, anchor = BOTTOM);
        cyl(d = 8, h = 3 * link_h);
        for (i = [0 : 3]) zrot(90 * i) right(horn_screw_circle / 2) {
            cyl(d = horn_screw_d, h = 3 * link_h);
            up(link_h - 2) cyl(d = 4, h = 2 + eps, anchor = BOTTOM);
        }
        // heat-set inserts for the gripper base
        for (sx = [-1, 1], sy = [-1, 1])
            translate([L + sx * mount_holes[0] / 2, sy * mount_holes[1] / 2, -grip_drop - eps])
                cyl(d = heatset_m3_d, h = 8, anchor = BOTTOM);
    }
}

// placed in the BOARD frame at the elbow
module link2_assembled(theta1 = 90, theta2 = -90, z_lift = 0) {
    translate([260 * cos(theta1), 260 * sin(theta1), link2_bottom + z_lift]) zrot(theta1 + theta2)
        color("mediumseagreen") link2_model();
}

module link2_print() { up(link_h) xrot(180) link2_model(); }

echo(str("link2: mount plate underside over board = ", link2_bottom - grip_drop - board_h, " (need 85 ... 110)",
         "; length ", holder_x[1] + hub_d / 2, ", diagonal fit = ", (holder_x[1] + hub_d / 2 + hub_d) / sqrt(2), " (bed 256)"));

link2_print();
