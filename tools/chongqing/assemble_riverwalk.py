"""Save the hand-laid Liangjianghui landing as editable Godot nodes. No art is generated here.

All sprite painting and tile sources are independent imported PNGs. The only
packing here is the native 32px TileMap cell format. Opt in to overwrite.
"""
from pathlib import Path
from base64 import b64encode
import struct, sys

ROOT=Path(__file__).resolve().parents[2]
DEST=ROOT/'scenes/chapter_09_chongqing/cq_liangjiang_walk.tscn'
if DEST.exists() and '--replace' not in sys.argv: raise SystemExit('Already present; edit the native room or pass --replace.')
res=[]; defs=[]; scene=[]
def ref(kind,name,path):res.append(f'[ext_resource type="{kind}" path="res://{path}" id="{name}"]')
def node(name,kind,parent=None,props=''):
    s=f'[node name="{name}" type="{kind}"'+(f' parent="{parent}"' if parent else '')+']'
    scene.append(s+ ('\n'+props if props else ''))
def sprite(name,texture,x,y,props='',parent='Environment'):
    node(name,'Sprite2D',parent,f'position = Vector2({x}, {y})\ncentered = false\ntexture = ExtResource("{texture}")'+ ('\n'+props if props else ''))
def layer(name,cells,tileset='Quay',shade='',dy=0):
    packed=bytes(2)+b''.join(struct.pack('<hhhhhh',x,y,0,u,v,0) for (x,y),(u,v) in sorted(cells.items()))
    node(name,'TileMapLayer','Environment',f'position = Vector2(0,{dy})\ntile_set = ExtResource("{tileset}")\ntile_map_data = PackedByteArray("{b64encode(packed).decode()}")'+ ('\nmodulate = '+shade if shade else ''))
def rect(name,group,x,y,w,h):
    ident=name+'Box'
    defs.append(f'[sub_resource type="RectangleShape2D" id="{ident}"]\nsize = Vector2({w}, {h})')
    node(name,'StaticBody2D',group,f'position = Vector2({x+w/2:g}, {y+h/2:g})\ncollision_layer = 0\ncollision_mask = 0')
    node('Shape','CollisionShape2D',group+'/'+name,f'shape = SubResource("{ident}")')
def marker(group,name,x,y):node(name,'Marker2D',group,f'position = Vector2({x}, {y})')
def localsprite(name,x,y,frame,stripe,withbubble=False):
    node(name,'Node2D','NPCs',f'position = Vector2({x}, {y})')
    parent='NPCs/'+name
    node('Shadow','Polygon2D',parent,'polygon = PackedVector2Array(-11,-2,-7,-4,6,-4,11,-1,9,2,-8,2)\ncolor = Color(0.13,0.16,0.20,0.32)')
    node('Sprite','Sprite2D',parent,f'position = Vector2(0,-27)\nscale = Vector2(0.5625,0.5625)\ntexture = ExtResource("Crowd")\nregion_enabled = true\nregion_rect = Rect2({frame*64}, {stripe*96}, 64, 96)')
    if withbubble:
        scene.append(f'[node name="InteractionBubble" parent="{parent}" instance=ExtResource("Bubble")]\nposition = Vector2(0,-61)\nkind = "white"\ndialogue_id = "chongqing.street.river_porter"\ninteraction_offset = Vector2(0,61)\nroom_keys = PackedStringArray("cq_liangjiang_walk")\nmetadata/manual_prompt = true')
