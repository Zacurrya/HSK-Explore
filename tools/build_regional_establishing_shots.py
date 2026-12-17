#!/usr/bin/env python3
"""Optional editor authoring of two regional 3D sets; runtime moves cameras only."""
from pathlib import Path
from random import Random
from build_hsr_station_arrivals import Scene, color, vec, PARENT

ROOT = Path(__file__).resolve().parents[1]


class Landmark(Scene):
    def __init__(self,name):
        super().__init__(name)
        self.primitives={}

    def cylinder(self,name,at,lower,upper,h,col,sides=7,angle=None,scale=None):
        prim=(lower,upper,h,sides)
        key=self.primitives.setdefault(prim,"Cylinder"+str(len(self.primitives)))
        material=self.mats.setdefault(col,"Mat"+str(len(self.mats)))
        self.nodes += [f'[node name="{name}" type="MeshInstance3D" parent="{PARENT}"]',
                       f'position = {vec(*at)}','cast_shadow = 0',f'mesh = SubResource("{key}")',
                       f'material_override = SubResource("{material}")']
        if angle:
            self.nodes += [f"rotation_degrees = {vec(*angle)}"]
        if scale:
            self.nodes += [f"scale = {vec(*scale)}"]
        self.nodes+=[""]

    def mist(self,name,x,y,z,w,h):
        self.nodes +=[f'[node name="{name}" type="MeshInstance3D" parent="{PARENT}"]',
                      f'position = {vec(x,y,z)}','mesh = SubResource("MistQuad")',
                      f'scale = {vec(w,h,1)}','material_override = SubResource("MistMaterial")',
                      'cast_shadow = 0','']

    def sign_and_write(self,slug,folder,title,subheading,sky,sun,duration):
        out=["[gd_scene format=3]","",
             '[ext_resource type="Script" path="res://scripts/shared/hsr_station_arrival.gd" id="Move"]',
             '[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="Font"]','',
             '[sub_resource type="Environment" id="World"]','background_mode = 1',
             f'background_color = {color(sky)}','ambient_light_source = 2',
             f'ambient_light_color = {color("d9e7df" if self.name=="Huangshan" else "e9d0ab")}',
             'ambient_light_energy = 0.8','']
        if self.name=="Huangshan":
            out += ['[sub_resource type="Shader" id="MistShader"]',
                    'code = "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never;',
                    'void fragment() {',
                    '  vec2 p = (UV-vec2(0.5))*2.0;',
                    '  float cloud = (1.0-smoothstep(0.40,1.0,length(p)));',
                    '  ALBEDO = vec3(0.90,0.92,0.89); ALPHA = cloud * 0.24;',
                    '}"','',
                    '[sub_resource type="ShaderMaterial" id="MistMaterial"]',
                    'shader = SubResource("MistShader")','',
                    '[sub_resource type="QuadMesh" id="MistQuad"]',
                    'size = Vector2(1, 1)','']
        for col,mat in self.mats.items():
            out += [f'[sub_resource type="StandardMaterial3D" id="{mat}"]',
                    f'albedo_color = {color(col)}','roughness = 0.87','']
        for dim,key in self.meshes.items():
            out += [f'[sub_resource type="BoxMesh" id="{key}"]',f"size = {vec(*dim)}",""]
        for (lower,upper,h,sides),key in self.primitives.items():
            out += [f'[sub_resource type="CylinderMesh" id="{key}"]',f'bottom_radius = {lower}',
                    f'top_radius = {upper}',f'height = {h}',f'radial_segments = {sides}', 'rings = 1','']
        out += [
            f'[node name="{self.name}FirstView" type="CanvasLayer"]',
            'layer = 65','script = ExtResource("Move")',f'duration = {duration}','',
            '[node name="View" type="SubViewportContainer" parent="."]',
            'anchors_preset = 15','anchor_right = 1.0','anchor_bottom = 1.0',
            'grow_horizontal = 2','grow_vertical = 2',
            'mouse_filter = 0','texture_filter = 1','stretch = true','stretch_shrink = 2','',
            '[node name="Viewport" type="SubViewport" parent="View"]','own_world_3d = true',
            'handle_input_locally = false','size = Vector2i(320, 180)','render_target_update_mode = 2','',
            '[node name="Rig" type="Node3D" parent="View/Viewport"]','',
            f'[node name="WorldEnvironment" type="WorldEnvironment" parent="{PARENT}"]',
            'environment = SubResource("World")','',
            f'[node name="Sun" type="DirectionalLight3D" parent="{PARENT}"]',
            'rotation_degrees = Vector3(-42, -32, 0)',f'light_color = {color(sun)}',
            'light_energy = 1.04','',
        ]+self.nodes
        out += [
            '[node name="LocationPlate" type="ColorRect" parent="."]',
            'offset_left = 17.0','offset_top = 272.0','offset_right = 315.0','offset_bottom = 340.0',
            'mouse_filter = 2','color = Color(0.079, 0.115, 0.15, 0.91)','',
            '[node name="Location" type="Label" parent="."]',
            'offset_left = 30.0','offset_top = 288.0','offset_right = 305.0','offset_bottom = 313.0',
            'mouse_filter = 2','theme_override_fonts/font = ExtResource("Font")',
            'theme_override_font_sizes/font_size = 17',f'text = "{title}"','',
            '[node name="Detail" type="Label" parent="."]',
            'offset_left = 30.0','offset_top = 312.0','offset_right = 305.0','offset_bottom = 333.0',
            'mouse_filter = 2','theme_override_fonts/font = ExtResource("Font")',
            'theme_override_font_sizes/font_size = 11',f'text = "{subheading}"','',
            '[node name="Shade" type="ColorRect" parent="."]',
            'anchors_preset = 15','anchor_right = 1.0','anchor_bottom = 1.0',
            'grow_horizontal = 2','grow_vertical = 2','mouse_filter = 2','color = Color(0, 0, 0, 1)','',
            '[node name="Skip" type="Button" parent="."]',
            'anchors_preset = 3','anchor_left = 1.0','anchor_top = 1.0',
            'anchor_right = 1.0','anchor_bottom = 1.0',
            'offset_left = -102.0','offset_top = -58.0','offset_right = -16.0','offset_bottom = -18.0',
            'grow_horizontal = 0','grow_vertical = 0','theme_override_fonts/font = ExtResource("Font")',
            'theme_override_font_sizes/font_size = 14','text = "Skip"',''
        ]
        p=ROOT/"scenes"/folder/"cinematics"/(slug+".tscn")
        p.parent.mkdir(parents=True,exist_ok=True)
        p.write_text("\n".join(out))


