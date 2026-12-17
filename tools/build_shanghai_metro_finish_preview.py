#!/usr/bin/env python3
"""Bake a non-production, editable composition for testing station materials."""
from base64 import b64encode
from math import cos, radians, sin
from pathlib import Path
from struct import pack

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "tests/fixtures/shanghai_metro_finishes_preview.tscn"


def cell_bytes(cells):
    return b64encode(b"\0\0" + b"".join(pack("<6h", x, y, 0, tx, ty, 0)
                                        for (x, y), (tx, ty) in sorted(cells.items()))).decode()


def main():
    text = ['[gd_scene load_steps=7 format=3]', '',
            '[ext_resource type="TileSet" path="res://assets/tilesets/shanghai_metro_finishes.tres" id="Finish"]',
            '[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="Noto"]',
            '[ext_resource type="Texture2D" path="res://assets/art/characters/crowds/residents.png" id="Person"]',
            '[ext_resource type="PackedScene" path="res://scenes/shared/metro_fixtures/stainless_gate_shell_3d.tscn" id="Gate"]',
            '[ext_resource type="PackedScene" path="res://scenes/shared/metro_fixtures/three_seat_metro_bench_3d.tscn" id="Bench"]',
            '[ext_resource type="PackedScene" path="res://scenes/shared/metro_fixtures/glazed_concourse_railing_3d.tscn" id="Rail"]',
            '', '[node name="MetroFinishesPreview" type="Node2D"]', 'texture_filter = 1',
            '', '[node name="Composition" type="Node2D" parent="."]']

    def rect(name, x, y, w, h, palette):
        color = ", ".join(f"{c/255:.5f}" for c in bytes.fromhex(palette))
        text.extend(["", f'[node name="{name}" type="ColorRect" parent="Composition"]', f"offset_left = {x}.0",
                     f"offset_top = {y}.0", f"offset_right = {x+w}.0", f"offset_bottom = {y+h}.0",
                     "mouse_filter = 2", f"color = Color({color}, 1)"])

    def label(name, x, y, w, h, value, size, palette="edf0e3", parent="Composition"):
        color = ", ".join(f"{c/255:.5f}" for c in bytes.fromhex(palette))
        text.extend(["", f'[node name="{name}" type="Label" parent="{parent}"]', f"offset_left = {x}.0",
                     f"offset_top = {y}.0", f"offset_right = {x+w}.0", f"offset_bottom = {y+h}.0",
                     "mouse_filter = 2", 'theme_override_fonts/font = ExtResource("Noto")',
                     f"theme_override_font_sizes/font_size = {size}", f"theme_override_colors/font_color = Color({color}, 1)",
                     f'text = "{value}"'])

    def layer(name, cells):
        text.extend(["", f'[node name="{name}" type="TileMapLayer" parent="Composition"]',
                     f'tile_map_data = PackedByteArray("{cell_bytes(cells)}")', 'tile_set = ExtResource("Finish")'])

    rect("Background", 0, 0, 740, 380, "24383e")
    rect("MatteEnamel", 0, 54, 740, 129, "b4c0b7")
    rect("LowWall", 0, 156, 740, 30, "899c94")
    for i, x in enumerate(range(38, 680, 48)):
        rect(f"WallSeal{i}", x, 54, 1, 102, "a2afa5")
    rect("Ceiling", 0, 15, 740, 33, "586c71")
    for i,x in enumerate(range(22, 640, 144)):
        rect(f"ShadowSlot{i}", x, 25, 104, 7, "3a4f55")
        rect(f"LightBar{i}", x+3, 26, 98, 4, "dbdbcd")
    rect("Skirting", 0, 159, 740, 9, "677e77")

    floor = {}
    for y in range(5, 12):
        for x in range(24):
            material = 0 if x < 9 else 1 if x >= 10 else 2
            random = (x * 7 + y * 11 + x*y) % 5
            joint_x, joint_y = x % 3 == 0 and x != 9, y % 3 == 2
            floor[x, y] = (7 if joint_x and joint_y else 6 if joint_x else 5 if joint_y else random, material)
    layer("WalkableStone", floor)
    guide = {(x, 9): (0, 4) for x in range(1, 18)}
    guide[1, 9] = (11, 4)
    guide[5, 9] = (9, 4)
    guide[5, 8] = (1, 4)
    guide[5, 7] = (11, 4)
    guide[12, 9] = (9, 4)
    guide[12, 8] = (1, 4)
    guide[12, 7] = (1, 4)
    guide[12, 6] = (11, 4)
    guide[17, 9] = (5, 4)
    guide[17, 8] = (1, 4)
    guide[17, 7] = (11, 4)
    layer("TactileNetwork", guide)
    setback = {(x, 6): (0, 5) for x in range(14, 22)}
    setback.update({(14, 6): (1, 5), (17, 6): (3, 5), (18, 6): (4, 5), (21, 6): (2, 5),
                    (18, 7): (5, 5), (18, 8): (8, 5)})
    layer("SetbackAndQueue", setback)

    for name, x, y, w, h in (("BenchContact",87,183,134,5),("FirstReaderContact",254,215,38,7),
                             ("SecondReaderContact",342,215,38,7),("RailContact",452,185,119,4)):
        rect(name, x, y, w, h, "6c7b76")

    rect("HallBoard", 25, 63, 212, 66, "263944")
    rect("LineTwoBadge", 35, 72, 30, 21, "88a650")
    label("LineTwo", 44, 73, 30, 19, "2", 14, "1e3028")
    label("HallLabel", 75, 69, 152, 26, "站厅  ·  Concourse", 16)
    label("HallDirection", 35, 99, 201, 25, "售票 / Tickets  ←", 13, "e4e9d5")
    rect("TransferBoard", 365, 64, 250, 66, "263944")
    rect("LineTenBadge", 375, 73, 31, 21, "b09abb")
    label("LineTen", 382, 73, 31, 19, "10", 14, "242839")
    label("TransferLabel", 417, 70, 188, 25, "换乘  ·  Transfer  →", 15)
    label("TransferDestination", 377, 98, 229, 25, "无障碍电梯 / Lift  →", 13, "e4e9d5")

    text.extend(["", '[node name="Stage" type="SubViewportContainer" parent="."]', 'z_index = 1', 'offset_right = 640.0',
                 'offset_bottom = 360.0', 'mouse_filter = 2', "",
                 '[node name="Render" type="SubViewport" parent="Stage"]', 'size = Vector2i(640, 360)',
                 'transparent_bg = true', 'own_world_3d = true', 'handle_input_locally = false', 'render_target_update_mode = 4', "",
                 '[node name="Camera" type="Camera3D" parent="Stage/Render"]'])
    C, S = cos(radians(30)), sin(radians(30))
    text.extend([f'transform = Transform3D(1, 0, 0, 0, {C:.7f}, {S:.7f}, 0, {-S:.7f}, {C:.7f}, 0, {8*S:.7f}, {8*C:.7f})',
                 'projection = 1', 'current = true', 'size = 4.5'])
    for name, res, pos, rot in [
        ("Bench", "Bench", (-2.08,0,.17), 6),
        ("ReaderWest", "Gate", (-.58,0,.58), -8),
        ("ReaderEast", "Gate", (.50,0,.58), -8),
        ("GlazedRailWest", "Rail", (2.36,0,.06), 0),
        ("GlazedRailReturn", "Rail", (3.13,0,.445), 90),
    ]:
        text.extend(["", f'[node name="{name}" parent="Stage/Render" instance=ExtResource("{res}")]',
                     f"position = Vector3{pos}"])
        if rot:
            text.append(f"rotation_degrees = Vector3(0, {rot}, 0)")

    for i, (x, y, src) in enumerate(((226, 254, (64, 384)), (482, 253, (0, 384)))):
        text.extend(["", f'[node name="TravellerScale{i}" type="Sprite2D" parent="."]', 'z_index = 2',
                     f'position = Vector2({x}, {y-30})', 'scale = Vector2(0.625, 0.625)',
                     'texture = ExtResource("Person")', 'region_enabled = true',
                     f'region_rect = Rect2({src[0]}, {src[1]}, 64, 96)'])

    text.extend(["", '[node name="Note" type="Label" parent="."]', 'z_index = 3',
                 'offset_left = 14.0', 'offset_top = 333.0', 'offset_right = 491.0', 'offset_bottom = 353.0',
                 'theme_override_fonts/font = ExtResource("Noto")', 'theme_override_font_sizes/font_size = 11',
                 'theme_override_colors/font_color = Color(0.11, 0.19, 0.21, 1)',
                 'text = "STYLE SAMPLE   •   flush floor + wayfinding + live fixture depth"', ''])
    TARGET.write_text("\n".join(text))


if __name__ == "__main__":
    main()
