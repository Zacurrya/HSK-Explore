"""Author the editable Pearl Gate 1 vestibule and ground-angle camera stage.
Run explicitly; pass --replace to overwrite the saved scene files.
The existing Oriental Pearl GLB is never modified by this authoring script.
"""
from argparse import ArgumentParser
from math import atan2
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GATE = ROOT / "scenes/chapter_02_shanghai/parts/pearl_gate_one.tscn"
FILM = ROOT / "scenes/chapter_02_shanghai/cinematics/pearl_first_approach.tscn"

COLORS = {
    "Lead": (0.24,0.31,0.40),
    "Pearl": (0.78,0.82,0.86),
    "LightSide": (0.58,0.66,0.74),
    "Shadow": (0.15,0.20,0.28),
    "DeepGlass": (0.20,0.35,0.44),
    "GlassLine": (0.57,0.77,0.83),
    "Lamp": (0.94,0.79,0.52),
    "Blush": (0.74,0.35,0.52),
    "Concrete": (0.62,0.61,0.64),
    "Seam": (0.39,0.40,0.47),
    "Plinth": (0.55,0.53,0.53),
    "Leaf": (0.25,0.40,0.42),
    "LightLeaf": (0.37,0.51,0.49),
    "Distant": (0.48,0.55,0.66),
    "DistantGold": (0.63,0.62,0.62),
}


class Tscn:
    def __init__(self, ext, root):
        self.ext = ext
        self.res = []
        self.nodes = [root]
        self.mats = {}
        self.meshes = {}

    def mat(self, key):
        if key not in self.mats:
            col = ", ".join(map(str,COLORS[key]))
            self.res.append(f'''[sub_resource type="StandardMaterial3D" id="{key}"]
albedo_color = Color({col}, 1)
roughness = 0.87
metallic_specular = 0.19
''')
            self.mats[key] = key
        return f'SubResource("{key}")'

    def box(self, name, parent, position, size, color, y_rotation=0):
        if size not in self.meshes:
            mid = "Box" + str(len(self.meshes))
            self.res.append(f'''[sub_resource type="BoxMesh" id="{mid}"]
size = {v(size)}
''')
            self.meshes[size] = mid
        transform = f"rotation = Vector3(0, {y_rotation}, 0)\n" if y_rotation else ""
        self.nodes.append(f'''[node name="{name}" type="MeshInstance3D" parent="{parent}"]
position = {v(position)}
{transform}mesh = SubResource("{self.meshes[size]}")
material_override = {self.mat(color)}
''')

    def shrub(self, name, parent, position, scale, color):
        if "ShrubSphere" not in self.meshes:
            self.meshes["ShrubSphere"] = "Orb"
            self.res.append('''[sub_resource type="SphereMesh" id="Orb"]
radius = 1.0
height = 2.0
radial_segments = 7
rings = 4
''')
        self.nodes.append(f'''[node name="{name}" type="MeshInstance3D" parent="{parent}"]
position = {v(position)}
scale = {v(scale)}
mesh = SubResource("Orb")
material_override = {self.mat(color)}
''')

    def write(self,file):
        file.write_text("[gd_scene format=3]\n\n"+self.ext.rstrip()+"\n\n"+"\n".join(self.res)+"\n"+"\n".join(self.nodes))


def v(three):
    return "Vector3(" + ", ".join(f"{x:g}" for x in three) + ")"


