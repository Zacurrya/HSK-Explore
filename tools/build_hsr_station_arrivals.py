#!/usr/bin/env python3
"""Author the two live, offline high-speed station film sets.
The fuxing models are imported instances, not regenerated or duplicated here.
Only run explicitly when reauthoring the checked-in cinematic scenes.
"""
from math import cos, sin, radians, sqrt
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOCATIONS = {
    "Hongqiao": ("chapter_02_shanghai", "hongqiao_arrival", "HONGQIAO RAILWAY STATION",
                 "SHANGHAI  /  DEPARTURES"),
    "Suzhou": ("chapter_03_suzhou", "suzhou_station_arrival", "SUZHOU RAILWAY STATION",
               "SUZHOU  /  OLD CITY NORTH"),
}
VEHICLES = "res://assets/art/vehicles/rolling_stock/"
PARENT = "View/Viewport/Rig"


def vec(*xyz):
    return "Vector3(" + ", ".join(f"{n:.6g}" for n in xyz) + ")"


def normalize(a):
    d=sqrt(sum(x*x for x in a))
    return tuple(x/d for x in a)


def cross(a,b):
    return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])


def camera_basis(eye,target):
    z=normalize(tuple(a-b for a,b in zip(eye,target)))
    x=normalize(cross((0,1,0),z))
    y=cross(z,x)
    # Godot scene text serializes the three Basis rows, not columns.
    values=tuple(axis[i] for i in range(3) for axis in (x,y,z))+eye
    return "Transform3D("+", ".join(f"{v:.7g}" for v in values)+")"


def color(hex_rgb):
    return "Color("+", ".join(f"{int(hex_rgb[i:i+2],16)/255:.6g}" for i in (0,2,4))+", 1)"


class Scene:
    def __init__(self,name):
        self.name=name
        self.meshes={}
        self.mats={}
        self.nodes=[]

    def box(self,name,at,dim,col,angles=None):
        mid=self.mats.setdefault(col,"Mat"+str(len(self.mats)))
        shape=self.meshes.setdefault(dim,"Box"+str(len(self.meshes)))
        self.nodes += [f'[node name="{name}" type="MeshInstance3D" parent="{PARENT}"]',
                       f'position = {vec(*at)}', f'mesh = SubResource("{shape}")',
                       f'material_override = SubResource("{mid}")','cast_shadow = 0']
        if angles:
            self.nodes += [f'rotation_degrees = {vec(*angles)}']
        self.nodes.append("")

    def camera(self,n,eye,target,size,current=False):
        self.nodes += [f'[node name="{n}" type="Camera3D" parent="{PARENT}"]',
                       'projection = 1',f'size = {size}',f'transform = {camera_basis(eye,target)}',
                       f'current = {"true" if current else "false"}','']

    def stock(self,start,end):
        self.nodes += [f'[node name="TrainStop" type="Marker3D" parent="{PARENT}"]',
                       'position = '+vec(end,0.04,0),'',
                       f'[node name="Fuxing" type="Node3D" parent="{PARENT}"]',
                       'position = '+vec(start,0.04,0),'']
        for i,name in enumerate(("Cab","Coach","Boarding","Coach")):
            use=name if name!="Coach" or i==1 else "CoachRear"
            self.nodes += [f'[node name="{use}" parent="{PARENT}/Fuxing" instance=ExtResource("{name}")]',
                           'position = '+vec(25*i,0,0),'']

    def make(self):
        warm=self.name=="Suzhou"
        folder,slug,title,caption=LOCATIONS[self.name]
        names=("Cab","Coach","Boarding")
        env= "91a5b1" if not warm else "bcad9c"
        ambient= "c7d5dd" if not warm else "e2d1b7"
        out=["[gd_scene format=3]","",
             '[ext_resource type="Script" path="res://scripts/shared/hsr_station_arrival.gd" id="CameraMotion"]',
             '[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="TitleFont"]',""]
        for n in names:
            out += [f'[ext_resource type="PackedScene" path="{VEHICLES}cr400af_{n.lower()}.glb" id="{n}"]']
        out += ["",'[sub_resource type="Environment" id="Atmosphere"]','background_mode = 1',
                f'background_color = {color(env)}','ambient_light_source = 2',
                f'ambient_light_color = {color(ambient)}','ambient_light_energy = 0.76','']
        for col,k in self.mats.items():
            out += [f'[sub_resource type="StandardMaterial3D" id="{k}"]',
                    'shading_mode = 0',f'albedo_color = {color(col)}','']
        for dims,k in self.meshes.items():
            out += [f'[sub_resource type="BoxMesh" id="{k}"]',f'size = {vec(*dims)}','']
        out += [f'[node name="{self.name}HSRArrival" type="CanvasLayer"]',
                'layer = 65','script = ExtResource("CameraMotion")',
                'duration = 3.8' if not warm else 'duration = 4.1','',
                '[node name="View" type="SubViewportContainer" parent="."]',
                'anchors_preset = 15','anchor_right = 1.0','anchor_bottom = 1.0',
                'grow_horizontal = 2','grow_vertical = 2',
                'mouse_filter = 0','texture_filter = 1','stretch = true','stretch_shrink = 2','',
                '[node name="Viewport" type="SubViewport" parent="View"]',
                'own_world_3d = true','handle_input_locally = false',
                'size = Vector2i(320, 180)','render_target_update_mode = 2','',
                f'[node name="Rig" type="Node3D" parent="View/Viewport"]','',
                f'[node name="WorldEnvironment" type="WorldEnvironment" parent="{PARENT}"]',
                'environment = SubResource("Atmosphere")','',
                f'[node name="Sun" type="DirectionalLight3D" parent="{PARENT}"]',
                'rotation_degrees = Vector3(-42, -39, 0)',
                'light_energy = 1.14',
                f'light_color = {color("ffe6bd" if warm else "e9f5ff")}', '']
        out += self.nodes
        out += [
            '[node name="TitleBack" type="ColorRect" parent="."]',
            'offset_left = 17.0','offset_top = 13.0','offset_right = 386.0','offset_bottom = 78.0',
            'mouse_filter = 2','color = Color(0.075, 0.12, 0.17, 0.91)','',
            '[node name="Destination" type="Label" parent="."]',
            'offset_left = 31.0','offset_top = 27.0','offset_right = 376.0','offset_bottom = 51.0',
            'mouse_filter = 2','theme_override_colors/font_color = Color(0.97, 0.95, 0.87, 1)',
            'theme_override_fonts/font = ExtResource("TitleFont")','theme_override_font_sizes/font_size = 17',
            f'text = "{title}"','',
            '[node name="Context" type="Label" parent="."]',
            'offset_left = 31.0','offset_top = 51.0','offset_right = 376.0','offset_bottom = 67.0',
            'mouse_filter = 2','theme_override_colors/font_color = Color(0.76, 0.84, 0.82, 1)',
            'theme_override_fonts/font = ExtResource("TitleFont")','theme_override_font_sizes/font_size = 10',
            f'text = "{caption}"','',
            '[node name="Shade" type="ColorRect" parent="."]',
            'anchors_preset = 15','anchor_right = 1.0','anchor_bottom = 1.0',
            'grow_horizontal = 2','grow_vertical = 2','mouse_filter = 2',
            'color = Color(0, 0, 0, 1)','',
            '[node name="Skip" type="Button" parent="."]',
            'anchors_preset = 3','anchor_left = 1.0','anchor_top = 1.0','anchor_right = 1.0','anchor_bottom = 1.0',
            'offset_left = -105.0','offset_top = -57.0','offset_right = -16.0','offset_bottom = -17.0',
            'grow_horizontal = 0','grow_vertical = 0','theme_override_fonts/font = ExtResource("TitleFont")',
            'theme_override_font_sizes/font_size = 14','text = "Skip"','',
        ]
        d=ROOT/"scenes"/folder/"cinematics"
        d.mkdir(parents=True,exist_ok=True)
        (d/(slug+".tscn")).write_text("\n".join(out))


