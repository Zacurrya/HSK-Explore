"""Bake original 32 px stonework and an editable Suzhou alley. Python + Pillow."""
from pathlib import Path
from base64 import b64encode
from struct import pack
from random import Random
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
WORLD = (1152,640)
R = Random(934)
K = "suzhou_noodle_alley"
ATLAS = f"assets/art/tilesets/{K}.png"
KIT = f"assets/tilesets/{K}.tres"
SCENE = f"scenes/chapter_03_suzhou/day_{K}.tscn"
P = 32


def stone(i):
    im=Image.new("RGBA",(32,32),"#4f5049")
    d=ImageDraw.Draw(im)
    for row in range(2):
        y=row*16
        base=("#8f8a78","#a19a85","#8c8a7d","#9b927e","#99947f","#888777")
        a=(0, 32) if row==0 else (0,16,32)
        for x,w in zip(a,a[1:]):
            d.rectangle((x+(x>0),y+1,w-1,y+15),fill=base[(i+row+x)%len(base)])
            d.line((x+1,y+1,w-2,y+1),fill="#b1a88f")
            for _ in range((w-x)*2):
                a,b=R.randrange(x,w),R.randrange(y+2,y+16)
                d.point((a,b),fill=R.choice(("#a6a18c","#91907e","#78796c","#b6ab94")))
    if i in (4,5):
        for _ in range(24):
            x,y=R.randrange(4,28),R.randrange(8,25)
            d.line((x,y,x+2,y),fill=R.choice(("#62675a","#656653","#76765e")))
    return im


