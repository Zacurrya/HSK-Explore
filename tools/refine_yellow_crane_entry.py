"""One-time Godot editor migration for the west-approach paving and trail signs.

The model and its frame are in build_yellow_crane_exterior.gd. This migration
changes saved TileMapLayer cells, not gameplay, and preserves original NPCs.
"""
import base64
from pathlib import Path
import re
from struct import iter_unpack, pack

ROOT = Path(__file__).resolve().parents[1]
APPROACH = ROOT / "scenes/chapter_07_wuhan/yellow_crane_approach.tscn"
text = APPROACH.read_text()
if "west_entrance_terrace" in text:
    raise SystemExit("The authored west terrace is already in place")


def layer(scene, label, edit):
    at = scene.index(f'[node name="{label}"')
    span = re.search(r'PackedByteArray\("([^"]+)"\)', scene[at:])
    cells = {(x, y): (u, v) for x, y, _, u, v, _ in iter_unpack("<6h", base64.b64decode(span[1])[2:])}
    edit(cells)
    binary = b"\0\0" + b"".join(pack("<6h", x, y, 0, u, v, 0) for (x, y), (u, v) in sorted(cells.items(), key=lambda q:(q[0][1],q[0][0])))
    a, b = span.span(1)
    return scene[:at+a]+base64.b64encode(binary).decode()+scene[at+b:]


def paving(cells):
    for (x,y) in cells:
        salt=(x*13+y*17+x*y*7)%10
        variation=int(salt>=5)
        if y < 3:
            continue
        # The floor is a legible route in shades, with planted slopes on existing non-walkable blocks.
        if x<2 or x>29 or y>=21 or (4<=x<=5 and 5<=y<=7) or (9<=x<=11 and 8<=y<=9):
            t=(2+variation,0)
        elif ((x in range(20,23) and 8<=y<=11) or (x in range(26,30) and 8<=y<=11)
              or (x in range(9,14) and y==14) or (x in range(11,14) and 17<=y<=18)):
            t=(2+variation,0)
        elif (23<=x<=25 and 8<=y<=14) or (21<=x<=25 and y in (13,14)) or (16<=x<=24 and 18<=y<=19):
            # Warmer sandstone bands meet the west stairs. No pale blank plaza.
            t=((8 if salt<3 else 10)+variation,0)
        elif 19<=x<=28 and y in (4,5,6,7):
            t=(10+variation,0)
        elif y in (7,12,15,16,19) or x in (7,8,18,19,27,28):
            t=((12 if x in (7,8,18,19,27,28) else 4)+variation,0)
        else:
            t=((4 if salt!=2 else 10)+variation,0)
        cells[(x,y)]=t


def trim(cells):
    for x,y in [(x,y) for x in range(19,30) for y in range(7,15)]:
        cells.pop((x,y),None)
    for x,y in [(21,8),(21,10),(21,11),(27,8),(27,10),(27,11)]:
        cells[(x,y)]=(6+(x+y)%3,3)
    for x in (22,26):
        for y in (11,13):
            cells[(x,y)]=(12+((x+y)%2)*2,3)
    for x in (23,24,25):
        cells[(x,12)]=(14 if x!=24 else 13,3)


text = layer(text,"WuhanPaving",paving)
text = layer(text,"WuhanStepsAndVerge",trim)
text = text.replace('metadata/snake_hill_landscape_v2 = true','metadata/snake_hill_landscape_v2 = true\nmetadata/west_entrance_terrace = true')
text = text.replace('position = Vector2(912, 144)\nmetadata/destination = "yellow_crane_floor_01"',
                    'position = Vector2(772, 295)\nmetadata/destination = "yellow_crane_floor_01"')
# Keep the collision lip to either side short of the new foot stair.
text = text.replace('size = Vector2(196, 60)','size = Vector2(158, 59)')
text = text.replace('position = Vector2(772, 252)\ncollision_layer = 1','position = Vector2(772, 235)\ncollision_layer = 1')
p = text.index('[node name="EastCourtyardCanopy"')
new = []
for name, x, y, message, size in [
    ("WestDoorDirection", 566, 356, "FRONT STAIRS  ↗", 12),
    ("GardenGateLabel", 877, 151, "RIDGE GATE", 9),
    ("StupaPlaceLabel", 575, 161, "SHENGXIANG STUPA", 9),
]:
    new.append(f'''[node name="{name}" type="Label" parent="Environment"]
offset_left = {x}.0
offset_top = {y}.0
mouse_filter = 2
theme_override_fonts/font = ExtResource("2_g6yfx")
theme_override_font_sizes/font_size = {size}
theme_override_colors/font_color = Color(0.938, 0.866, 0.688, 1)
theme_override_colors/font_outline_color = Color(0.203, 0.190, 0.177, 1)
theme_override_constants/outline_size = 4
text = "{message}"

''')
text=text[:p]+''.join(new)+text[p:]
APPROACH.write_text(text)