def pine(s,name,x,y,z,scale=1.0,lean=-13):
    s.cylinder(name+"Trunk",(x-.26*scale,y+1.3*scale,z),.19*scale,.085*scale,2.9*scale,
               "5a5243",7,(0,0,lean))
    for i,(dx,h,zoff,a) in enumerate(((-.67,1.74,.05,51),(.45,2.00,-.07,-54),(-.14,2.56,0,23))):
        s.cylinder(name+f"Bough{i}",(x+dx*scale,y+h*scale,z+zoff*scale),.08*scale,.05*scale,.97*scale,
                   "625947",6,(0,0,a))
    for i,(dx,h,zoff,rw) in enumerate(((-1.07,2.2,.14,1),(-.61,2.5,-.14,.98),(.72,2.52,.10,.90),(-.22,3.0,0,.83))):
        s.cylinder(name+f"Foliage{i}",(x+dx*scale,y+h*scale,z+zoff*scale),rw*scale,.34*scale,.49*scale,
                   ("526654","64795c","576e55","6f8265")[i],9,(0,0,lean/3),(.93,1.0,.74))


def peaks(s):
    rng=Random(421)
    for j,(x,z,h,r,angle) in enumerate((
        (-24,-44,22,4.7,8),(-16,-31,23,4.1,-8),(-8,-27,15,3.3,8),(-2,-38,12,3.4,-9),
        (7,-53,20,4.7,-11),(16,-43,26,4.0,12),(23,-36,21,3.7,-7),(31,-62,23,6.1,6),
        (3,-77,34,8.3,-13),(-20,-78,31,6.6,7),(41,-74,30,6.7,-8),(-36,-58,31,6.2,10),
    )):
        shade="859194" if z<-53 else "737f80"
        s.cylinder(f"Peak{j}Shoulder",(x,0.7*h-5,z),r*1.63,r*.8,h*.72,shade,6,(0,7*j,angle))
        s.cylinder(f"Peak{j}Needle",(x-1.1,h*.99-5,z-.54),r*.82,r*.33,h*.61,"889091" if z<-50 else "868a86",6,(0,12*j,angle-2))
        s.cylinder(f"Peak{j}BrokenCrown",(x-1.1,h*1.19-5,z-.5),r*.40,r*.09,h*.29,
                   "9aa09a" if z<-45 else "98968b",5,(0,13*j,angle+6))
        for t in range(4):
            s.cylinder(f"Peak{j}Rib{t}",(x+rng.uniform(-.8,.8)*r,h*rng.uniform(.25,.59),z+r*.62),
                r*rng.uniform(.26,.4),r*rng.uniform(.17,.24),h*rng.uniform(.45,.88),
                rng.choice(("677679","768383","626f72")),5,(0,j*9+t*6,angle+t*2))
        if j in (1,2,5,6):
            pine(s,f"RidgePine{j}",x-.7,h*1.26-5,z-.63,0.38,14 if j%2 else -13)


