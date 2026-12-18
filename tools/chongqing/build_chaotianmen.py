"""Offline, explicit Godot 4 export. The saved .tscn is authoritative after export."""
from base64 import b64encode
from pathlib import Path
from random import Random
from struct import pack
import argparse

from PIL import Image
import yuzhong_frontage as streets

ROOT = Path(__file__).resolve().parents[2]
ROOM = ROOT/'scenes/chapter_09_chongqing/cq_chaotianmen.tscn'
FAR = ROOT/'assets/art/props/chongqing_skyline/day'
PROPS = ROOT/'assets/art/props/chaotianmen'
STAIRS = (4,18,35,53)
NPCS = [
    ('Commuter',45,236,1,3), ('AuntJin',393,241,19,1,'sample','blue'),
    ('Buyer',450,236,15,3), ('Haggler',658,233,6,1),
    ('Courier',797,236,8,1), ('DockHand',910,496,11,3,'quay','white'),
    ('Sketcher',1518,247,27,1,'sketch','blue'),('Tourist',1380,235,12,2),
    ('HillWalker',1717,231,25,1), ('Photographer',1950,243,26,2),
    ('Packers',375,489,3,1),('FruitSeller',836,501,22,0),
    ('Messenger',339,496,14,1), ('Cousin',1307,498,7,3),
    ('ArtistFriend',1346,498,10,1),('Stroller',1644,490,20,1),
    ('Watchman',1986,491,21,1)
]
COLLISIONS = {
    'Bundles':(242,220,306,248), 'Shipment':(702,216,766,241),
    'Tree':(1140,215,1190,248),'RiverLamp':(1742,215,1756,246),
    'Easel':(1552,205,1605,247),'FlowerTub':(470,271,555,303),
    'Handrail':(804,245,890,273),'DockSign':(1048,459,1112,512),
    'WaterTree':(1871,213,1926,247),'PortFruit':(741,447,822,515),
    'Supper':(1423,437,1508,512),'PortDepot':(64,430,128,505),
    'PortLamp':(140,435,159,503),'Bench':(1572,530,1664,563),
    'LowerTree':(1867,445,1911,511),'Books':(422,435,485,504),
    'QuayParapetFoot':(0,592,2048,608),
    'WestBollards':(295,566,413,604),'EastBollards':(1264,566,1382,604)
}
WALK = {'Station':(16,244,881,317),'Confluence':(1102,246,2032,317),'Quay':(16,506,2032,594)}
for n,t in enumerate(STAIRS):
    WALK['Flight'+str(n)]=(32*t+8,302,32*t+152,532)
PATROL = {'Buyer':(600,236),'HillWalker':(1622,231),'Messenger':(293,496),'Stroller':(1537,490)}


def layer(name,cells,z=0,dy=0):
    raw=b'\x00\x00'+b''.join(pack('<6h',x,y,0,col,row,0) for (x,y),(col,row) in sorted(cells.items()))
    placement=f"position = Vector2(0, {dy})\n" if dy else ""
    return f'''[node name="{name}" type="TileMapLayer" parent="Environment"]
{placement}z_index = {z}
texture_filter = 1
tile_set = ExtResource("T")
tile_map_data = PackedByteArray("{b64encode(raw).decode()}")

'''


