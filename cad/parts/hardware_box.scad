// hardware_box.scad -- plain hardware box behind the robot, doubles as ballast for the base plate.
// 170 x 170 x 60 outside, no dividers.  The BOTTOM is stepped: the robot-side strip (step_d deep, full width)
// is plate_t higher so it sits on the base plate, the rest stands on the table -> the box stands level.
// 30 mm cable hole in the back wall (away from the robot), teardrop top so it prints without support.
// Lid separate.  Print: PLA, open top up, with tree supports (only under the step).
include <BOSL2/std.scad>

box       = [170, 170, 60];      // x across, y away from the robot, z
wall      = 2;
floor_t   = 2;
plate_t   = 5;                   // base plate thickness = height of the step
plate_clr = 0.4;
step_d    = 30;                  // how far the box reaches over the plate
step_h    = plate_t + plate_clr;
inner_z   = step_h + floor_t;    // flat inside floor
r_in      = 3;
hole_d    = 30;
hole_z    = inner_z + hole_d / 2 + 3;
lid_t     = 2;  skirt_t = 1.6;  skirt_h = 8;
lid_clr   = 5;                   // loose on purpose: 5 mm gap all round for cables coming out under the lid

module hardware_box() {
    difference() {
        translate([-box[0] / 2, 0, 0]) cube(box);
        translate([0, box[1] / 2, inner_z]) cuboid([box[0] - 2 * wall, box[1] - 2 * wall, box[2]], rounding = r_in, edges = BOTTOM, anchor = BOTTOM, $fn = 24);
        // the step: sits on the plate
        translate([-box[0] / 2 - 1, -1, -1]) cube([box[0] + 2, step_d + 1, step_h + 1]);
        // cable hole, back wall
        translate([0, box[1] - wall / 2, hole_z]) xrot(90) linear_extrude(wall + 2, center = true) teardrop2d(d = hole_d, ang = 45, $fn = 64);
    }
}

module lid() {                   // print orientation: top face down, skirt hanging up
    o = [box[0], box[1]];
    module outline(d) offset(delta = d) translate([-o[0] / 2, 0]) square(o);
    linear_extrude(lid_t) outline(lid_clr + skirt_t);
    linear_extrude(lid_t + skirt_h) difference() { outline(lid_clr + skirt_t); outline(lid_clr); }
}

part = "assembly";
if (part == "assembly" || part == "box") hardware_box();
if (part == "lid") lid();