def huangshan():
    s=Landmark("Huangshan");b=s.box
    s.camera("Camera",(-11,7.9,14),(3.6,7.7,-26),21.3,True)
    s.camera("CameraEnd",(-3,11.6,13),(4.0,8.5,-29),22.5)
    b("CloudSea",(0,-4.9,-59),(172,.58,137),"d0d9d4")
    peaks(s)
    for i,(x,y,z,w,h) in enumerate(((-18,3,-23,42,6),(7,1,-31,54,5),(27,4,-45,53,5),(-27,0,-56,52,9),
                                      (4,5.6,-55,61,6),(8,9,-64,50,5),(-8,9,-34,38,2.5))):
        s.mist(f"CloudRibbon{i}",x,y,z,w,h)
    s.cylinder("ForegroundGranite",(-8.4,-1.4,8.3),11,7.8,8.5,"7f827a",7,(0,15,-8),(1.17,1,.72))
    s.cylinder("RidgeLedge",(-5.4,2.6,6.8),6,4.4,2.0,"96978c",8,(0,-14,-6),(1.35,1,.64))
    s.cylinder("LowerStone",(-13,-1,2.6),4.0,2.2,6.8,"6b746c",6,(0,26,26))
    for n,x,y,z,scale,lean in (("PineFront",-11,3.45,8.4,1.33,12),
                              ("PineEdge",-4.4,3.4,5.54,0.97,-17),
                              ("PineDistant",-16,2.6,4.2,.9,20)):
        pine(s,n,x,y,z,scale,lean)
    for i in range(7):
        b(f"StoneStep{i}",(-4.9+i*.48,3.33+i*.047,10.4),(.58,.27,1.2),"b8b5a7",(0,-8,0))
    for i,x in enumerate((-6.2,-5.0,-3.8,-2.6)):
        b(f"StonePost{i}",(x,3.97,9.66),(.18,1.03,.19),"87918b")
        if i<3:b(f"StoneRail{i}",(x+.62,4.28,9.66),(1.23,.14,.13),"aab0a5")
    s.sign_and_write("huangshan_ridge","chapter_05_huangshan","HUANGSHAN","GRANITE RIDGE / CLOUD SEA","becfd1","ffe6bf",3.4)


def pot(s,name,x,y,z,scale,col):
    s.cylinder(name+"Foot",(x,y+.07*scale,z),.16*scale,.17*scale,.14*scale,col,10)
    s.cylinder(name+"Belly",(x,y+.27*scale,z),.19*scale,.27*scale,.32*scale,col,10)
    s.cylinder(name+"Lip",(x,y+.42*scale,z),.265*scale,.275*scale,.07*scale,"c2c9bb",10)
    s.cylinder(name+"Open",(x,y+.466*scale,z),.213*scale,.213*scale,.012*scale,"536773" if col=="8aa8b6" else "6d6453",10)


