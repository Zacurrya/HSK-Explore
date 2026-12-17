#!/usr/bin/env python3
"""Optional editor-time authoring helper for two saved station backdrops.

Only writes explicitly named .tscn part scenes. Game launch does not execute
this utility; the static architecture is editable as meshes in the editor.
"""
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "scenes/chapter_01_arrival/parts"


def vector(*numbers):
    return "Vector3(" + ", ".join(f"{n:.5g}" for n in numbers) + ")"


class Set:
    def __init__(self, height=160, transparent=False, width=640, shrink=2):
        self.width = width
        self.shrink = shrink
        self.height = height
        self.transparent = transparent
        self.boxes = []
        self.materials = {}
        self.dimensions = {}

    def box(self, name, x, y, w, h, depth, z, rgb, pitch=0, roll=0):
        """Design coordinates are pixels on the 640×160 location plate."""
        m = self.materials.setdefault(rgb, f"Mat_{rgb}")
        dims = (w / 32, h / 32, depth / 32)
        mesh = self.dimensions.setdefault(dims, f"Box_{len(self.dimensions)}")
        self.boxes.append((name, mesh, m, vector((x - self.width / 2) / 32, (self.height / 2 - y) / 32, z / 32), pitch, roll))

    def save(self, name, path=None):
        contents = [
            '[gd_scene format=3]',
            '',
        ]
        for col, m in self.materials.items():
            floats = ', '.join(f"{int(col[x:x+2],16)/255:.5f}" for x in (0,2,4))
            contents += [f'[sub_resource type="StandardMaterial3D" id="{m}"]',
                         'shading_mode = 0', f"albedo_color = Color({floats}, 1)", ""]
        for dims, mesh in self.dimensions.items():
            contents += [f'[sub_resource type="BoxMesh" id="{mesh}"]', f"size = {vector(*dims)}", ""]
        contents += [
            f'[node name="{name}" type="Node2D"]',
            'texture_filter = 1', '',
            '[node name="ViewportFrame" type="SubViewportContainer" parent="."]',
            f'offset_right = {self.width}.0', f'offset_bottom = {self.height}.0',
            'mouse_filter = 2', 'stretch = true', f'stretch_shrink = {self.shrink}', '',
            '[node name="Render" type="SubViewport" parent="ViewportFrame"]',
            'own_world_3d = true', 'handle_input_locally = false',
            f'size = Vector2i({self.width // self.shrink}, {self.height // self.shrink})',
            *(['transparent_bg = true'] if self.transparent else []),
            'render_target_update_mode = 2', '',
            '[node name="Set" type="Node3D" parent="ViewportFrame/Render"]',
            '',
            '[node name="Camera" type="Camera3D" parent="ViewportFrame/Render/Set"]',
            'position = Vector3(0, 1.1, 18)', 'rotation_degrees = Vector3(-3.5, 0, 0)',
            'projection = 1', f'size = {self.height / 32}', 'current = true', '',
        ]
        for n, b, m, at, pitch, roll in self.boxes:
            contents += [f'[node name="{n}" type="MeshInstance3D" parent="ViewportFrame/Render/Set"]',
                         f"position = {at}"]
            if pitch or roll:
                contents += [f"rotation_degrees = {vector(pitch, 0, roll)}"]
            contents += ['cast_shadow = 0', f'mesh = SubResource("{b}")',
                         f'material_override = SubResource("{m}")', '']
        path = path or (OUT / {"LongyangLineTwoWall": "longyang_line_two_wall.tscn",
                "EastNanjingExitHall": "east_nanjing_exit_hall.tscn"}[name])
        path.write_text("\n".join(contents))


