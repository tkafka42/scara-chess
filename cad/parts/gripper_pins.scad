// Printed pivot pins for the gripper (1.75 filament was too tight in the printed 1.9 holes).
// Three test sizes, each on its own sprue with a raised size tag. Per size: 4x 16 mm + 2x 9 mm.
// Pins lie flat with a small flat on the bottom; a head on one end stops them walking out.
// Snap them off the sprue at the head, try the sizes, use the thickest one that slides in.
include <BOSL2/std.scad>
sizes   = [1.2, 1.3, 1.4];
lens    = [16, 16, 16, 16, 9, 9];
pitch   = 4;
flat    = 0.15;           // fraction of d cut off the bottom
head_t  = 1.0;
bar_w   = 1.2;  bar_h = 0.8;

module pin(d, l) {        // along +x, head at x = 0, bottom on z = 0
  zc = d / 2 - flat * d;
  intersection() {
    translate([0, 0, zc]) union() {
      yrot(90) cylinder(d = d, h = head_t + l, $fn = 24);
      yrot(90) cylinder(d = d + 1.2, h = head_t, $fn = 24);
    }
    translate([-1, -5, 0]) cube([l + 5, 10, 5]);
  }
}
module group(d) {
  n = len(lens);
  for (i = [0:n-1]) back(i * pitch) pin(d, lens[i]);
  // sprue bar along y, touching the heads
  translate([-bar_w - 0.2, -1, 0]) cube([bar_w + 0.5, (n - 1) * pitch + 2, bar_h]);
  // size tag
  translate([-bar_w - 0.2 - 12, (n - 1) * pitch / 2 - 3.5, 0]) {
    cube([12.3, 7, 1]);
    translate([6, 3.5, 1]) linear_extrude(0.6)
      text(str(d), size = 4, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
  }
}
for (k = [0:len(sizes)-1]) back(k * (len(lens) * pitch + 4)) group(sizes[k]);