def gate():
    t = Tscn('[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="Font"]',
             '[node name="GateOne" type="Node3D"]\nmetadata/reference = "Street-level Gate 1 interpretation, not a surveyed vestibule."\n')
    t.box("GroundLevel", ".", (0, .55, 82), (30,1.1,16), "Lead")
    for i in range(4):
        t.box(f"GraniteTread{i}", ".", (0,.55+i*.18,89.1-i*1.35), (27.8,1.1+i*.36,2.0), "Pearl")
        t.box(f"ContrastingTreadLine{i}", ".", (0,1.12+i*.36,89.95-i*1.35), (27.9,.12,.20), "Shadow")
    t.box("WarmTintedRecess", ".", (0,5.80,73.35), (24.3,9.8,1.5), "DeepGlass")
    t.box("ShadowedEntranceMat", ".", (0,2.1,79.25), (18.5,.18,9.1), "Shadow")
    t.box("DeepVestibuleFloor", ".", (0,1.22,78.5), (25.1,1.0,11), "Lead")
    t.box("DarkUpperInnerLintel", ".", (0,9.18,77.1), (23.0,.97,9.4), "Shadow")
    for s in [-1,1]:
        name = "West" if s<0 else "East"
        t.box(name+"FoldedSidePanel",".",(s*13.52,5.85,77.8),(1.20,9.7,11.6),"LightSide")
        t.box(name+"BrightGateJamb",".",(s*13.12,6.65,83.07),(1.49,11.3,1.80),"Pearl")
        t.box(name+"InkLine",".",(s*12.23,6.92,83.82),(.24,10.88,.37),"Lead")
        t.box(name+"SoffitStrip",".",(s*6.5,9.25,79.0),(8.8,.11,.29),"Lamp")
        t.box(name+"OpenGlazedDoor",".",(s*8.7,5.8,75.6),(5.2,8.6,.4),"GlassLine",.37*s)
        t.box(name+"DoorInnerPane",".",(s*8.62,5.8,75.87),(4.8,8.16,.11),"DeepGlass",.37*s)
        t.box(name+"SmallHandle",".",(s*6.97,5.23,76.62),(.20,1.06,.29),"Pearl")
    t.box("CappingMetalInBlush",".",(0,12.08,80.78),(30.4,.59,7.9),"Blush")
    t.box("DeepWelcomingCanopy",".",(0,11.00,80.6),(30.20,1.73,8.20),"Pearl")
    t.box("CanopyShadowStrip",".",(0,10.27,84.70),(29.4,.38,.34),"Lead")
    t.box("NumberedEntrancePlaque",".",(0,11.15,84.92),(13.5,1.52,.30),"Shadow")
    t.nodes.append('''[node name="GateOneInscription" type="Label3D" parent="."]
position = Vector3(0, 11.16, 85.1)
modulate = Color(0.92, 0.83, 0.70, 1)
outline_size = 0
font = ExtResource("Font")
font_size = 38
pixel_size = 0.027
text = "GATE 1  /  ENTRY"

[node name="ApproachCentre" type="Marker3D" parent="."]
position = Vector3(0, 0, 90)
''')
    return t


