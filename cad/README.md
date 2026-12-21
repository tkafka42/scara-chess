# SCARA chess robot: CAD

![Assembled robot](assembled/scara_chess_assembled.png)

- `scara_chess_assembly.scad`: the full robot. Open it in OpenSCAD and change `target` or `z_lift` to move the arm.
- `assembled/`: the assembled robot as a picture and an STL (for viewing, not for printing).
- `parts/`: OpenSCAD source of every part. Shared dimensions are in `parts/common.scad`.
- `stl/`: ready-to-print parts, sorted by assembly group.

Needs [OpenSCAD](https://openscad.org/) 2021.01 and the [BOSL2](https://github.com/BelfrySCAD/BOSL2) library.

## Parts to print

`Qty` is how many you need on the robot. Files ending in `_x2` or `_x3` already contain that many copies.

| Group | File | Qty |
|---|---|---|
| Column | `01_column/column_base.stl` | 1 |
| | `01_column/column_wall.stl` | 1 |
| | `01_column/z_rack.stl` | 1 |
| Carriage | `02_carriage/carriage.stl` | 1 |
| | `02_carriage/z_gear.stl` | 1 |
| | `02_carriage/shoulder_boom.stl` | 1 |
| Shoulder tower | `03_shoulder_tower/shoulder_tower.stl` | 1 |
| | `03_shoulder_tower/tower_lower_arm.stl` | 1 |
| | `03_shoulder_tower/tower_upper_arm.stl` | 1 |
| | `03_shoulder_tower/m5_shoulder_adapter_x2.stl` | 1 (one spare) |
| | `03_shoulder_tower/m5_bearing_cap_x2.stl` | 3 (print the file twice) |
| Arm | `04_arm/link_1.stl` | 1 |
| | `04_arm/link_2.stl` | 1 |
| | `04_arm/upper_link.stl` | 1 |
| | `04_arm/link_1_clamp.stl` | 1 |
| | `04_arm/v_strut_x2.stl` | 2 |
| | `04_arm/elbow_frame.stl` | 1 |
| | `04_arm/elbow_adapter.stl` | 1 (snap off the support ring) |
| Gripper | `05_gripper/gripper_base.stl` | 1 |
| | `05_gripper/gripper_slider.stl` | 1 |
| | `05_gripper/gripper_ring.stl` | 1 |
| | `05_gripper/gripper_finger.stl` | 3 |
| | `05_gripper/gripper_servo_arm.stl` | 1 |
| | `05_gripper/gripper_pad_tpu_x3.stl` | 3 (TPU 95A) |
| | `05_gripper/gripper_pins.stl` | 4 pins (3 sizes to test, use the one that fits) |
| | `05_gripper/updated_gripper.stl` | 1 (replacement: longer slider + mirrored ring, one plate) |
| | `05_gripper/2finger/g2_*.stl` | backup 2-finger parallel gripper (`parts/gripper_2finger.scad`): base, cover, gear, rack ×2, finger_a, finger_b in PLA, tpu_pad ×2 in TPU (slides onto the V-pads from below); M3 ×4 mount, M3 ×4 cover, M2 ×4 finger→rack, M2 gear screw, SG90 screws |
| Camera | `06_camera/camera_post_foot.stl` | 1 |
| | `06_camera/camera_corner_block.stl` | 1 |
| | `06_camera/camera_boom_end.stl` | 1 |
| | `06_camera/camera_mount.stl` | 1 |
| Base plate | `07_base_plate/base_plate_rear.stl` | 1 |
| | `07_base_plate/base_plate_front.stl` | 1 |
| | `07_base_plate/base_plate_splice.stl` | 1 |
| | `07_base_plate/board_shim_x3.stl` | 3 |