def floors():
    rng=Random(873)
    floor,wall,steps,balcony,ivy,water,quayrail={},{},{},{},{},{},{}
    for x in range(64):
        for y in range(7,10):
            floor[x,y]=(rng.randrange(4)+(0 if x<28 else 4),0)
            if x in [0,27,34,63]:floor[x,y]=(1 if x in [27,63] else 3,5)
        for y in range(15,19):
            floor[x,y]=(rng.randrange(4),1)
            if y==18:floor[x,y]=(2,5)
        for y in [19,20]:water[x,y]=(rng.randrange(4)+(4 if x>44 else 0),4)
        if x<13:floor[x,8]=(4 if x!=3 else 5,1)
        if x>=28:wall[x,6]=(0 if x==28 else 2 if x==63 else 1,3)
        # Keep each post on the last row of *dry masonry*, not the first water row.
        quayrail[x,18]=(0 if x==0 else 2 if x==63 else 1,3)
        flight=next((s for s in STAIRS if s<=x<s+5),None)
        if flight is not None:
            for y in range(10,15):steps[x,y]=(7 if y==12 else 6,1)
        else:
            for y in range(11,15):wall[x,y]=(4 if y==11 else 5 if y==14 else rng.randrange(4),2)
            left,right=x+1 in STAIRS,x-5 in STAIRS
            if left or right:
                for y in range(10,15):steps[x,y]=(6 if left else 7,2)
            else:
                balcony[x,10]=(0 if x-6 in STAIRS else 2 if x+2 in STAIRS else 1,3)
                if x in (0,1,10,11,24,25,26,27,28,29,30,31,32,40,41,42,50,51,60,61,62,63):
                    ivy[x,11]=(rng.randrange(4,8),3)
    return layer('Water',water)+layer('Paving',floor)+layer('Masonry',wall)+layer('StoneSteps',steps)+layer('Balustrades',balcony,3)+layer('QuayFrontGuard',quayrail,3,-8)+layer('TrailingVines',ivy)


def sprite(name,tex,x,y,props='',parent='Environment'):
    return f'''[node name="{name}" type="Sprite2D" parent="{parent}"]
position = Vector2({x}, {y})
centered = false
texture = ExtResource("{tex}")
{props}
'''


def prop(label,x,y,index,z=0):
    depth = f'metadata/depth_y = {y}\n' if z else ''
    return sprite(label,'Frontage',x-48,y-96,
        f'region_enabled = true\nregion_rect = Rect2({96*(index%6)}, {96*(index//6)}, 96, 96)\nz_index = {z}\n{depth}')


def view():
    out=sprite('DistantRidges','basin',896,0)
    out+='[node name="FarBank" type="Node2D" parent="Environment"]\n\n'
    rng=Random(295)
    towers=['northbank_finance','jiangbei_cluster_residence','jiangbei_waterfront_office','jiangbei_low_riverfront','ridge_pencil_residence']
    for i,(x,k) in enumerate([(905,1),(951,0),(996,1),(1030,2),(1082,1),(1132,1),(1183,2),
                   (1243,0),(1292,2),(1358,1),(1421,3),(1759,3),(1811,1),(1864,3),(1918,4),(1966,2),(2017,1)]):
        tex=towers[k]
        with Image.open(FAR/(tex+'.png')) as im:height=im.height
        out+=sprite(f'Office{i}',tex,x,142-height+rng.randint(1,19),'self_modulate = Color(0.9, 0.95, 1, 0.84)\n','Environment/FarBank')
    out+=sprite('DownriverTruss','steel_arch',1392,69)
    out+=sprite('TwoCurrents','confluence',896,140)
    out+=sprite('Barge','lighter',1357,150)
    out+='[node name="Upstream" type="Marker2D" parent="Environment"]\nposition = Vector2(773,149)\n\n'
    out+='[node name="Downstream" type="Marker2D" parent="Environment"]\nposition = Vector2(2056,153)\n\n'
    return out


def blocks():
    out=''
    for i,name in enumerate(['station','tailor','coats','silk']):
        out+=sprite(name.capitalize(),name,i*224,0)
    out+=sprite('FinishedSample','sample',250,140,'visible = false\n')
    out+=sprite('Bundles','bales',242,200)+sprite('Shipment','bales',702,196)
    out+=prop('FlowerTub',512,300,4,3)
    out+=sprite('Mooring','bollards',296,568,'z_index = 3\n')
    out+=sprite('MooringEast','bollards',1265,568,'z_index = 3\n')
    for i,(x,y,n) in enumerate([(895,230,1),(964,225,0),(1021,222,1),(1071,235,0),
                                 (929,273,1),(991,265,0),(1044,271,0),
                                 (938,298,1),(1001,306,0),(1062,295,1),
                                 (936,320,4),(1024,320,4),(1068,320,4)]):
        out+=prop('BanyanGarden'+str(i),x,y,n)
    for i,x in enumerate([0,350,1296,1920]):
        out+=sprite('Shutter'+str(i),'open_bay' if i in [1,3] else 'depot',x,369)
    out+=sprite('FloodGauge','gauge',743,350)
    out+=sprite('FloodGaugeEast','gauge',1609,350)
    out+=sprite('WaterlineRelief','relief',787,380)
    # Wall-mounted pieces sit behind street vendors and people.
    for name,x,y,c in [
            ('TerraceTree',1158,246,0), ('TerraceLamp',1749,240,6),
            ('EastTree',1901,247,1), ('MarketSeat',847,266,16),
            ('EastPlanter',1545,485,4), ('WestPlanter',524,485,4),
            ('QuayFruit',782,510,17), ('QuaySnacks',1466,508,10),
            ('QuayLamp',146,502,6), ('QuayTree',1889,508,0)]:
        out+=prop(name,x,y,c)
    out+=prop('QuayBench',1619,559,16,3)
    out+=sprite('Easel','easel',1550,179)
    out+=sprite('PortSign','river_sign',1048,421)
    out+=sprite('PortDepot','bales',64,461)+sprite('Books','bales',422,459)
    return out