def eaves(i):
    im=Image.new("RGBA",(32,32),("#41464b","#393f46","#424746","#393d40")[i])
    d=ImageDraw.Draw(im)
    for y in range(-6,34,9):
        d.line((0,y,31,y),fill="#292f36",width=1)
        for x in range(-4,34,8):
            x+=(y//9%2)*2
            d.line((x,y+1,x,y+8),fill="#232a31",width=2)
            d.line((x+2,y+1,x+2,y+7),fill="#596066")
            d.point((x+3,y+1),fill="#797a72")
    return im


def facade(w,h,kind):
    im=Image.new("RGBA",(w,h))
    d=ImageDraw.Draw(im)
    paint=("#c7c0a9","#d1cab2","#c0bc9f","#c9c2a8")[kind]
    def rect(x,y,X,Y,c):
        d.rectangle((x,y,X,Y),fill=c)
    d.rectangle((6,50,w-1,h-1),fill="#413e38",outline="#302e2b")
    d.rectangle((3,48,w-8,h-11),fill=paint,outline="#716e62")
    d.rectangle((4,h-42,w-9,h-12),fill="#77786a")
    rect(4,h-13,w-9,h-10,"#a6a18b")
    for _ in range(w*2):
        x,y=R.randrange(5,w-9),R.randrange(52,h-12)
        col=R.choice(("#a29b83","#a9a389","#b3aa91","#d9d1ba")) if y<h-42 else R.choice(("#73776b","#595e52","#838777"))
        rect(x,y,x+R.randrange(0,3),y+R.randrange(0,2),col)
    # Worn render exposes brick rather than painting the entire façade brown.
    for _ in range(w//20):
        x=R.randrange(6,w-16); y=R.choice((58,h-52,h-39))
        for z in range(3):
            rect(x-z*2,y+z*4,x+R.randrange(6,13),y+z*4+2,R.choice(("#8c7b6d","#a59580","#9f8b78")))
    for x in range(10,w-14,28):
        rect(x,h-35,x+18,h-33,"#5c6054")
        rect(x+4,h-24,x+23,h-23,"#575b51")
    # Dark clay roof in overlapping pitched courses.
    rect(2,4,w-7,52,"#262c31")
    rect(4,6,w-8,27,"#51585b")
    rect(1,7,w-4,9,"#767971")
    for y in range(10,53,7):
        rect(3,y,w-7,y+3,"#40474d")
        for x in range(6,w-7,7):
            rect(x,y+2,x+2,y+6,"#282e34")
            rect(x+3,y+2,x+3,y+5,"#656a66")
    rect(0,53,w-2,59,"#242933")
    rect(2,59,w-4,62,"#5d594e")
    for x in range(9,w-8,7):
        d.ellipse((x,52,x+4,56),fill="#666963",outline="#333a3d")
    for side in (3,w-11):
        for z in range(3):
            rect(side,3+z*10,side+6,13+z*10,paint)
            rect(side-1,2+z*10,side+7,5+z*10,"#333a3d")
    # Patchy shutters, lattice, tiled vent and timber surrounds.
    entrance=w//2
    for x in [20,w-48]:
        rect(x-2,82,x+28,113,"#716351")
        rect(x,84,x+26,111,"#302d2d")
        rect(x+4,86,x+22,106,"#857766" if kind==1 else "#c79563")
        for dx in (4,12,20):
            rect(x+dx,86,x+dx+2,107,"#4d4138")
        for y in (90,98):
            rect(x+3,y,x+23,y+2,"#4d4138")
        rect(x-4,111,x+29,114,"#999681")
    if kind==3:
        # Fictional family noodle shop, not a replica of any named business.
        rect(entrance-40,77,entrance+40,h-15,"#462c32")
        rect(entrance-34,86,entrance+34,h-15,"#38333a")
        rect(entrance-27,91,entrance+27,h-15,"#664b3b")
        rect(entrance-25,92,entrance+25,107,"#be8550")
        rect(entrance-40,h-26,entrance+40,h-23,"#958470")
        for x in (entrance-30,entrance+30):
            rect(x-3,81,x+3,h-17,"#985c43")
            rect(x-4,h-19,x+4,h-14,"#858579")
        rect(entrance-32,59,entrance+32,78,"#755243")
        rect(entrance-30,61,entrance+30,75,"#312e33")
        for x in (entrance-50,entrance+36):
            rect(x+6,70,x+7,85,"#3a3030")
            d.ellipse((x,77,x+13,93),fill="#bd4d36",outline="#702f30")
            rect(x+3,80,x+5,90,"#e17447")
            rect(x+6,93,x+7,96,"#b7804f")
        # Bowls on the service window and a pair of low red stools.
        for x in (18,32,w-33):
            d.arc((x,113,x+11,122),0,180,fill="#eee4cb",width=2)
            rect(x,116,x+10,116,"#efe6cf")
        for x in (25,w-37):
            rect(x,h-18,x+13,h-14,"#af6852")
            rect(x+2,h-15,x+3,h-9,"#5e3a34")
            rect(x+10,h-15,x+11,h-9,"#5e3a34")
    else:
        rect(entrance-18,85,entrance+18,h-12,"#6b5e50")
        rect(entrance-14,87,entrance+14,h-16,"#4f463e")
        for x in range(entrance-12,entrance+14,5):
            rect(x,89,x,h-19,"#65584a")
        rect(entrance-21,h-16,entrance+21,h-13,"#9d9781")
        d.ellipse((entrance+3,h-37,entrance+8,h-31),fill="#af9770",outline="#373333")
        rect(entrance-31,89,entrance-28,h-16,"#828a75")
        rect(entrance-30,h-30,entrance-20,h-27,"#717a67")
        if kind in (0,2):
            q=12
            for x in range(q,q+40):
                y=66+((x-q)*(q+40-x))//180
                d.point((x,y),fill="#534b3c")
            for x,dy,col in ((15,16,"#b37460"),(27,17,"#7f9993"),(42,18,"#aba48d")):
                rect(x,67,x+9,67+dy,col)
                rect(x+2,71,x+2,67+dy,"#c2b8a2")
    return im


def flora():
    im=Image.new("RGBA",(64,64))
    d=ImageDraw.Draw(im)
    d.ellipse((3,48,59,62),fill=(36,43,37,98))
    d.polygon(((19,43),(48,43),(43,62),(23,62)),fill="#796858",outline="#443b35")
    d.rectangle((18,41,49,46),fill="#a48870",outline="#504537")
    d.line((33,43,34,16),fill="#5a5a41",width=3)
    for i in range(115):
        x,y=R.randrange(8,58),R.randrange(8,45)
        if ((x-33)/25)**2+((y-28)/19)**2<1:
            d.rectangle((x,y,x+3,y+2),fill=R.choice(("#404d37","#596749","#6d7950","#8c9464","#516354")))
    return im


def shopkit():
    im=Image.new("RGBA",(512,320))
    cells=[]
    for i in range(6):
        im.paste(stone(i),(i*32,0))
        cells.append((i,0))
    for i in range(4):
        im.paste(eaves(i),((i+6)*32,0))
        cells.append((i+6,0))
    fac=[(0,32,160,160,0),(160,32,176,160,1),(336,32,176,160,2),(0,192,192,128,3)]
    for x,y,w,h,i in fac:
        im.paste(facade(w,h,i),(x,y))
    im.paste(flora(),(192,192))
    im.save(ROOT/ATLAS,optimize=True)
    (ROOT/KIT).write_text(
        f'[gd_resource type="TileSet" format=3]\n\n[ext_resource type="Texture2D" path="res://{ATLAS}" id="Art"]\n\n'
        '[sub_resource type="TileSetAtlasSource" id="Tiles"]\ntexture = ExtResource("Art")\ntexture_region_size = Vector2i(32, 32)\n'
        +'\n'.join(f"{x}:{y}/0 = 0" for x,y in cells)
        +'\n\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("Tiles")\n'
    )
    return [tuple(item[:4]) for item in fac]+[(192,192,64,64)]


def node(name, typ, parent, body):
    return f'[node name="{name}" type="{typ}" parent="{parent}"]\n{body}\n\n'


def build(refs):
    sub=''
    layout=''
    for i,(x,y,w,h) in enumerate(refs):
        sub+=f'[sub_resource type="AtlasTexture" id="Piece{i}"]\natlas = ExtResource("Art")\nregion = Rect2({x}, {y}, {w}, {h})\n\n'
    mask=[
        (1,14,14,18), # approach at the canal lane
        (10,7,14,17), # northward leg and a widened stone corner
        (10,7,28,11), # lane behind the kitchens
        (24,7,28,15), # last turn down beside the noodle shop
        (23,12,30,15), # family shop forecourt
        (7,13,9,16), # weathered yard / optional alcove
        (17,10,19,12), # bins at the mouth of a side lane
    ]
    walk=lambda x,y:any(a<=x<c and b<=y<d for a,b,c,d in mask)
    for name,match in (("Paving",True),("OverlappingRoof",False)):
        data=bytearray(pack("<h",0))
        for y in range(20):
            for x in range(36):
                if walk(x,y)==match:
                    # variation with more damp patches around wall edges
                    edge=not all(walk(x+dx,y+dy) for dx,dy in ((-1,0),(1,0),(0,-1),(0,1)))
                    pick=R.choice([0,1,2,3,4,5] if edge else [0,1,2,3]) if match else R.randrange(6,10)
                    data.extend(pack("<hhhhhh",x,y,0,pick,0,0))
        layout+=node(name,"TileMapLayer","Environment",f'tile_map_data = PackedByteArray("{b64encode(data).decode()}")\ntile_set = ExtResource("Kit")')
    def piece(name,i,x,y):
        _,_,w,h=refs[i]
        return node(name,"TextureRect","Environment",f'offset_left = {x}.0\noffset_top = {y}.0\noffset_right = {x+w}.0\noffset_bottom = {y+h}.0\nmouse_filter = 2\ntexture = SubResource("Piece{i}")')
    for name,i,x,y in (
        ("CanalWeaver",1,0,278),("RearKitchen",0,167,282),("RearStoreRoom",2,3,99),
        ("LongWall",0,166,96),("Stationer",1,324,64),("CurtainedWindow",2,491,64),
        ("TeaSupplies",0,660,64),("UpstairsHome",1,822,64),("TopCorner",2,986,64),
        ("BasketMaker",0,463,319),("SmallHome",2,609,320),("FamilyNoodles",3,922,326),
        ("ForecourtPot",4,924,429),("CourtyardPot",4,238,406),("UpperKettle",4,553,309),
        ("NearRoof",1,7,575),("NearCornerRoof",2,181,575),("NearWing",0,360,574),
        ("EasternRoof",2,488,522),("EastWing",0,658,516),("BackGate",1,831,531),
    ):
        layout+=piece(name,i,x,y)
    layout+=node("ShopSign","Label","Environment",
        'offset_left = 952.0\noffset_top = 386.0\noffset_right = 1083.0\nmouse_filter = 2\n'
        'theme_override_colors/font_color = Color(0.99, 0.81, 0.53, 1)\n'
        'theme_override_fonts/font = ExtResource("Font")\ntheme_override_font_sizes/font_size = 13\ntext = "面馆"\nhorizontal_alignment = 1')
    # Compile rectangular collision coverage from contiguous non-lane runs.
    groups=[]
    current={}
    for row in range(21):
        spans=[]
        start=-1
        for x in range(37):
            if x<36 and row<20 and not walk(x,row):
                if start<0:start=x
            elif start>=0:
                spans.append((start,x))
                start=-1
        for span,y in list(current.items()):
            if span not in spans:
                groups.append((span[0]*32,y*32,span[1]*32,row*32))
                current.pop(span)
        for span in spans:
            current.setdefault(span,row)
    layout+=node("Collisions","Node2D",".","")
    for j,(x,y,X,Y) in enumerate(groups):
        key=f"Block{j}"
        sub+=f'[sub_resource type="RectangleShape2D" id="{key}"]\nsize = Vector2({X-x}, {Y-y})\n\n'
        layout+=node(key,"StaticBody2D","Collisions",f"position = Vector2({(X+x)/2}, {(Y+y)/2})")
        layout+=node("Shape","CollisionShape2D","Collisions/"+key,f'shape = SubResource("{key}")')
    for group, markers in (
        ("SpawnPoints", {"suzhou_noodle_alley":(114,518)}),
        ("Objectives", {"suzhou_noodle_alley":(887,428)}),
        ("Exits", {"suzhou_noodle_alley_together":(67,518)}),
        ("RidePath", {"LeadStart":(165,513),"LeftTurn":(386,513),"RightTurn":(386,280),
                      "FinalTurn":(835,280),"BikeRack":(835,433),"ShopThreshold":(897,428)})):
        layout+=node(group,"Node2D",".","")
        for name,(x,y) in markers.items():
            layout+=node(name,"Marker2D",group,f"position = Vector2({x}, {y})")
    root=f'''[gd_scene format=3]

[ext_resource type="Texture2D" path="res://{ATLAS}" id="Art"]
[ext_resource type="TileSet" path="res://{KIT}" id="Kit"]
[ext_resource type="FontFile" path="res://assets/art/ui/fonts/noto_sc.otf" id="Font"]

'''+sub+'''[node name="SuzhouNoodleAlley" type="Node2D"]
texture_filter = 1
metadata/native_chunks = PackedStringArray("airport_floor", "native_suzhou_noodle_alley")
metadata/world_origin_x = 0
metadata/world_width = 1152
metadata/world_height = 640
metadata/scroll_x = true
metadata/native_click_navigation = true

[node name="Environment" type="Node2D" parent="."]

'''
    (ROOT/SCENE).write_text((root+layout).rstrip()+"\n")

if __name__ == "__main__":
    build(shopkit())
