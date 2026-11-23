// Z-axis gear for the chess robot
// Purpose:   Pinion on the Z servo (round MG996R horn), drives the rack on the column wall.
// Material:  PETG, 100 % infill or 6 walls
// Print:     flat, as exported (z = 0 is the bed side, horn pocket faces up)
// Interfaces: round horn (horn_* in common.scad), rack z_rack.scad (same module / backlash)
// Module 1, 64 teeth -> pitch diameter 64 mm, 180 deg = 100 mm travel
include <common.scad>
include <BOSL2/gears.scad>

tooth_count    = 64;
gear_thickness = 8;
center_hole    = 8;     // hole for the horn hub / screwdriver access
screw_count    = 4;

$fn = 96;

gear_axis_y = col_pitch_y + gear_module * tooth_count / 2;   // column frame, meshes on the rack pitch line

module z_gear_body() {
    difference() {
        spur_gear(mod = gear_module, teeth = tooth_count, thickness = gear_thickness, backlash = gear_backlash, anchor = BOTTOM);
        // pocket for the horn
        up(gear_thickness - horn_t) cyl(d = horn_d + horn_clearance, h = horn_t + eps, anchor = BOTTOM);
        // center hole
        cyl(d = center_hole, h = 3 * gear_thickness);
        // horn screw holes
        for (i = [0 : screw_count - 1])
            zrot(i * 360 / screw_count) right(horn_screw_circle / 2) cyl(d = horn_screw_d, h = 3 * gear_thickness);
    }
}

// Column frame: gear axis along x, horn pocket faces +x (towards the servo), centred on x = 0.
module z_gear_assembled(z_lift = 0, phase = 0) {
    angle = phase + z_roll_sign * (z_lift / (gear_module * tooth_count / 2)) * 180 / PI;
    translate([-gear_thickness / 2, gear_axis_y, carriage_z_min + gear_axis_dz + z_lift])
        multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) zrot(angle) z_gear_body();
}

z_gear_body();   // print position