def longyang():
    s = Set()
    b = s.box
    b("ConcreteBacking", 320, 74, 700, 183, 22, -35, "334251")
    b("TrackRecess", 320, 92, 686, 132, 5, -24, "233039")
    b("TrackRecessCeiling", 320, 53, 678, 13, 10, -19, "2c3b47")
    b("TrackRecessFloor", 320, 127, 678, 14, 12, -19, "202832")
    for x in range(17, 649, 64):
        tag = str(x)
        b("GlassPane"+tag, x+14, 95, 62, 94, 3, -8, "345360")
        b("GlassBounce"+tag, x+14, 69, 52, 11, 2, -5, "416371")
        b("GlassReflection"+tag, x+32, 85, 8, 36, 2, -4, "42606a", roll=-15)
        b("DoorFrame"+tag, x+46, 95, 4, 98, 9, 0, "82959a")
        b("DoorJamb"+tag, x+16, 98, 2, 92, 6, -2, "5f737a")
        b("DoorHandle"+tag, x+12, 117, 4, 11, 6, 3, "c7c9ae")
    b("DoorSkirt", 320, 144, 684, 23, 15, 3, "607279")
    b("DoorLintel", 320, 49, 684, 12, 15, 3, "8b9d9d")
    b("LineTwoGlassBand", 320, 107, 684, 6, 8, 3, "95b764")
    b("LineTwoBandShadow", 320, 111, 684, 2, 6, 3, "55694b")
    b("PlatformSill", 320, 153, 684, 8, 20, 2, "343c43")
    b("TactilePlatformEdge", 320, 157, 684, 4, 24, 4, "c7ae67")
    for x in range(7, 643, 12):
        b("TactileDot"+str(x), x, 156, 3, 2, 3, 17, "e7cb7a")
    b("CeilingSoffit", 320, 15, 690, 32, 61, 12, "4f5861")
    b("SoffitTrim", 320, 31, 690, 3, 24, 13, "343c47")
    for x in (52, 166, 280, 394, 508, 622):
        b("CeilingRecess"+str(x), x, 15, 94, 9, 11, 46, "293442")
        b("CeilingLight"+str(x), x, 15, 85, 4, 11, 48, "c8d7d6")
    for x in (3, 204, 448, 637):
        b("StructuralPier"+str(x), x, 85, 15, 132, 31, 12, "a2b0ac")
        b("PierShadow"+str(x), x+6, 85, 3, 132, 30, 16, "6a7879")
    s.save("LongyangLineTwoWall")


def nanjing():
    s = Set()
    b = s.box
    b("StoneBacking", 320, 77, 704, 177, 25, -45, "8d8273")
    b("LowerStoneCourse", 320, 133, 686, 45, 12, -24, "77746e")
    b("UpperStoneCourse", 320, 53, 686, 108, 14, -25, "b5ad96")
    for y in (39, 57, 75, 93, 111, 126, 143):
        b("StoneJoint"+str(y), 320, y, 686, 2, 12, -14, "918b7c")
    for x in range(16, 646, 38):
        b("ShowJoint"+str(x), x, 74, 1.25, 74, 11, -14, "a29987")
        b("LowJoint"+str(x), x-10, 129, 1.25, 32, 11, -12, "686962")
    b("BaseStoneSkirting", 320, 152, 694, 10, 30, -11, "575a57")
    for x in (30, 172, 391, 622):
        b("WallPier"+str(x), x, 88, 24, 144, 28, 5, "c3ba9e")
        b("WallPierInset"+str(x), x+8, 87, 7, 142, 25, 10, "a29b83")
        b("WallPierFoot"+str(x), x, 147, 28, 11, 33, 10, "777b75")
    b("ExitRecess", 553, 94, 126, 117, 8, -6, "263d4a")
    b("ExitLanding", 553, 73, 118, 40, 8, 1, "5c7c83")
    b("ExitCanopy", 553, 57, 122, 13, 16, 10, "344850")
    b("ExitDirectionHeader", 553, 46, 126, 24, 22, 8, "263a40")
    for x in (487, 616):
        b("PortalJamb"+str(x), x, 105, 10, 103, 28, 14, "606d66")
        b("PortalTrim"+str(x), x, 105, 4, 103, 23, 26, "94a099")
    # Stepped treads rise towards the upper passage. Width and depth follow
    # the clear 2D walking threshold; these pieces carry no collisions.
    for i in range(10):
        y = 149-i*6
        w = 115-i*2
        z = 8-i*2
        b("ExitTread"+str(i), 553, y, w, 7, 16, z, "677e7c" if i%2 else "788987")
        b("ExitNosing"+str(i), 553, y+2, w, 2, 16, z+2, "414e4d")
    b("CentreRail", 553, 110, 3, 73, 6, 16, "a0a912", pitch=18)
    for x in (500, 606):
        b("ExitHandrail"+str(x), x, 110, 5, 74, 8, 14, "b7b3a1",
          pitch=21, roll=-6 if x==500 else 6)
    b("CeilingSoffit", 320, 9, 690, 25, 55, 10, "4c5654")
    b("CeilingMoulding", 320, 23, 690, 4, 29, 21, "a19d84")
    for x in (57, 208, 360, 515):
        b("CeilingMount"+str(x), x, 14, 126, 9, 12, 32, "333f43")
        b("CeilingLamp"+str(x), x, 14, 110, 4, 12, 34, "ded8b1")
    s.save("EastNanjingExitHall")


if __name__ == "__main__":
    longyang()
    nanjing()