ref('Texture2D','QuayAtlas','assets/art/tilesets/chongqing/chaotianmen.png')
ref('TileSet','Quay','assets/tilesets/chaotianmen.tres');ref('TileSet','Dusk','assets/tilesets/chongqing_streets.tres')
ref('FontFile','Font','assets/art/ui/fonts/fusion/hanzi.otf')
ref('Texture2D','Crowd','assets/art/characters/crowds/residents.png')
ref('PackedScene','Bubble','scenes/shared/interaction_bubble.tscn')
ref('Texture2D','Sky','assets/art/backgrounds/chongqing/jiabin_dusk.png')
ref('Texture2D','Bridge','assets/art/props/chongqing_streets/qiansimen_riverwalk.png')
ref('Texture2D','Bank','assets/art/props/chongqing_streets/jialing_embankment.png')
ref('Texture2D','Front','assets/art/props/chongqing_streets/yuzhong.png')
for n in ['lighter','relief','bollards','gauge','open_bay','bales']:ref('Texture2D',n,'assets/art/props/chaotianmen/'+n+'.png')
towers=['jiangbei_low_riverfront','northbank_finance','jiangbei_cluster_residence','jiangbei_waterfront_office','ridge_pencil_residence']
for n in towers:ref('Texture2D',n,'assets/art/props/chongqing_skyline/dusk/'+n+'.png')
node('LiangjianghuiLanding','Node2D',props='texture_filter = 1\nmetadata/world_width = 1600\nmetadata/world_height = 448\nmetadata/native_click_navigation = true')
node('Environment','Node2D','.')
sprite('AirAndHills','Sky',0,0)
# Reflect only the last unbuilt part of the original sky at its edge; buildings stay separate.
sprite('DownstreamHaze','Sky',1152,0,'region_enabled = true\nregion_rect = Rect2(704,0,448,512)\nflip_h = true')
# A chosen sequence of separate near/far riverbank buildings; not a repeated skyline.
for i,(t,x,y,scale) in enumerate([(0,-18,117,0.85),(2,36,96,0.76),(3,85,55,0.9),(0,132,119,0.76),(1,184,56,0.80),(2,231,101,0.67),(0,269,118,0.75),(2,330,111,0.62),(4,424,101,0.59),(0,502,126,0.64),(0,559,130,0.59),(4,627,106,0.63),(2,682,102,0.70),(3,720,80,0.73),(1,759,64,0.8),(0,811,122,0.72),(2,862,95,0.79),(4,913,75,0.85),
        (0,958,123,.72),(2,1012,103,.68),(3,1066,85,.71),(4,1136,102,.61),
        (0,1183,125,.66),(2,1234,101,.66),(1,1320,73,.75),(3,1380,80,.76),
        (2,1445,98,.74),(0,1506,119,.77),(4,1554,89,.77)]):
    sprite('FarBank%02d'%i,towers[t],x,y, f'scale = Vector2({scale}, {scale})\nself_modulate = Color(0.68,0.68,0.88,0.86)')
layer('JialingChannel',{(x,y):((x+y*3)%4,6) for x in range(50) for y in (5,6)},'Dusk')
# The distant buildings meet an occupied, planted bank, not a sheer line of water.
# These subdued shoreline pieces stay beyond the original camera's eastern limit.
for i,(x,w,h,flip) in enumerate([(957,139,17,True),(1086,147,15,False),(1227,127,19,True),(1348,135,14,False),(1478,131,18,True)]):
    sprite('DistantQuayBank%02d'%i,'Bank',x,161-h,f'scale = Vector2({w/190:.4f}, {h/76:.4f})\nflip_h = '+str(flip).lower()+'\nself_modulate = Color(0.56,0.58,0.77,1)')
sprite('QiansimenFromTheBank','Bridge',235,66,'scale = Vector2(1.31,0.80)\nself_modulate = Color(0.85,0.76,0.84,1)')
# Both bridge ends disappear into an inhabited riverbank, not the open sky.
sprite('ShadedWestAbutment','Bank',130,85,'scale = Vector2(1.32,1.0)\nself_modulate = Color(0.76,0.75,0.87,1)')
sprite('ShadedEastAbutment','Bank',598,85,'scale = Vector2(1.32,1.0)\nflip_h = true\nself_modulate = Color(0.76,0.75,0.87,1)')
sprite('FreightLighter','lighter',154,174,'self_modulate = Color(0.69,0.65,0.75,1)')
# Two pedestrian levels: only real stair gaps breach the parapet and retaining wall.
cols=range(50)
# A riverward terrace reveals the bend between Qiansimen and the old freight quay.
# Both the upper and lower promenades remain independently traversable.
bay=range(34,41)
layer('UpperWharfPavers',{(x,y):((1,3,2,0,2,1,0)[(x+3*y)%7],1) for y in (7,8) for x in cols},shade='Color(0.88,0.85,0.96,1)')
layer('LookoutStoneDeck',{(x,6):((0,2,1,3)[x%4],1) for x in bay},shade='Color(0.88,0.85,0.96,1)')
layer('RiverRail',{(x,5 if x in bay else 6):(0 if x in (33,34,40,41) or x%9==0 else 1,3) for x in cols},shade='Color(0.89,0.84,0.86,1)',dy=12)
# Narrow stone returns join each offset fence to the original edge.
for name,x,flip in [('LookoutWestCheek',1088,False),('LookoutEastCheek',1303,True)]:
    sprite(name,'QuayAtlas',x,197,'region_enabled = true\nregion_rect = Rect2(0,96,9,32)\nflip_h = '+str(flip).lower()+'\nself_modulate = Color(0.89,0.84,0.86,1)')
