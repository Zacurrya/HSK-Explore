"""Author the Chuansha cinematic and native Longyang Maglev arrival scene.
No generated source runs in-game. Pass --replace to rebuild intentionally.
"""
from argparse import ArgumentParser
from base64 import b64encode
from pathlib import Path
from random import Random
from struct import pack
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CIN = ROOT / "assets/art/cinematics/arrival"
PROP = ROOT / "assets/art/props/maglev_arrival"
SCENES = ROOT / "scenes/chapter_01_arrival"
R = Random(470)
PALE = "#e4d8bf"


def save(img, directory, name):
    directory.mkdir(parents=True, exist_ok=True)
    img.save(directory / f"{name}.png")


def frame():
    w, h = 640, 360
    im = Image.new("RGBA", (w, h), "#192330")
    d = ImageDraw.Draw(im)
    # Oblique interior side window; wide radiused corners and sill read
    # as a proper passenger window without a fixed body or reflection.
    for i, col, radius in [(0,"#20303e",39),(3,"#607884",36),(5,"#98a5a0",32),
                            (8,"#c8c8b4",29),(13,"#e5d8be",24),(15,"#606f72",21),
                            (18,"#20313e",19),(21,"#00000000",17)]:
        d.rounded_rectangle((19+i,22+i,w-20-i,332-i),radius,fill=col)
    d.rectangle((0,0,639,10),fill="#15202d")
    d.line((35,17,605,17),fill="#a3a6a0",width=2)
    d.line((48,335,590,335),fill="#849698",width=3)
    d.line((42,340,594,340),fill="#414f59",width=3)
    for x in (53,625):
        d.line((x,351,x+5,351),fill="#a1aead",width=2)
    d.polygon([(71,94),(118,52),(123,52),(72,100)], fill="#c6d7dc43")
    d.line((82,94,128,51),fill="#dce6e43b",width=3)
    d.polygon([(484,307),(561,229),(587,216),(506,309)],fill="#dfdce823")
    save(im,CIN,"maglev_chuansha_frame")


