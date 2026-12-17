"""Offline two-level back-lane recipe. No writes without explicit --replace."""
import argparse
from pathlib import Path
from base64 import b64encode
from struct import pack
from random import Random
from paint_noodle_ride import atlas

ROOT = Path(__file__).resolve().parents[1]
NAME = "suzhou_noodle_alley"
ATLAS = f"assets/art/tilesets/{NAME}.png"
KIT = f"assets/tilesets/{NAME}.tres"
SCENE = f"scenes/chapter_03_suzhou/day_{NAME}.tscn"
W,H = 66,39
LANES = [(1,30,31,33), (28,8,31,33), (28,8,58,11), (55,8,58,29),
         (54,26,64,30), (36,10,39,12)]


def walk(x,y):
    return any(a<=x<c and b<=y<d for a,b,c,d in LANES)


def surface(x,y,r):
    if walk(x,y):
        if 28<=x<31 and 14<=y<25:
            return 'StoneRamp',14+min(3,y-14,24-y)
        edge = not all(walk(x+i,y+j) for i,j in [(-1,0),(1,0),(0,-1),(0,1)])
        return 'Paving',r.randrange(4)+(4 if edge and r.randrange(3)>0 else 0)
    if y>=33 or (17<=y<22 and x<52):
        return 'Water',r.randrange(9,13)
    if (11<=y<14 or 22<=y<25) and x<53:
        return 'Court',13
    return 'DarkTile',8


def obstacles():
    # Join the non-rideable spans vertically before baking static collision bodies.
    current={}
    for row in range(H+1):
        spans=[]
        start=-1
        for x in range(W+1):
            if x<W and row<H and not walk(x,row):
                if start<0: start=x
            elif start>=0:
                spans.append((start,x))
                start=-1
        for span,y in list(current.items()):
            if span not in spans:
                yield span[0]*32,y*32,span[1]*32,row*32
                current.pop(span)
        for span in spans:
            current.setdefault(span,row)


def node(name,typ,parent,body=""):
    return f'[node name="{name}" type="{typ}" parent="{parent}"]\n{body}\n\n'