layer('RetainingWall',{(x,y):((x+2*y)%4,2) for x in cols for y in (9,10)},shade='Color(0.88,0.85,0.96,1)')
layer('LowerWharfPavers',{(x,y):((0,1,3,2,1,3,0)[(x+3*y)%7],1) for x in cols for y in (11,12,13)},shade='Color(0.78,0.79,0.91,1)')
layer('WallCopings',{(x,9):(4,2) for x in cols},shade='Color(0.83,0.80,0.87,1)')
layer('MooringEdge',{(x,13):(2 if x in [0,49] else 1,3) for x in cols},shade='Color(0.76,0.74,0.86,1)')
stairs={};garden={}
for a,b in ((5,9),(20,24),(42,46)):
    for y in (9,10):
        for x in range(a,b+1):stairs[x,y]=(6,1) if a<x<b else (6 if x==a else 7,2)
    for x in (a-2,b+1):garden[x,9]=(4+x%4,3)
layer('StairReturns',stairs,shade='Color(0.86,0.82,0.88,1)')
layer('TrailingCreepers',garden)
sprite('HistoricPortersRelief','relief',351,286,'scale = Vector2(0.68,0.68)\nself_modulate = Color(0.83,0.77,0.82,1)')
sprite('LowerFloodStaff','gauge',581,284,'scale = Vector2(0.60,0.60)\nself_modulate = Color(0.9,0.82,0.85,1)')
sprite('RopeAndBollards','bollards',771,380,'self_modulate = Color(0.79,0.76,0.85,1)')
# Built into the retaining face rather than a freestanding door on the walkway.
sprite('OldWharfDoor','open_bay',975,286,'scale = Vector2(0.70,0.60)\nself_modulate = Color(0.72,0.70,0.81,1)')
sprite('PackedFreight','bales',965,321,'scale = Vector2(0.65,0.65)\nself_modulate = Color(0.78,0.73,0.82,1)')
for name,x,y,reg in [('WestLamp',38,144,(384,0)),('EastLamp',879,144,(384,0)),('NearFig',32,296,(96,0)),('WaterFig',863,293,(0,0)),('StoryPlanter',594,195,(480,0)),('EastFlowers',744,191,(480,0)),('LookoutFlowers',1063,148,(384,0)),('LookoutFig',1261,139,(0,0)),('FreightGatePlanter',1481,268,(384,0))]:
    u,v=reg
    sprite(name,'Front',x,y,f'region_enabled = true\nregion_rect = Rect2({u}, {v}, 96, 96)\nself_modulate = Color(0.85,0.81,0.94,1)')
node('NPCs','Node2D','.')
localsprite('FormerPorter',605,365,1,11,True)
localsprite('WalkCompanion',316,237,3,5)
localsprite('WaterWatcher',716,232,2,17)
localsprite('Granddaughter',510,363,3,10)
node('Promenades','Node2D','.')
marker('Promenades','WalkCompanion',434,237)
for grp in ('SpawnPoints','Exits','EncounterAnchors','Walkable','Collisions'):node(grp,'Node2D','.')
marker('SpawnPoints','from_hongyadong',61,258); marker('SpawnPoints','from_quay',1520,375)
marker('Exits','to_hongyadong',33,258); marker('Exits','to_quay',1568,375)
marker('EncounterAnchors','porter',625,385)
rect('UpperLanding','Walkable',17,232,1566,52);rect('LowerLanding','Walkable',17,354,1566,52)
rect('LookoutDeck','Walkable',1098,204,196,45)
rect('WestStair','Walkable',198,276,82,87);rect('EastStair','Walkable',678,276,82,87)
rect('FreightStair','Walkable',1382,276,82,87)
rect('PorterFoot','Collisions',594,358,22,6);rect('FamilyFoot','Collisions',499,357,22,6)
rect('MooringRope','Collisions',773,393,111,16);rect('FigBed','Collisions',53,361,51,21);rect('EastFigBed','Collisions',882,357,42,11)
DEST.write_text('[gd_scene format=3]\n\n'+'\n'.join(res)+'\n\n'+'\n\n'.join(defs+scene)+'\n')
