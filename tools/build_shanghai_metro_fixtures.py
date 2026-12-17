#!/usr/bin/env python3
"""Author saved, appearance-only metro fixture meshes; no run-time geometry."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "scenes/shared/metro_fixtures"

PALETTE = {
    "steel_side": "93a3a7", "steel_top": "bcc8ca", "steel_edge": "d6dfd9",
    "steel_dark": "627680", "bearing": "3d5360", "black": "263640",
    "screen": "436d7a", "confirmed": "9edeb4", "held": "e1846f",
    "petrol": "648990", "petrol_edge": "86a1a2", "glass": "87aab2",
    "glass_line": "bdd1cd", "safety": "baa667", "enamel": "a3adab",
}


def linear(s):
    return s / 12.92 if s <= .04045 else ((s + .055) / 1.055) ** 2.4


def color_str(rgb, alpha=1):
    chans = [linear(int(rgb[i:i+2], 16) / 255) for i in (0, 2, 4)]
    return "Color(" + ", ".join(f"{c:.5g}" for c in (*chans, alpha)) + ")"


def vec(values):
    return "Vector3(" + ", ".join(f"{v:.6g}" for v in values) + ")"


class Fixture:
    def __init__(self):
        self.objects = []
        self.meshes = {}
        self.mats = set()

    def box(self, name, position, size, mat, angle=0):
        assert len(size) == 3 and all(v > 0 for v in size)
        key = (size, mat)
        mesh = self.meshes.setdefault(key, f"Mesh{len(self.meshes)+1}")
        self.mats.add(mat)
        self.objects.append((name, position, mesh, angle))

    def write(self, file_name, node_name):
        output = [f"[gd_scene load_steps={1+len(self.mats)+len(self.meshes)} format=3]", ""]
        for mat in sorted(self.mats):
            output.append(f'[sub_resource type="StandardMaterial3D" id="{mat}"]')
            if mat == "glass":
                output.extend(["transparency = 1", "cull_mode = 2", "depth_draw_mode = 2"])
            output.extend(["shading_mode = 0", f"albedo_color = {color_str(PALETTE[mat], .4 if mat == 'glass' else 1)}", ""])
        for (size, mat), key in self.meshes.items():
            output.extend([f'[sub_resource type="BoxMesh" id="{key}"]', f'material = SubResource("{mat}")', f"size = {vec(size)}", ""])
        output.append(f'[node name="{node_name}" type="Node3D"]')
        for name, pos, mesh, tilt in self.objects:
            output.extend(["", f'[node name="{name}" type="MeshInstance3D" parent="."]',
                           f"position = {vec(pos)}", "cast_shadow = 0", f'mesh = SubResource("{mesh}")'])
            if tilt:
                output.append(f"rotation_degrees = Vector3({tilt}, 0, 0)")
        OUT.mkdir(parents=True, exist_ok=True)
        (OUT / (file_name + ".tscn")).write_text("\n".join(output) + "\n")


def gate():
    f = Fixture()
    b = f.box
    # Origin sits flush on the walking floor. +Z is reader/end facing passenger.
    b("AnchoredFoot", (0,.024,0), (.33,.048,.97), "steel_dark")
    b("PlinthStep", (0,.063,0), (.29,.061,.91), "bearing")
    b("BrushedCabinet", (0,.302,-.025), (.28,.433,.866), "steel_side")
    for sign, prefix in ((-1, "Left"), (1, "Right")):
        b(prefix+"Recess", (.144*sign,.285,.049), (.013,.314,.642), "steel_dark")
        b(prefix+"ServiceCover", (.154*sign,.286,.044), (.010,.292,.601), "steel_side")
        b(prefix+"ServiceSeam", (.161*sign,.22,.247), (.008,.143,.014), "bearing")
        b(prefix+"ServiceLatch", (.164*sign,.241,.221), (.011,.024,.018), "steel_top")
        b(prefix+"EndFrame", (.113*sign,.32,.418), (.065,.43,.055), "steel_top")
        b(prefix+"DeckReturn", (.147*sign,.537,-.021), (.031,.045,.829), "steel_edge")
    b("FrontFace", (0,.32,.445), (.21,.427,.038), "steel_dark")
    b("LowerKick", (0,.126,.471), (.226,.084,.017), "steel_top")
    b("RearClosure", (0,.324,-.458), (.249,.396,.038), "steel_dark")
    b("HorizontalDeck", (0,.541,-.026), (.29,.056,.862), "steel_top")
    b("DeckHighlight", (0,.572,-.064), (.254,.013,.668), "steel_edge")
    b("ReaderBezel", (0,.567,.36), (.237,.094,.183), "black", -12)
    b("ReaderDarkGlass", (0,.616,.373), (.174,.012,.128), "screen", -12)
    b("ReaderGlimmer", (0,.620,.34), (.136,.014,.022), "glass_line", -12)
    b("ReaderContactlessPad", (0,.621,.403), (.055,.012,.036), "steel_edge", -12)
    b("StatusInset", (0,.461,.472), (.121,.054,.017), "black")
    b("StatusGreenArrowShaft", (0,.456,.486), (.016,.023,.009), "confirmed")
    b("StatusGreenArrowTip", (0,.472,.486), (.038,.012,.009), "confirmed")
    b("ReturnSensor", (0,.501,-.469), (.096,.037,.018), "black")
    f.write("stainless_gate_shell_3d", "StainlessGateShell")


def bench():
    f = Fixture()
    b = f.box
    for x, side in ((-.62, "Left"),(.62,"Right")):
        b(side+"FloorPad", (x,.024,.002), (.156,.046,.425), "steel_dark")
        b(side+"Support", (x,.178,-.10), (.097,.308,.12), "steel_side")
    b("CrossMember", (0,.253,-.09), (1.57,.06,.097), "steel_dark")
    for i, x in enumerate((-.54, 0, .54), 1):
        part = f"Seat{i}"
        b(part+"Pan", (x,.328,.018), (.486,.042,.38), "petrol")
        b(part+"RolledLip", (x,.337,.208), (.462,.031,.025), "petrol_edge")
        b(part+"Back", (x,.496,-.164), (.479,.295,.049), "petrol", -11)
        b(part+"BackCrown", (x,.646,-.193), (.433,.024,.059), "petrol_edge", -11)
        b(part+"EndSupport", (x,.412,-.15), (.067,.252,.037), "steel_top", -11)
    for i,x in enumerate((-.790,-.270,.270,.79)):
        b("ArmPost"+str(i), (x,.386,.116), (.031,.134,.037), "steel_side")
        b("ArmRest"+str(i), (x,.457,.051), (.046,.036,.251), "steel_top")
    f.write("three_seat_metro_bench_3d", "ThreeSeatMetroBench")


def rail():
    f = Fixture()
    b = f.box
    for side, x in (("Left",-.695),("Right",.695)):
        b(side+"Foot", (x,.017,0), (.138,.034,.135), "steel_dark")
        b(side+"Post", (x,.374,0), (.048,.727,.055), "steel_side")
        b(side+"PostCap", (x,.742,0), (.063,.027,.07), "steel_edge")
    b("TopHandrail", (0,.73,0), (1.402,.054,.073), "steel_top")
    b("GlassSafetyPane", (0,.385,0), (1.34,.636,.024), "glass")
    b("LowGlassChannel", (0,.065,0), (1.395,.051,.057), "steel_dark")
    b("VisualContrastBand", (0,.38,.019), (1.33,.035,.009), "glass_line")
    b("UpperRailGlint", (0,.756,.015), (1.365,.011,.043), "steel_edge")
    f.write("glazed_concourse_railing_3d", "GlazedConcourseRailing")


if __name__ == "__main__":
    gate()
    bench()
    rail()
