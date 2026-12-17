#!/usr/bin/env python3
"""Write the authored stainless Metro lane model; never used by runtime."""
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "scenes/shared/fare_gate_kit.tscn"
U = 32.0
mat = {}
mesh = {}
body = []


def v3(x, y, z):
    return f"Vector3({x:.5g}, {y:.5g}, {z:.5g})"


def box(name, x, y, w, h, z, depth, color, parent="", angle=0.0, hide=False):
    dims = (w/U,h/U,depth/U)
    q = mesh.setdefault(dims,"Box"+str(len(mesh)))
    m = mat.setdefault(color,"Metal"+str(len(mat)))
    at = v3(x/U,(-22-y)/U,z/U) if not parent else v3(x/U,-y/U,z/U)
    target = "Frame/Render/Assembly" + ("/"+parent if parent else "")
    specs=[f'[node name="{name}" type="MeshInstance3D" parent="{target}"]',
           f"position = {at}", "cast_shadow = 0",
           f'mesh = SubResource("{q}")',
           f'material_override = SubResource("{m}")']
    if angle:
        specs += [f"rotation_degrees = {v3(angle,0,0)}"]
    if hide:
        specs += ["visible = false"]
    body.extend(specs+[""])


def pivot(node,x,y,z):
    body.extend([f'[node name="{node}" type="Node3D" parent="Frame/Render/Assembly"]',
                 "position = "+v3(x/U,(-22-y)/U,z/U), ""])


def unit(name,y,main=False):
    box(name+"Shadow",-1,y+28,64,4,3,15,"35424b")
    box(name+"Foot",-1,y+24,60,8,7,21,"61727c")
    box(name+"Cladding",-2,y+8,59,32,9,24,"8f9ea4")
    box(name+"EndCap",-27,y+8,8,31,13,27,"a6b3b4")
    box(name+"LeadingEdge",-31,y+8,3,30,16,21,"c1cac6")
    box(name+"Panel",-5,y+9,39,23,21,3,"6e8189")
    box(name+"PanelJoin",8,y+9,1.5,21,23,3,"465e6f")
    box(name+"BottomTrim",-2,y+22,51,4,22,4,"5f7887")
    box(name+"BlackPanel",-3,y-8,51,15,21,14,"354d5b",angle=-10)
    box(name+"PadFrame",-27,y-7,17,13,26,9,"586c74",angle=-11)
    box(name+"ContactlessPad",-28,y-7,11,9,31,3,"253f52")
    for i in range(3):
        box(name+"NfcWave"+str(i),-28,y-9+i*2,3+i*2,1,33,3,"7ebeb8")
    box(name+"FareDisplay",8,y-8,17,9,30,4,"1f3445")
    box(name+"FareDisplayLine",8,y-9,11,2,33,4,"7dabc6")
    box(name+"Label",-16,y+13,7,10,23,2,"bdccd0")
    if main:
        box("StatusClosed",-13,y-8,9,3,32,4,"efb365")
        box("StatusOpen",-13,y-8,9,3,32,4,"6df0bb",hide=True)
    else:
        box("NorthStatusClosed",-13,y-8,9,3,32,4,"efb365")
        box("NorthStatusOpen",-13,y-8,9,3,32,4,"6df0bb",hide=True)


def rail(tag,top,bottom):
    box(tag+"Rail",-2,(top+bottom)/2,5,bottom-top,11,15,"9eafb0")
    box(tag+"RailShadow",0,(top+bottom)/2,2,bottom-top,18,5,"637c8c")
    for i,y in enumerate(range(top+7,bottom,24)):
        box(tag+"Box"+str(i),-2,y,12,4,19,16,"4f6673")
        box(tag+"Highlight"+str(i),-3,y-1,11,2,25,8,"afc1c2")


def build():
    rail("North",-93,-63)
    rail("South",35,143)
    unit("NorthHood",-69)
    unit("CardReader",-5,True)
    pivot("NorthLeaf",1,-47,33)
    pivot("SouthLeaf",1,1,33)
    for n,dy in (("NorthLeaf",13.5),("SouthLeaf",-13.5)):
        box("PivotSeat",0,0,12,7,0,10,"4b6269",n)
        box("SwingPanel",0,dy,8,28,1,9,"af674d",n)
        box("SafetyLip",-2,dy,3,27,6,2,"dfa36b",n)
        box("SoftEdge",2,dy,2,27,5,3,"874b42",n)
        box("SignalStripe",0,dy,8,2,6,2,"f3c180",n)
    dst=["[gd_scene format=3]", "",
         '[ext_resource type="Script" path="res://scripts/shared/fare_gate_model.gd" id="Visual"]', ""]
    for color,m in mat.items():
        vals=', '.join(f"{int(color[i:i+2],16)/255:.5f}" for i in (0,2,4))
        dst += [f'[sub_resource type="StandardMaterial3D" id="{m}"]',
                "shading_mode = 0",f"albedo_color = Color({vals}, 1)",""]
    for dims,m in mesh.items():
        dst += [f'[sub_resource type="BoxMesh" id="{m}"]',"size = "+v3(*dims),""]
    dst += [
        '[node name="FareGateModel" type="Node2D"]',
        'texture_filter = 1', 'script = ExtResource("Visual")', '',
        '[node name="Frame" type="SubViewportContainer" parent="."]',
        'offset_left = -72.0', 'offset_top = -162.0',
        'offset_right = 72.0', 'offset_bottom = 118.0',
        'mouse_filter = 2', 'stretch = true', '',
        '[node name="Render" type="SubViewport" parent="Frame"]',
        'own_world_3d = true', 'handle_input_locally = false',
        'transparent_bg = true', 'size = Vector2i(144, 280)',
        'render_target_update_mode = 2', '',
        '[node name="Assembly" type="Node3D" parent="Frame/Render"]', '',
        '[node name="Camera" type="Camera3D" parent="Frame/Render/Assembly"]',
        'position = Vector3(0, 2.5, 17)',
        'rotation_degrees = Vector3(-8.3659, 0, 0)',
        'projection = 1', 'size = 8.75', 'current = true', '',
    ]
    OUT.write_text("\n".join(dst+body))


if __name__ == "__main__":
    build()
