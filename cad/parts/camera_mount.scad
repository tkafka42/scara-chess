// camera_mount.scad -- Part 12: camera holder for the Sandberg USB Webcam Flex 1080P HD (133-97)
// Purpose:    holds the webcam looking straight DOWN at the board.  The webcam has no 1/4" thread, only its hinged
//             monitor clip.  So this part is a "monitor edge" turned on its side: a horizontal tongue.  The clip hooks
//             over the tongue edge (the side of the clip that normally faces you points DOWN), the head is turned so the
//             lens looks straight down, and 2 zip ties through the slots hold the clip on the tongue.
// Material:   PLA (spec), PETG works too.  Print flat, as exported.
// Interfaces: - camera boom end plate (50 x 40): 2x M3 from above, nuts in hex pockets on the underside here
//             - webcam clip on the tongue edge at x = tongue_x1, zip ties 3.6 wide through the 2 slot pairs
// Frame:      z = 0 = plate top (= boom underside), x along the boom (+x = away from the post), plate centre at x = 0.
// NOTE:       the lens ends up roughly 20 ... 30 mm beyond the tongue edge (depends on the clip).  The software
//             calibrates on the empty board, so a few cm off the board centre does not matter.
// NOT YET:    LED strips (spec part 12) -- add when the strips are known.
include <common.scad>

plate       = [50, 40];
plate_t     = 8;             // thicker than spec (5): the tongue is a cantilever
tongue_x1   = 70;            // tongue edge = where the clip hooks on
tongue_w    = 50;            // y
m3_x        = 15;            // boom plate holes at x = +-15, y = 0
zip_w       = 4;             // zip-tie slot (for ties up to 3.6 wide)
zip_l       = 2.5;
zip_x       = [tongue_x1 - 12, tongue_x1 - 32];   // two pairs, inside the clip's reach
zip_y       = 20;            // slots at y = +-20, the tie goes round the clip between them

module camera_mount_model() {    // print frame: underside on the bed, z = 0 ... plate_t
    difference() {
        translate([-plate[0] / 2, -tongue_w / 2, 0])
            cuboid([tongue_x1 + plate[0] / 2, tongue_w, plate_t], chamfer = 1, anchor = BOTTOM + LEFT + FRONT);
        // M3 from above, nut pockets from below
        for (x = [-m3_x, m3_x]) translate([x, 0, 0]) {
            cyl(d = m3_d, h = 3 * plate_t);
            down(eps) m3_nut_trap(m3_nut_h + eps);
        }
        // zip-tie slots
        for (x = zip_x, s = [-1, 1]) translate([x, s * zip_y, 0]) cuboid([zip_l, zip_w, 3 * plate_t]);
    }
}

module camera_mount_assembled() { down(plate_t) camera_mount_model(); }   // hangs under the boom end

echo(str("camera_mount: tongue edge ", tongue_x1, " beyond the boom-end centre, cam_mount_h ~ ", plate_t,
         " + webcam (lens height set by the clip)"));

camera_mount_model();