def build():
    resources='''[gd_scene format=3]

[ext_resource type="TileSet" path="res://assets/tilesets/chaotianmen.tres" id="T"]
'''+streets.CAST+'\n'+streets.TEX+'\n'
    far=['northbank_finance','jiangbei_cluster_residence','jiangbei_waterfront_office','jiangbei_low_riverfront','ridge_pencil_residence']
    for p in sorted(PROPS.glob('*.png'))+[FAR/(n+'.png') for n in far]:
        resources+=f'[ext_resource type="Texture2D" path="res://{p.relative_to(ROOT)}" id="{p.stem}"]\n'
    out='''
[node name="Chaotianmen" type="Node2D"]
texture_filter = 1
metadata/world_width = 2048
metadata/world_height = 672
metadata/native_click_navigation = true

[node name="Environment" type="Node2D" parent="."]

'''
    resources+='[ext_resource type="PackedScene" path="res://scenes/chapter_09_chongqing/parts/river_direction_post.tscn" id="Sign"]\n'
    out+=view()+floors()+blocks()
    out+='[node name="BackAlongRiver" parent="Environment" instance=ExtResource("Sign")]\nposition = Vector2(33,500)\n\n[node name="EnamelFace" parent="Environment/BackAlongRiver" index="1"]\ntext = "←洪崖洞"\n\n'

    out+='[node name="NPCs" type="Node2D" parent="."]\n\n'
    streets.RESIDENTS['chaotianmen']=NPCS
    out+=streets.people('chaotianmen').replace('chongqing.street.','chongqing.chaotianmen.').replace('chongqing.chaotianmen.quay','chongqing.fact.chaotianmen_quay')
    for who,x,y,*_ in NPCS:
        if who not in PATROL:COLLISIONS[who]=(x-12,y-8,x+12,y+3)
    for group,items in {'Promenades':PATROL, 'SpawnPoints':{'from_line_one':(104,265),'from_promenade':(62,552)},'Exits':{'to_promenade':(34,552)},
                        'EncounterAnchors':{'sample':(348,248),'quay':(956,518),'sketch':(1474,252)}}.items():
        out+=f'[node name="{group}" type="Node2D" parent="."]\n\n'
        for name,pos in items.items():out+=f'[node name="{name}" type="Marker2D" parent="{group}"]\nposition = Vector2{pos}\n\n'
    for group,boxes in [('Walkable',WALK),('Collisions',COLLISIONS)]:
        out+=f'[node name="{group}" type="Node2D" parent="."]\n\n'
        for name,(x,y,x2,y2) in boxes.items():
            resources+=f'\n[sub_resource type="RectangleShape2D" id="{name}"]\nsize = Vector2({x2-x}, {y2-y})\n'
            out+=f'''[node name="{name}" type="StaticBody2D" parent="{group}"]
position = Vector2({(x+x2)/2}, {(y+y2)/2})
collision_layer = 0
collision_mask = 0

[node name="Shape" type="CollisionShape2D" parent="{group}/{name}"]
shape = SubResource("{name}")

'''
    ROOM.write_text((resources+out).rstrip()+'\n\n[editable path="Environment/BackAlongRiver"]\n')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--replace',action='store_true',help='rewrite only the native Chaotianmen draft')
    if not parser.parse_args().replace and ROOM.exists():
        parser.error('Existing Chaotianmen layout. Use --replace to export deliberately.')
    build()