def ground(s,warm):
    b=s.box
    b("Foundation",(39,-0.69,0),(235,1.0,85),"788783" if warm else "69757d")
    for i,z in enumerate((0,-9,11)):
        b(f"TrackBed{i}",(38,-.31,z),(206,.56,3.2),"555f62")
        for j,side in enumerate((-.72,.72)):
            b(f"Rail{i}Side{j}",(37,.05,z+side),(209,.16,.09),"909899")
        for j,x in enumerate(range(-47,113,3)):
            b(f"Sleeper{i}Piece{j}",(x,-.085,z),(.31,.22,2.32),"757f7e")
        b(f"Recess{i}",(37,-.23,z),(206,.12,1.1),"48575a")
    for i,z in enumerate((4.44,-4.88)):
        b(f"Platform{i}",(39,.31,z),(203,1.46,5.43),"a7a9a1" if warm else "959f9e")
        edge=z-2.61 if i==0 else z+2.61
        b(f"TactileBand{i}",(39,1.05,edge),(203,.06,.27),"bda45d" if warm else "cfb566")
        b(f"PlatformApron{i}",(39,1.046,edge+(.41 if i==0 else -.41)),(203,.04,.57),"bdbfae")
        for j,x in enumerate(range(-42,113,4)):
            b(f"PlatformJoint{i}Block{j}",(x,1.047,z),(.06,.024,5.16),"87918d")