def courtyard():
    s=Landmark("Jingdezhen");b=s.box
    s.camera("Camera",(-10.8,6.5,15),(3.1,2.5,-5.5),14.3,True)
    s.camera("CameraEnd",(-5.6,4.25,14.0),(4.4,2.0,-4.5),12.25)
    b("CourtyardGround",(2,-.38,-4.7),(105,.70,70),"a18370")
    for j,z in enumerate(range(-12,18,3)):
        for i,x in enumerate(range(-24,31,4)):
            b(f"BrickPaving{j}_{i}",(x+(j%2)*.65,-.019,z),(3.94,.035,2.96),
              ("ad8b73","b0937e","a9866d","ac8973")[(i*3+j*5)%4])
    for i,(x,w) in enumerate(((-15,10),(-4,12),(8,11),(18,10))):
        b(f"FactoryBlock{i}",(x,3,-10.7),(w,6,4.3),"8c5448")
        b(f"FactoryRim{i}",(x,5.5,-8.43),(w+.18,.31,.36),"996653")
        b(f"RoofPitch{i}",(x,6.47,-10.84),(w+.5,.15,5.5),"4b5352",(-15,0,0))
        b(f"RoofWindow{i}",(x,6.84,-12.6),(w,.48,.25),"84918b")
        b(f"RoofEdge{i}",(x,6.13,-8.37),(w+.48,.18,.33),"4b504d")
        for j,dx in enumerate((-3.15,-.82,1.69,3.7)):
            b(f"WindowFrame{i}_{j}",(x+dx,3.34,-8.48),(1.36,2.48,.19),"b58669")
            b(f"Glazing{i}_{j}",(x+dx,3.34,-8.33),(1.06,2.13,.16),"667775")
            for z,n in ((-.19,0),(.19,1)):
                b(f"WindowMullion{i}_{j}_{n}",(x+dx+z,3.34,-8.21),(.07,2.1,.10),"434f51")
            b(f"FactoryLintel{i}_{j}",(x+dx,4.57,-8.22),(1.48,.23,.26),"744e45")
        for j,y in enumerate((.47,.83,1.23,1.56,1.92,2.24,4.87,5.22)):
            b(f"BrickCourse{i}_{j}",(x,y,-8.53),(w,.065,.15),"755147")
    s.cylinder("OldChimney",(10.8,5.4,-15.3),.98,.56,10.8,"8a5348",10)
    s.cylinder("ChimneyFlaringCap",(10.8,10.68,-15.3),.61,.73,.41,"795344",10)
    s.cylinder("ChimneyCapDark",(10.8,10.92,-15.3),.55,.55,.06,"4b403d",10)
    for i,w in enumerate((.89,.81,.74,.68,.63)):
        s.cylinder(f"ChimneyRing{i}",(10.8,2+i*1.65,-15.3),w,w,.13,"73483e",10)
    for i,(x,z) in enumerate(((-10.3,-2.8),(-3.1,-2.4),(5.45,-1.9),(12.8,-3.2))):
        b(f"StallApron{i}",(x,.64,z),(3.96,1.14,1.56),"795645")
        b(f"StallTop{i}",(x,1.23,z),(4.08,.17,1.66),"c1996b")
        for j,dx in enumerate((-1.71,1.71)):
            b(f"StallPost{i}_{j}",(x+dx,1.86,z-.55),(.14,3.65,.20),"6c4d40")
        b(f"StallAwning{i}",(x,3.49,z-.25),(4.24,.14,1.63),("b08d70","a66857","b99b7d","ac795b")[i],(-10,0,0))
        for j,dx in enumerate((-1.27,-.46,.38,1.13)):
            pot(s,f"Stock{i}_{j}",x+dx,1.31,z+.34+(j%2)*.10,
                (1.28,0.96,1.1,.78)[j],("8aa8b6","ded3b3","c89d79","8aa8b6")[j])
        if i==1 or i==3:
            for j in range(2):
                b(f"Parcel{i}_{j}",(x+1.9+.32*j,.26+.12*j,z+.7),(.6,.52,.53),"af8d63")
    b("StudioLoadingStep",(4,.24,-8.08),(4,.48,1.3),"a7957f")
    for i,x in enumerate((-19,19,23)):
        s.cylinder(f"Planter{i}",(x,.31,-5.7),.46,.61,.62,"826852",8)
        s.cylinder(f"Shrub{i}",(x,.79,-5.7),.61,.29,.81,"778269",8)
    s.sign_and_write("jingdezhen_courtyard","chapter_06_jingdezhen","JINGDEZHEN","CERAMICS DISTRICT / FACTORY COURTYARD","d1b7a3","ffdeb0",3.2)


if __name__=="__main__":
    huangshan()
    courtyard()