def build():
    r=Random(83)
    sheet,refs=atlas()
    sheet.save(ROOT/ATLAS,optimize=True)
    (ROOT/KIT).write_text(
        f'[gd_resource type="TileSet" format=3]\n\n[ext_resource type="Texture2D" path="res://{ATLAS}" id="Art"]\n\n'
        '[sub_resource type="TileSetAtlasSource" id="Tiles"]\ntexture = ExtResource("Art")\ntexture_region_size = Vector2i(32, 32)\n'
        +'\n'.join(f'{x}:0/0 = 0' for x in range(18))
        +'\n\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("Tiles")\n')
    ext = f'''[gd_scene format=3]

[ext_resource type="Texture2D" path="res://{ATLAS}" id="Art"]
[ext_resource type="TileSet" path="res://{KIT}" id="Kit"]
[ext_resource type="Texture2D" path="res://assets/art/props/pingjiang.png" id="Ping"]
[ext_resource type="Texture2D" path="res://assets/art/props/sampan.png" id="Sampan"]
[ext_resource type="Texture2D" path="res://assets/art/vehicles/shared_cycle.png" id="Cycle"]
[ext_resource type="Script" path="res://scripts/chapter_03_suzhou/noodle_street.gd" id="Street"]

'''
    for key,path in [('Tyres','ambience/noodle_ride/spokes'),('Kitchen','ambience/noodle_ride/kitchen'),
                     ('Windows','ambience/noodle_ride/lane'),('Water','ambience/exploration/canal')]:
        ext+=f'[ext_resource type="AudioStream" path="res://assets/audio/{path}.ogg" id="{key}"]\n'
    sub='[sub_resource type="AtlasTexture" id="FrontBike"]\natlas = ExtResource("Cycle")\nregion = Rect2(128,0,64,64)\n\n'
    refs.update({'Willow':(640,0,128,160),'Produce':(192,160,128,64),'Petals':(0,160,96,64)})
    for name,(x,y,w,h) in refs.items():
        source='Ping' if name in ('Willow','Produce','Petals') else 'Art'
        sub+=f'[sub_resource type="AtlasTexture" id="{name}"]\natlas = ExtResource("{source}")\nregion = Rect2({x}, {y}, {w}, {h})\n\n'
    sub+='''[sub_resource type="SpriteFrames" id="Breeze"]
animations = [{
"frames": [{"duration": 1.0, "texture": SubResource("Laundry0")}, {"duration": 1.0, "texture": SubResource("Laundry1")}, {"duration": 1.0, "texture": SubResource("Laundry2")}, {"duration": 1.0, "texture": SubResource("Laundry1")}],
"loop": true,
"name": &"default",
"speed": 3.0
}]

'''
    sub+=sub[sub.index('[sub_resource type="SpriteFrames"'):].replace('"Breeze"','"Dry"').replace('Laundry','Drying')
    mist=', '.join('{"duration": 1.0, "texture": SubResource("Steam%d")}'%j for j in range(6))
    sub+='[sub_resource type="SpriteFrames" id="Broth"]\nanimations = [{"frames": ['+mist+'], "loop": true, "name": &"default", "speed": 7.0}]\n\n'
    layout=f'''[node name="SuzhouNoodleAlley" type="Node2D"]
texture_filter = 1
script = ExtResource("Street")
metadata/native_chunks = PackedStringArray("airport_floor", "native_suzhou_noodle_alley")
metadata/world_origin_x = 0
metadata/world_width = {W*32}
metadata/world_height = {H*32}
metadata/scroll_x = true
metadata/native_click_navigation = true

[node name="Environment" type="Node2D" parent="."]

'''
    grids={}
    for y in range(H):
        for x in range(W):
            name,i=surface(x,y,r)
            grids.setdefault(name,bytearray(pack('<h',0))).extend(pack('<hhhhhh',x,y,0,i,0,0))
    for name,grid in grids.items():
        layout+=node(name,'TileMapLayer','Environment',f'tile_map_data = PackedByteArray("{b64encode(grid).decode()}")\ntile_set = ExtResource("Kit")')
    def piece(label,kind,x,y,extra=''):
        nonlocal layout
        resource='ExtResource' if kind=='Sampan' else 'SubResource'
        layout+=node(label,'Sprite2D','Environment/'+group,
                     f'position = Vector2({x}, {y})\ntexture = {resource}("{kind}")\ncentered = false\n{extra}')
    def row(x,y,variants):
        for index,v in enumerate(variants):
            xx=x+index*192
            key=f'Bay{index}'
            piece(key,'Home'+v if v.isdigit() else 'Lattice',xx,y-(160 if v.isdigit() else 128))
            piece(key+'Shade','Shadow',xx,y)
    group='RiverSteps'
    layout+=node(group,'Node2D','Environment')
    for i in range(33):
        piece(f'SouthBank{i}','Quay',64*i,1033)
    for i in range(26):
        if i not in (14,15):
            piece(f'NorthBank{i}','Quay',64*i,521)
            piece(f'FarQuay{i}','Quay',64*i,680)
    piece('EastEmbankment','Quay',992,521)
    piece('UnderEastBank','Quay',992,680)
    piece('BridgeCast','WaterShade',1019,580)
    piece('BridgeCastLeft','WaterShade',803,580,'flip_h = true')
    for i,x in enumerate([32,300,676,921,1432]):
        piece('BoughShadow'+str(i),'Leaves',x,946 if i<3 else 232)
    for i,(x,y) in enumerate([(490,599),(1134,629),(548,1096),(1370,584)]):
        piece(f'Sampan{i}','Sampan',x,y)
    for i,(x,y) in enumerate([(173,1098),(230,1110),(276,1101),(803,608),(1040,641),(1088,623)]):
        piece(f'Fish{i}','Koi',x,y)
    piece('LeftRamp','Terrace',864,448)
    piece('RightRamp','Terrace',992,448,'flip_h = true')
    group='WatersideHomes'
    layout+=node(group,'Node2D','Environment')
    row(-79,953,'105L0')
    piece('Herbs','Potted',128,899)
    piece('Vines','Petals',275,897)
    piece('Baskets','Produce',394,897)
    piece('PocketGarden','Garden',559,780)
    piece('TreeAtWater','Willow',5,798)
    piece('BackDoor','Potted',791,898)
    piece('NarrowGate','Home5',993,954)
    piece('KitchenWall','Lattice',993,797)
    piece('Climber','Garden',1010,694)
    group='NorthAlley'
    layout+=node(group,'Node2D','Environment')
    row(643,251,'501L2015')
    for i,x in enumerate([1012,1101,1281,1562,1664,1972]):
        piece(f'Boxes{i}','Petals' if i%2 else 'Potted',x,194)
    piece('HighTree','Willow',740,97)
    piece('PlasterGarden','Garden',1188,61)
    piece('CornerShops','Produce',1390,198)
    piece('Canopy','Garden',1855,71)
    group='TerracedCourt'
    layout+=node(group,'Node2D','Environment')
    for i,(x,y) in enumerate([(674,342),(641,398),(991,364),(1080,382),(1270,380),(1350,368),
                              (1492,378),(1585,360),(1641,400),(732,711),(657,705),(1150,711)]):
        piece(f'Laurel{i}','Garden',x,y)
    for i,x in enumerate([702,996,1188,1380,1572]):
        piece(f'Rear{i}','Lattice' if i%2 else 'Home5',x,409 if i%2 else 377)
    piece('WestEdge','Stair',701,345)
    piece('EastEdge','Stair',992,345)
    piece('DryingYard','Stair',1192,364)
    piece('RoofGarden','Stair',1384,345)
    piece('Sill','Stair',1568,345)
    piece('RiversideTree','Willow',716,415)
    piece('Hunter','Resident',1026,667,'flip_h = true')
    piece('CatShore','Potted',1051,475)
    piece('CatSteps','Stair',993,686)
    piece('WestSteps','Stair',675,675)
    group='FamilyCourt'
    layout+=node(group,'Node2D','Environment')
    for i,(x,y,kind) in enumerate([(1568,546,'Home1'),(1857,353,'Home5'),(1857,520,'Lattice'),
                                  (1568,708,'Home0'),(1857,672,'Home4'),(1568,868,'Lattice')]):
        piece(f'LaneHouse{i}',kind,x,y)
    piece('Basin','Potted',1852,483)
    piece('KitchenGarden','Garden',1981,517)
    piece('Post','Potted',1681,647)
    piece('KitchenTree','Willow',2012,681)
    piece('Window','Petals',1657,812)
    piece('Lucky','Resident',1993,818)
    piece('LittleBowl','Dish',1968,830)
    piece('ShopShade','Shadow',1857,832)
    piece('BikeStand','Rack',1732,916)
    piece('ParkedCycle','FrontBike',1723,891,'visible = false')
    piece('CourtCanopy','Garden',2010,211)
    piece('DoorShadow','Leaves',1973,821)
    piece('Pot','Potted',1683,885)
    piece('RearTree','Garden',1950,942)
    piece('SmallStoop','Stair',1791,948)
    layout+=node('SoupPot','AnimatedSprite2D','Environment/'+group,
                 'position = Vector2(1972, 762)\nsprite_frames = SubResource("Broth")\nautoplay = "default"')
    lines=[(866,823),(864,367),(1728,427),(1730,593)]
    for i,(x,y) in enumerate(lines):
        piece('LaundryShade'+str(i),'Cast',x+7,y+47)
    group='Strings'
    layout+=node(group,'Node2D','Environment','z_index = 1')
    for i,(x,y) in enumerate(lines):
        frames = 'Dry' if i%2 else 'Breeze'
        layout+=node(f'Washing{i}','AnimatedSprite2D','Environment/'+group,
                    f'position = Vector2({x},{y})\nsprite_frames = SubResource("{frames}")\ncentered = false\nautoplay = "default"\nspeed_scale = {0.72+0.1*i:.2f}')
    for group,markers in (
        ('SpawnPoints',{'suzhou_noodle_alley':(114,1008)}),
        ('Objectives',{'suzhou_noodle_alley':(1936,869)}),
        ('Exits',{'suzhou_noodle_alley_together':(67,1008)}),
        ('RidePath',{'LeadStart':(181,1008),'LeftTurn':(944,1008),'RightTurn':(944,304),
                     'FinalTurn':(1808,304),'BikeRack':(1784,903)}),
        ('Conversation',{'Koi':(242,1008),'Hunter':(944,850),'Supper':(1808,517)})):
        layout+=node(group,'Node2D','.')
        for name,(x,y) in markers.items():
            layout+=node(name,'Marker2D',group,f'position = Vector2({x}, {y})')
    layout+=node('Soundscape','Node','.')
    for key in ['Tyres','Kitchen','Windows','Water']:
        layout+=node(key,'AudioStreamPlayer','Soundscape',f'stream = ExtResource("{key}")\nvolume_db = -55.0')
    layout+=node('Tao','AudioStreamPlayer','Soundscape')
    layout+=node('Collisions','Node2D','.')
    for i,(x,y,X,Y) in enumerate(obstacles()):
        key=f'Block{i}'
        sub+=f'[sub_resource type="RectangleShape2D" id="{key}"]\nsize = Vector2({X-x}, {Y-y})\n\n'
        layout+=node(key,'StaticBody2D','Collisions',f'position = Vector2({(X+x)/2}, {(Y+y)/2})')
        layout+=node('Shape','CollisionShape2D','Collisions/'+key,f'shape = SubResource("{key}")')
    (ROOT/SCENE).write_text((ext+'\n'+sub+layout).rstrip()+'\n')


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--replace',action='store_true',help='Explicitly replace native scene and tile assets')
    if not parser.parse_args().replace:
        parser.error('This recipe overwrites the saved alley. Inspect local edits first, then pass --replace.')
    build()