def supports(s,warm):
    b=s.box
    metal="79868a" if warm else "919fa4"
    shadow="66757c" if warm else "647680"
    stripe="c7c0aa" if warm else "bac9ca"
    # Tall clear sightlines: the camera looks past the nearby platform from a diagonal,
    # so the load-bearing roof supports are on the far island.
    for i,x in enumerate(range(-36,105,14)):
        b(f"Column{i}",(x,3.9,-4.8),(.74,6.7,.65),metal)
        b(f"ColumnSide{i}",(x+.32,3.9,-4.8),(.14,6.7,.62),shadow)
        b(f"ColumnFoot{i}",(x,1.35,-4.8),(1.13,.50,.81),"72847e")
        b(f"LongCanopyCap{i}",(x,7.2,-2.5),(1.1,.74,7.9),shadow)
        b(f"LitCanopyBeam{i}",(x,7.14,-3.12),(.65,.29,6.6),stripe)
        if warm:
            b(f"RoofBraceWest{i}",(x-1.2,6.48,-4.8),(3,.16,.38),shadow,(0,0,24))
            b(f"RoofBraceEast{i}",(x+1.2,6.48,-4.8),(3,.16,.38),shadow,(0,0,-24))
        else:
            b(f"YBeamLeft{i}",(x-1.4,6.58,-4.8),(3.3,.16,.48),metal,(0,0,-27))
            b(f"YBeamRight{i}",(x+1.4,6.58,-4.8),(3.3,.16,.48),metal,(0,0,27))
        b(f"CableMast{i}",(x,3.39,-1.6),(.15,7.4,.15),"657879")
        b(f"CatenaryArm{i}",(x,6.08,-.84),(.14,.15,1.80),"798984")
    b("OverheadWire",(29,5.7,0),(156,.034,.045),"586664")
    b("BeamSpine",(32,7.37,-4.8),(161,.38,.55),shadow)
    face_z = -2.2 if warm else 1.49
    b("CanopyFascia",(33,7.45,face_z),(164,.31,.11),metal)
    b("CanopyRoof",(36,7.61,-5.8 if warm else -4.6),
      (168,.30,7.2 if warm else 12.13),"54676d" if warm else "839599")
    b("CanopyLips",(36,7.78,face_z),(168,.09,.09),stripe)
    for x in (-35,-11,14,38,63):
        b(f"PlatformBoard{str(x).replace('-','M')}",(x,3.91,-4.36),(2.97,.41,.10),"35506b")
        b(f"PlatformBoardStripe{str(x).replace('-','M')}",(x,3.81,-4.28),(2.72,.07,.06),"c4ab71")


def districts(s,warm):
    b=s.box
    if not warm:
        b("HallRearGlass",(34,4.23,-21.6),(186,8.5,1.2),"738c9c")
        b("HallWindowBounce",(34,6.76,-20.96),(186,2,.15),"94a9ae")
        b("HallDeckShadow",(34,1.06,-20.97),(186,3.2,.57),"5d727e")
        for i,x in enumerate(range(-59,125,6)):
            b(f"RearMullion{i}",(x,4.4,-20.79),(.14,8.4,.19),"a8babb")
            b(f"UpperHallTruss{i}",(x,8.88,-20.45),(5.8,.32,.42),"8d9fa3",(0,0,9 if i%2==0 else -9))
        b("TerminalOverhang",(35,8.87,-19.3),(186,.40,6.9),"748f99")
        for i,x in enumerate(range(-50,120,19)):
            b(f"Shed{i}",(x,2.0,-29),(16,4.1,5.5),"8d9c9a")
    else:
        # Echo the real Old City station's white walls, dark diamond roofs and
        # large modern glazing; this is a compressed view across the platforms.
        b("StationWalls",(37,3.8,-22.6),(170,7.1,2.8),"ddd9c7")
        b("StationRoof",(37,7.05,-22.6),(170,1.1,3.7),"475b60")
        for i,x in enumerate(range(-43,119,9)):
            b(f"WhiteBay{i}",(x,4.1,-21.18),(8.0,5.8,.3),"cacbbb")
            b(f"ModernGlass{i}",(x,4.1,-20.96),(7.12,4.5,.25),"7c969b")
            for j,(dx,dy,angle) in enumerate(((-1.45,1,35),(1.45,1,-35),(-1.45,-1,-35),(1.45,-1,35))):
                b(f"Rhombus{i}Leg{j}",(x+dx,4.2+dy,-20.76),(3.5,.09,.15),"d3d3bf",(0,0,angle))
            b(f"Gable{i}Left",(x-2.1,7.77,-22.36),(4.8,.15,4.0),"3f5057",(0,0,18))
            b(f"Gable{i}Right",(x+2.1,7.77,-22.36),(4.8,.15,4.0),"344950",(0,0,-18))
            b(f"TreeBase{i}",(x-.9,.81,-16.5),(.35,1.9,.35),"696958")
            b(f"TreeCrown{i}",(x-.9,2.4,-16.5),(1.7+(i%3)*.21,1.7,1.6),"758779" if i%2 else "667f72")


def author(name):
    s=Scene(name)
    warm=name=="Suzhou"
    if warm:
        s.camera("Camera",(-23,9.2,22),(11,3.4,0),17.9,True)
        s.camera("CameraEnd",(-16,8.6,24),(9,3.35,0),17.2)
        s.stock(35,-10)
    else:
        s.camera("Camera",(-27,15.8,30),(14,3.15,0),21.4,True)
        s.camera("CameraEnd",(-21,13.7,28),(14,3.0,0),19.9)
        s.stock(41,-9.0)
    ground(s,warm)
    supports(s,warm)
    districts(s,warm)
    s.make()


if __name__ == "__main__":
    for name in LOCATIONS:
        author(name)