def cinema():
    t = Tscn('''[ext_resource type="Script" path="res://scripts/chapter_02_shanghai/pearl_approach.gd" id="Move"]
[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="Font"]
[ext_resource type="PackedScene" path="res://assets/art/props/shanghai/oriental_pearl.glb" id="Pearl"]
[ext_resource type="PackedScene" path="res://scenes/chapter_02_shanghai/parts/pearl_gate_one.tscn" id="Gate"]
[ext_resource type="Shader" path="res://scripts/chapter_02_shanghai/pearl_silhouette.gdshader" id="Ink"]''',
    '''[node name="PearlFirstApproach" type="CanvasLayer"]
layer = 24
script = ExtResource("Move")
duration = 3.95
''')
    t.res.append('''[sub_resource type="ShaderMaterial" id="InkOverlay"]
shader = ExtResource("Ink")

[sub_resource type="Environment" id="PearlAtmosphere"]
ambient_light_source = 2
ambient_light_color = Color(0.80, 0.83, 0.94, 1)
ambient_light_energy = 0.74

[sub_resource type="Gradient" id="Dusk"]
offsets = PackedFloat32Array(0.0, 0.48, 0.78, 1.0)
colors = PackedColorArray(0.25,0.40,0.61,1, 0.53,0.65,0.77,1, 0.92,0.72,0.69,1, 0.97,0.76,0.63,1)

[sub_resource type="GradientTexture2D" id="PearlSky"]
gradient = SubResource("Dusk")
width = 16
height = 320
fill_to = Vector2(0, 1)
''')
    start = atan2(54-2.3,163)
    end = atan2(119-2.8,179)
    t.nodes.append(f'''[node name="Sky" type="TextureRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
mouse_filter = 2
texture = SubResource("PearlSky")
expand_mode = 1

[node name="View" type="SubViewportContainer" parent="."]
material = SubResource("InkOverlay")
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
texture_filter = 1
stretch = true
mouse_filter = 2

[node name="Viewport" type="SubViewport" parent="View"]
own_world_3d = true
transparent_bg = true
gui_disable_input = true
size = Vector2i(640, 360)
render_target_update_mode = 4

[node name="Rig" type="Node3D" parent="View/Viewport"]

[node name="Camera" type="Camera3D" parent="View/Viewport/Rig"]
position = Vector3(0,2.3,163)
rotation = Vector3({start},0,0)
projection = 0
fov = 66.0
near = 1.35
far = 950.0
current = true
environment = SubResource("PearlAtmosphere")

[node name="CameraEnd" type="Camera3D" parent="View/Viewport/Rig"]
position = Vector3(0,2.8,179)
rotation = Vector3({end},0,0)
projection = 0
fov = 80.0
near = 1.35
far = 950.0

[node name="WarmRiversideSun" type="DirectionalLight3D" parent="View/Viewport/Rig"]
rotation = Vector3(-0.52, -0.48, 0)
light_color = Color(1,0.90,0.82,1)
light_energy = 1.11

[node name="OrientalPearl" parent="View/Viewport/Rig" instance=ExtResource("Pearl")]

[node name="GateOne" parent="View/Viewport/Rig" instance=ExtResource("Gate")]

[node name="Forecourt" type="Node3D" parent="View/Viewport/Rig"]

[node name="LujiazuiLowSilhouettes" type="Node3D" parent="View/Viewport/Rig"]
''')
    fore = "View/Viewport/Rig/Forecourt"
    t.box("SharedGraniteGround",fore,(0,-.70,45),(540,1.4,370),"Concrete")
    for i in range(10):
        z=90+i*8.2
        t.box(f"RecessedTransverseJoint{i}",fore,(0,.035,z),(212,.038,.13),"Seam")
    for j in range(10):
        x=-88+j*19.5
        t.box(f"RecessedLongitudinalJoint{j}",fore,(x,.027,123),(0.15,.033,69),"Seam")
    for side in [-1,1]:
        name="Left" if side<0 else "Right"
        t.box(name+"PavingEdge",fore,(side*15.33,.028,120),(.70,.058,57),"Pearl")
        for j,z in enumerate([117,94,73]):
            t.box(name+f"PlantingBed{j}",fore,(side*38,1.04,z),(20,2.08,9),"Lead")
            t.box(name+f"BedRim{j}",fore,(side*38,2.04,z),(20.4,.46,9.3),"LightSide")
            for k in range(5):
                offset=-7.5+k*3.65
                t.shrub(name+f"ClippedAzalea{j}_{k}",fore,(side*38+offset,2.79+(k%2)*.13,z),(3.3,1.5+(k%3)*.23,3.4),"Leaf" if k%2 else "LightLeaf")
        for z in [97,122]:
            t.box(name+f"SignPostBase{z}",fore,(side*22,.49,z),(1,.98,1),"Lead")
            t.box(name+f"StreetBollard{z}",fore,(side*22,1.02,z),(.62,2.04,.64),"LightSide")
            t.box(name+f"CrownAmberStrip{z}",fore,(side*22,1.90,z),(.74,.25,.76),"Lamp")
    horizon="View/Viewport/Rig/LujiazuiLowSilhouettes"
    for n, (x,z,w,h) in enumerate([(-276,-176,73,55),(-200,-232,42,93),(-163,-201,54,66),(-104,-192,58,40),(120,-211,69,54),(190,-259,42,80),(221,-198,54,97),(282,-177,76,56)]):
        t.box(f"LowCityMass{n}",horizon,(x,h*.5,z),(w,h,32),"Distant" if n%2 else "DistantGold")
        t.box(f"LowCityParapet{n}",horizon,(x,h-.2,z),(w+2.4,1.45,33.4),"LightSide")
        for j in range(2):
            t.box(f"HorizonGlassLine{n}_{j}",horizon,(x,h*(.50+j*.24),z+16.2),(w-4,1.6,.8),"DeepGlass")
    t.nodes.append('''[node name="CaptionBacking" type="ColorRect" parent="."]
offset_left = 17.0
offset_top = 15.0
offset_right = 225.0
offset_bottom = 63.0
mouse_filter = 2
color = Color(0.078, 0.110, 0.18, 0.80)

[node name="Location" type="Label" parent="."]
offset_left = 29.0
offset_top = 21.0
offset_right = 220.0
offset_bottom = 40.0
mouse_filter = 2
theme_override_fonts/font = ExtResource("Font")
theme_override_font_sizes/font_size = 14
theme_override_colors/font_color = Color(1.0, 0.93, 0.80, 1)
text = "ORIENTAL PEARL TOWER"

[node name="Detail" type="Label" parent="."]
offset_left = 29.0
offset_top = 42.0
offset_right = 220.0
offset_bottom = 58.0
mouse_filter = 2
theme_override_fonts/font = ExtResource("Font")
theme_override_font_sizes/font_size = 10
theme_override_colors/font_color = Color(0.83, 0.81, 0.88, 1)
text = "LUJIAZUI  /  468 M"

[node name="Shade" type="ColorRect" parent="."]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
mouse_filter = 2
color = Color(0,0,0,1)

[node name="Skip" type="Button" parent="."]
anchors_preset = 3
anchor_left = 1.0
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_left = -103.0
offset_top = -56.0
offset_right = -15.0
offset_bottom = -14.0
theme_override_fonts/font = ExtResource("Font")
theme_override_font_sizes/font_size = 13
text = "Skip"
''')
    return t


def main():
    ap = ArgumentParser(description=__doc__)
    ap.add_argument("--replace", action="store_true")
    args = ap.parse_args()
    if not args.replace and any(p.exists() for p in [GATE,FILM]):
        ap.error("Existing editable scenes preserved. Use --replace to intentionally regenerate.")
    gate().write(GATE)
    cinema().write(FILM)

if __name__ == "__main__":
    main()