def landscape():
    w=1260
    im=Image.new("RGB",(w,360))
    d=ImageDraw.Draw(im)
    sky=[(0,(32,36,58)),(55,(62,61,88)),(109,(131,91,111)),(147,(220,157,130)),(167,(156,112,121))]
    for y in range(360):
        i = min(3,next((i for i in range(4) if y <= sky[i+1][0]),3))
        y0,c0=sky[i]; y1,c1=sky[i+1]
        t=max(0,min(1,(2*(y//2)-y0)/(y1-y0)))
        col=tuple(round(v+(u-v)*t) for v,u in zip(c0,c1))
        d.line((0,y,w-1,y),fill=col)
    for x,y,span,deep,col in ((11,79,220,9,"#66546d"),(212,68,122,8,"#5c506b"),
        (386,105,246,7,"#996f7e"),(504,58,193,13,"#555069"),(817,72,135,7,"#65546d"),
        (900,116,154,7,"#b47f84"),(1070,95,186,6,"#8d687c")):
        for j in range(deep):
            start = x+round(abs(j-deep/2)*7)+R.randrange(0,13)
            end = x+span-round(abs(j-deep/2)*12)-R.randrange(0,15)
            if start<end: d.line((start,y+j,end,y+j),fill=col)
    for i in range(21):
        x=R.randrange(w); y=R.randrange(91,146)
        col=R.choice(["#daa48e","#ae7984","#93677d"])
        d.line((x,y,min(x+R.randrange(6,67),w-1),y),fill=col,width=1)
    for x in range(0,w,7):
        hh=R.randint(2,11)
        d.rectangle((x,157-hh,x+8,163),fill="#735d70")
    for x in (93,114,135,159,481,511,560,587,609,783,803,832,853,1046,1082,1105):
        ww=R.randrange(16,31); hh=R.randrange(14,43); y=166-hh
        d.rectangle((x,y,x+ww,173),fill="#554f68")
        d.rectangle((x+2,y-2,x+ww-3,y),fill="#908088")
        d.rectangle((x+ww-7,y+2,x+ww,174),fill="#43475f")
        for xx in range(x+5,x+ww-6,5):
            for yy in range(y+5,170,6):
                if R.random()<.38:
                    d.line((xx,yy,xx+2,yy),fill=R.choice(["#dab293","#bc9691","#88808b"]))
    d.rectangle((0,168,w,216),fill="#4e5a5d")
    # Village roofs and roadside tree belts amongst the outer-Pudong blocks.
    for village in (36,234,417,682,943,1152):
        for n,x in enumerate(range(village,village+81,13)):
            y=R.randrange(158,169); h=R.randrange(5,10)
            d.rectangle((x,y,x+9,y+h),fill=R.choice(["#ba947f","#837885","#b69a89"]))
            d.polygon([(x-1,y+1),(x+4,y-4),(x+12,y+1)],fill=R.choice(["#5c4e62","#815d65","#725464"]))
            d.point((x+3,y+4),fill="#e9bc8e")
            d.point((x+7,y+4),fill="#52616a")
    for x in range(7,w,8):
        if R.random()<.76:
            y=R.randrange(171,185)
            d.rectangle((x,y,x+R.randrange(4,12),y+8),fill=R.choice(["#4e6260","#526865","#485f61"]))
            d.line((x+1,y-1,x+4,y-1),fill="#6c776d")
    for i in range(23):
        x=R.randrange(w); y=R.randrange(159,188); sx=R.randrange(2,5)
        d.rectangle((x,y,x+17*sx,y+1),fill=R.choice(["#777972","#5a6564","#6f7371"]))
    # The S1 runs alongside the guideway in Chuansha. Look south from the
    # westbound carriage: headlamps and taillamps pass in opposite streams.
    d.polygon([(0,205),(w,168),(w,209),(0,270)],fill="#5a5965")
    d.polygon([(0,210),(w,172),(w,181),(0,234)],fill="#353d4c")
    d.polygon([(0,240),(w,184),(w,199),(0,264)],fill="#3c4250")
    for y,col in ((211,"#b28e7c"),(229,"#aaa293"),(241,"#9a9d94"),(260,"#bda996")):
        d.line((0,y,w,round(172+(y-211)*.53)),fill=col,width=2)
        for x in range(13,w,28):
            yy=round(y+(172+(y-211)*.53-y)*x/w)
            d.line((x,yy,x+8,yy),fill="#777e80")
    for x in range(20,w,52):
        y=round(226-48*x/w)
        ht=35-int(x/w*22)
        d.line((x,y,x,y-ht,x+8,y-ht),fill="#4f5360",width=2)
        d.line((x+4,y-ht+1,x+9,y-ht+1),fill="#edbc82",width=2)
        for xx in range(1,7):
            d.line((x+xx,y-ht+3,x+xx,y-ht+3),fill="#987c73")
    for i in range(25):
        x=R.randrange(12,w-32)
        u=R.choice([215,226,245,252]); y=round(u+(172+(u-211)*.53-u)*x/w)
        d.rectangle((x-1,y-1,x+14,y+3),fill="#292f40")
        d.rectangle((x+1,y-3,x+9,y),fill=R.choice(["#666f83","#9d9691","#5d6d70"]))
        glow="#f6d496" if u<230 else "#de7871"
        d.line((x if u<230 else x+13,y+1,x-3 if u<230 else x+15,y+1),fill=glow)
    d.polygon([(0,268),(w,204),(w,360),(0,360)],fill="#364e54")
    for i in range(76):
        x=R.randrange(w); y=R.randrange(256,360)
        ww=R.randint(3,21)
        d.line((x,y,x+ww,y),fill=R.choice(["#405c5d","#4a6261","#3a5659","#30484f"]),width=R.choice([1,2]))
    save(im,CIN,"maglev_chuansha_land")

    im=Image.new("RGBA",(1120,360))
    d=ImageDraw.Draw(im)
    d.polygon([(0,306),(1120,290),(1120,360),(0,360)],fill="#263a44")
    d.line((0,307,1119,291),fill="#3f4a54",width=3)
    d.line((0,314,1119,297),fill="#5e6973",width=4)
    d.line((0,320,1119,303),fill="#262e40",width=4)
    for x in range(37,1120,82):
        y=round(306-16*x/1120)
        d.polygon([(x,y+13),(x+8,y+13),(x+8,355),(x+3,355)],fill="#202c3b")
    for x in (113,317,649,820,973):
        h=R.choice([9,18,22]); y=round(306-16*x/1120)
        d.line((x,y,x,y-h),fill="#65777a",width=2)
        d.rectangle((x-3,y-h,x+4,y-h+3),fill="#c3ae8d")
        d.rectangle((x-1,y-h+1,x+2,y-h+2),fill="#f1cca0")
    save(im,CIN,"maglev_chuansha_guideway")


def architecture():
    im=Image.new("RGBA",(640,232))
    d=ImageDraw.Draw(im)
    # Longyang's elevated station has repeating bowed roof trusses, tall
    # glazing and a track slot lower than the platform. Not a metro tunnel.
    d.rectangle((0,0,639,231),fill="#253b52")
    for y in range(0,155,8):
        d.rectangle((0,y,639,y+7),fill=["#2a3e55","#344963","#405771","#4a5b76","#535f78","#59627a","#60637b"][min(6,y//19)])
    d.rectangle((0,128,639,210),fill="#283b55")
    for x in range(8,640,27):
        h=R.randrange(13,38)
        d.rectangle((x,167-h,x+20,172),fill="#3d4c61")
        for y in range(175-h,162,5):
            for left in (x+4,x+10,x+16):
                if R.random()<.4: d.line((left,y,left+2,y),fill="#a58c81")
    for x in range(-5,640,64):
        d.rectangle((x,73,x+4,191),fill="#64798c")
        d.rectangle((x+4,74,x+6,184),fill="#3c576c")
        d.line((x+7,155,x+58,86),fill="#7f9baa66",width=2)
    for y in (76,103,165,187):
        d.rectangle((0,y,639,y+2),fill="#666f7e")
        d.line((0,y+3,639,y+3),fill="#8c9c9f")
    def arch(base, rise):
        return [(x,round(base-rise*(1.0-((x-320)/320)**2))) for x in range(-8,650,4)]
    for base,rise,shade in [(56,54,"#34485b"),(71,49,"#8395a4"),(90,56,"#b4c0c0"),(111,58,"#5c7185")]:
        pts=arch(base,rise)
        d.line([(x,y+6) for x,y in pts],fill="#293c51",width=9)
        d.line(pts,fill=shade,width=5)
        d.line([(x,y-2) for x,y in pts],fill="#aebdc0",width=1)
    for x in range(0,640,32):
        d.line((x,201,x+10,219),fill="#152638",width=5)
    d.rectangle((0,201,639,208),fill="#405365")
    d.line((0,201,639,201),fill="#8598a1",width=2)
    d.rectangle((0,219,639,225),fill="#233143")
    d.line((0,219,639,219),fill="#677d8b",width=2)
    save(im,PROP,"longyang_arrival_canopy")
    # The paid exit stair opening is intentionally distinct from the
    # boarding doors and is part of the platform's walkable path.
    stairs=Image.new("RGBA",(112,127))
    d=ImageDraw.Draw(stairs)
    d.polygon([(10,20),(103,20),(110,87),(95,111),(18,111),(3,83)],fill="#263748")
    d.rectangle((15,29,97,79),fill="#19283e")
    for i in range(9):
        top=39+i*6
        d.polygon([(16-i,top),(96+i,top),(97+i,top+4),(15-i,top+4)],fill=("#475d70" if i%2 else "#3d5165"))
        d.line((15-i,top+3,97+i,top+3),fill="#879da3")
    for x in (9,103):
        side=1 if x==9 else -1
        d.line((x,99,x,77,x+7*side,27),fill="#465a6b",width=5)
        d.line((x,97,x,77,x+7*side,27),fill="#bdc6bd",width=2)
        d.line((x,97,x+13*side,109),fill="#829996",width=2)
    d.rectangle((10,13,103,32),fill="#264761")
    d.line((10,13,103,13),fill="#7fa5ad")
    d.line((10,32,103,32),fill="#162e41",width=3)
    save(stairs,PROP,"longyang_exit_stairs")
    tactile=Image.new("RGB",(640,9),"#b07a33")
    d=ImageDraw.Draw(tactile)
    for row in range(3):
        for x in range(row*2,640,7):
            d.line((x,1+row*3,x+1,1+row*3),fill="#eeb54c",width=1)
    save(tactile,PROP,"longyang_tactile")



def author_platform():
    ext=[
      ("Script","scripts/chapter_01_arrival/maglev_longyang_platform.gd","Stage"),
      ("PackedScene","scenes/chapter_01_arrival/parts/longyang_transrapid.tscn","Stock"),
      ("Texture2D","assets/art/props/maglev_arrival/longyang_arrival_canopy.png","Canopy"),
      ("Texture2D","assets/art/props/maglev_arrival/longyang_exit_stairs.png","Stairs"),
      ("TileSet","assets/tilesets/shanghai_metro_finishes.tres","Floor"),
      ("Texture2D","assets/art/props/maglev_arrival/longyang_tactile.png","Tactile"),
      ("Texture2D","assets/art/characters/crowds/residents.png","Crowd"),
      ("FontFile","assets/art/ui/fonts/noto_sc.otf","Sign")
    ]
    cards=["[gd_scene format=3]"]
    cards += [f'[ext_resource type="{kind}" path="res://{path}" id="{id}"]' for kind,path,id in ext]
    cards += ['[sub_resource type="RectangleShape2D" id="Edge"]\nsize = Vector2(640, 224)']
    cards += ['[node name="LongyangArrivalPlatform" type="Node2D"]\ntexture_filter = 1\nscript = ExtResource("Stage")\nmetadata/native_region = true\nmetadata/native_chunks = PackedStringArray("native_maglev_arrival")\nmetadata/world_width = 640\nmetadata/world_height = 360\nmetadata/scroll_x = false\nmetadata/native_click_navigation = true']
    for group in ("Environment","NPCs","Collisions","SpawnPoints","Objectives","Exits"):
        cards.append(f'[node name="{group}" type="Node2D" parent="."]')
    def node(name, kind, parent, content=""):
        cards.append(f'[node name="{name}" type="{kind}" parent="{parent}"]\n{content}'.rstrip())
    def sprite(name, parent, x, y, res, extra=""):
        node(name,"Sprite2D",parent,f'position = Vector2({x}, {y})\ncentered = false\ntexture = ExtResource("{res}")\n{extra}')
    def rect(name, parent, x,y,u,v,col):
        node(name,"ColorRect",parent,f'offset_left = {x}.0\noffset_top = {y}.0\noffset_right = {u}.0\noffset_bottom = {v}.0\nmouse_filter = 2\ncolor = Color({", ".join(map(str,col))})')
    def label(name,parent,x,y,u,v,value,size=12):
        node(name,"Label",parent,f'offset_left = {x}.0\noffset_top = {y}.0\noffset_right = {u}.0\noffset_bottom = {v}.0\nmouse_filter = 2\ntheme_override_fonts/font = ExtResource("Sign")\ntheme_override_font_sizes/font_size = {size}\ntheme_override_colors/font_color = Color(0.92,0.95,0.91,1)\ntext = "{value}"\nhorizontal_alignment = 1\nvertical_alignment = 1')
    sprite("GlazedCanopy","Environment",0,0,"Canopy")
    cards.append('[node name="RollingStock" parent="Environment" instance=ExtResource("Stock")]')
    # Main deck starts just below the door sill; there is no walking on the guideway.
    rect("Deck","Environment",0,224,640,360,(.34,.42,.47,1))
    data=bytearray(pack("<h",0))
    for y in range(7,12):
        for x in range(20):
            data.extend(pack("<hhhhhh",x,y,0,(x+3*y)%5,y%3,0))
    node("Paving","TileMapLayer","Environment",f'tile_map_data = PackedByteArray("{b64encode(data).decode()}")\ntile_set = ExtResource("Floor")\ncollision_enabled = false')
    rect("EdgeLip","Environment",0,224,640,228,(.80,.83,.80,1))
    sprite("TactileStrip","Environment",0,232,"Tactile")
    rect("DeckFrontShadow","Environment",0,344,640,360,(.22,.30,.37,1))
    rect("DeckFrontLip","Environment",0,342,640,345,(.53,.66,.67,1))
    sprite("ExitStairs","Environment",516,203,"Stairs")
    label("StairBilingual","Environment",526,217,622,235,"出口  Exit ↓",11)
    rect("StationBoard","Environment",202,31,438,59,(.11,.22,.32,1))
    rect("StationBoardTrim","Environment",202,56,438,59,(.26,.59,.63,1))
    label("StationName","Environment",205,31,435,55,"磁浮  龙阳路  ·  LONGYANG ROAD")
    rect("RailSafeGuard","Environment",25,278,131,281,(.59,.72,.74,1))
    for x in (25,76,129):
        rect("RailPost"+str(x),"Environment",x,277,x+2,301,(.46,.56,.60,1))
    for name, x, y, region in [("StationStaff",156,268,"192, 288"),("TravellerWaiting",488,278,"64, 384")]:
        node(name,"Node2D","NPCs",f'position = Vector2({x}, {y})')
        node("Sprite","Sprite2D","NPCs/"+name,f'position = Vector2(0,-27)\nscale = Vector2(0.5625,0.5625)\ntexture = ExtResource("Crowd")\nregion_enabled = true\nregion_rect = Rect2({region}, 64, 96)')
    node("Guideway","StaticBody2D","Collisions",'position = Vector2(320, 112)')
    node("Shape","CollisionShape2D","Collisions/Guideway",'shape = SubResource("Edge")')
    for name,parent,x,y in [
        ("CarTwoSill","Objectives",320,223),("InDoor","SpawnPoints",320,216),
        ("PlatformLanding","SpawnPoints",320,260),("ToTransfer","Exits",574,324)]:
        node(name,"Marker2D",parent,f'position = Vector2({x}, {y})')
    (SCENES/"maglev_longyang_platform.tscn").write_text("\n\n".join(cards)+"\n")

def author_stock():
    # Same GLBs as airport departure, but do not squash a train doorway
    # simply to fit a whole train on screen. At this viewpoint viewers see
    # the nose during roll-in and one uncompressed bank of windows at berth.
    data = ['[gd_scene format=3]', '[ext_resource type="Script" path="res://scripts/journey/rail_view.gd" id="Track"]']
    pieces = [('PoweredCab','cab','Cab'),('Section2','boarding','Boarding'),('Section3','coach','Coach'),('Section4','section4','Fourth'),('TailSection','tail','Tail')]
    for _,k,id in pieces:
        data.append(f'[ext_resource type="PackedScene" path="res://assets/art/vehicles/rolling_stock/transrapid_{k}.glb" id="{id}"]')
    data.extend([
        '[node name="LongyangTransrapid" type="SubViewportContainer"]\noffset_right = 640.0\noffset_bottom = 360.0\nmouse_filter = 2\ntexture_filter = 1\nscript = ExtResource("Track")',
        '[node name="Render" type="SubViewport" parent="."]\nown_world_3d = true\ntransparent_bg = true\ngui_disable_input = true\nsize = Vector2i(640, 360)\nrender_target_update_mode = 2',
        '[node name="Camera" type="Camera3D" parent="Render"]\nposition = Vector3(13.3333333, 2.4183173, 63.2120538)\nrotation_degrees = Vector3(-9, 0, 0)\nprojection = 1\nsize = 15.0\nfar = 96.0\ncurrent = true',
        '[node name="Maglev" type="Node3D" parent="Render"]'])
    for j,(name,_,id) in enumerate(pieces):
        x = 18.0*j + (18.0 if j==4 else 0)
        extra = ('\nmetadata/door_at = Vector3(17.65, 1.09, 1.85)' if name == 'Section2' else '\nrotation_degrees = Vector3(0, 180, 0)' if j==4 else '')
        data.append(f'[node name="{name}" parent="Render/Maglev" instance=ExtResource("{id}")]\nposition = Vector3({x}, -8.1419071, 0)\nscale = Vector3(0.72, 1.34, 1){extra}')
    (SCENES/"parts/longyang_transrapid.tscn").write_text("\n\n".join(data)+"\n")



if __name__=="__main__":
    p=ArgumentParser(description=__doc__)
    p.add_argument("--replace",action="store_true")
    if (SCENES/"maglev_longyang_platform.tscn").exists() and not p.parse_args().replace:
        p.error("Already authored; use --replace to overwrite intentional edits.")
    frame()
    landscape()
    architecture()
    author_stock()
    author_platform()
