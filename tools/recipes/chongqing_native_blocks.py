#!/usr/bin/env python3
"""Offline authored masterplans for the Chongqing central districts.

Writes only explicitly chosen rooms, into staging by default. Keeps the story
nodes from their native source files. Coordinates are world-native tiles,
except markers and sprites (at integer pixels). Never called by the game.
"""
import argparse
import base64
import re
import struct
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
SCENES=ROOT/'scenes/chapter_09_chongqing'
ART='res://assets/art/props/chongqing_blocks/'
KIT='res://assets/tilesets/chongqing_central.tres'
PROP='res://assets/art/props/chongqing_streets/yuzhong.png'
START_RE=re.compile(r'^\[node ', re.M)
NODE_RE=re.compile(r'^\[node name="([^"]+)"[^\n]*\]\n(?:(?!\[node)[^\n]*\n)*',re.M)

def cells(x0,y0,x1,y1):
    return {(x,y) for x in range(x0,x1) for y in range(y0,y1)}

def refs(kind, k, p):
    return f'[ext_resource type="{kind}" path="{p}" id="{k}"]\n'

def layer(n, tiles, color=''):
    assert tiles
    sb=bytes(2)+b''.join(struct.pack('<hhhhhh',x,y,0,u,v,0) for (x,y),(u,v) in sorted(tiles.items()))
    return f'''[node name="{n}" type="TileMapLayer" parent="Environment"]
texture_filter = 1
tile_set = ExtResource("CentralKit")
tile_map_data = PackedByteArray("{base64.b64encode(sb).decode()}")
collision_enabled = false
{('self_modulate = Color('+color+')') if color else ''}

'''

def sprite(n, tex, x, y, flip=False, tint='', region=None):
    s=f'[node name="{n}" type="Sprite2D" parent="Environment"]\nposition = Vector2({x}, {y})\ntexture = ExtResource("{tex}")\ncentered = false\n'
    if flip: s+='flip_h = true\n'
    if tint: s+=f'self_modulate = Color({tint})\n'
    if region: s+=f'region_enabled = true\nregion_rect = Rect2{region}\n'
    return s+'\n'

def patch_markers(t, positions):
    def update(m):
        n=m[1];s=m[0]
        if n in positions and any(f' parent="{a}"' in s.splitlines()[0] for a in ['SpawnPoints','Exits','EncounterAnchors','NPCs','Objectives','Promenades']):
            return re.sub(r'(?m)^position = Vector2\([^\n]*\)',f'position = Vector2{positions[n]}',s,count=1)
        return s
    return NODE_RE.sub(update,t)

def rects(group, volumes):
    defs=body=''
    for i,(x,y,w,h) in enumerate(volumes):
        k=f'{group}{i}'
        defs+=f'[sub_resource type="RectangleShape2D" id="{k}"]\nsize = Vector2({w}, {h})\n\n'
        body+=f'''[node name="{k}" type="StaticBody2D" parent="{group}"]
position = Vector2({x+w/2:g}, {y+h/2:g})
collision_layer = 0
collision_mask = 0

[node name="Shape" type="CollisionShape2D" parent="{group}/{k}"]
shape = SubResource("{k}")

'''
    return defs, f'[node name="{group}" type="Node2D" parent="."]\n\n'+body

def pgrid(areas):
    return [tuple(v*32 for v in (x,y,x1-x,y1-y)) for x,y,x1,y1 in areas]

def pave(areas, row, offset=0):
    return {p:((0,1,3,2,1,2,0,1,3,0,1)[(p[0]*7+p[1]*3+p[1]*p[0])%11]+offset,row) for a in areas for p in cells(*a)}

def outline(areas):
    painted={}
    for x,y in areas:
        if (x,y+1) not in areas: painted[x,y]=(0 if (x-1,y) not in areas else 2 if (x+1,y) not in areas else 1,3)
    return painted

def ledge(areas):
    front={}
    for x,y in areas:
        if (x,y+1) not in areas:
            front[x,y+1]=((x+y)%4,2)
            if (x,y+2) not in areas:front[x,y+2]=((x*3+y)%4,2)
    return front

def stairs(areas):
    return {(x,y):((4 if x==a else 6 if x==c-1 else 5),2) for a,b,c,d in areas for x,y in cells(a,b,c,d)}

def stage(src, width,height, art, new_env, moves,walk, walls=(), keep_refs=(),keep_nodes=(), source_meta='' ):
    old=src.read_text()
    prefix=old[:START_RE.search(old).start()]
    prefix=re.sub(r'^\[sub_resource[^\n]*\]\n(?:(?!\[)[^\n]+\n|\n)*', '',prefix,flags=re.M)
    prefix=re.sub(r'^\[ext_resource [^\n]+ id="([^"]+)"\]\n',lambda m:m[0] if m[1] in keep_refs else '',prefix,flags=re.M)
    prefix=prefix.rstrip()+'\n'+refs('TileSet','CentralKit',KIT)+refs('Texture2D','StreetProps',PROP)
    for tex,file in art.items():
        path=file if file.startswith('res:') else ART+file+'.png'
        prefix+=refs('FontFile' if tex=='CentralFont' else 'Texture2D',tex,path)
    shape_nodes=''
    for group,volumes in [('Walkable', walk),('Collisions',walls)]:
        if volumes:
            sub,nodes=rects(group,volumes)
            prefix+='\n'+sub
            shape_nodes+=nodes
    rest=[]
    for m in list(NODE_RE.finditer(old))[1:]:
        header=m[0].splitlines()[0]
        parent=re.search(r' parent="([^"]+)"',header)
        if not parent: continue
        pp=parent[1];n=m[1]
        if n in keep_nodes or (pp!='Environment' and not pp.startswith('Environment/') and pp.split('/')[0] not in {'Collisions','Walkable'} and n not in {'Collisions','Walkable','Environment'}):
            rest.append(m[0])
    previous=list(NODE_RE.finditer(old))[0][0]; previous=re.sub(r'(?m)^metadata/world_width = \d+$',f'metadata/world_width = {width}',previous);previous=re.sub(r'(?m)^metadata/world_height = \d+$',f'metadata/world_height = {height}',previous)
    return prefix.rstrip()+'\n\n'+previous.rstrip()+'\n'+source_meta+'\n[node name="Environment" type="Node2D" parent="."]\n\n'+new_env+patch_markers(''.join(rest), moves)+shape_nodes

def native_shibati():
    # Retain both top exits; expand into a downhill loop and a third stair
    # before the food lane. The hut court crosses behind the normal stair.
    plats=[(0,6,14,9),(10,12,34,15),(15,16,22,18),(9,20,17,22),(15,20,38,23),(25,26,46,30)]
    flights=[(10,8,14,13),(24,14,28,21),(16,14,19,17),(16,17,19,21),(32,22,36,27)]
    walk=plats+flights
    walkway=set().union(*(cells(*a) for a in walk))
    w,h=1472,960
    base=f'[node name="TerrainTone" type="ColorRect" parent="Environment"]\noffset_right = {w}.0\noffset_bottom = {h}.0\nmouse_filter = 2\ncolor = Color(0.24,0.32,0.30,1)\n\n'
    base+=sprite('HazyUpperCity','Sky',0,0)
    base+='[node name="SkylineAssets" parent="Environment" instance=ExtResource("Skyline")]\n\n'
    base+=layer('HillstoneBacking',pave([(0,5,46,30)],4))
    base+=sprite('WestNaturalSlopeBase','Outcrop',11,553,False,'0.73,0.77,0.76,1')
    base+=sprite('BelowTheWestTerrace','Outcrop',90,632,True,'0.82,0.85,0.82,1')
    base+=sprite('OldRetainingSlopeEast','Outcrop',1117,383,True,'0.69,0.75,0.72,1')
    base+=layer('TerraceWallFaces',ledge(walkway))
    base+=layer('WellWornPaving',pave(plats,0))
    base+=layer('StairFlights',stairs(flights))
    base+=layer('TerraceGuardCaps',outline(walkway))
    base+=sprite('NorthCourtyardMain','LaneHouse',37,18)
    base+=sprite('NorthBendHouse','TeaHouse',314,28,True,'0.86,0.86,0.89,1')
    base+=sprite('JadeLaneMidShop','LaneHouse',451,210,False,'0.89,0.88,0.84,1')
    base+=sprite('WorkshopLandingFacade','Market',904,285)
    base+=sprite('QuietSideCourtyard','TeaHouse',301,480)
    base+=sprite('LowerMainTeaShop','LaneHouse',1098,459,True,'0.86,0.86,0.91,1')
    base+=sprite('LowerMarketStorefront','Market',944,539)
    base+=sprite('LowerGateHouse','Market',804,737,True,'0.83,0.82,0.81,1')
    base+=sprite('LowestMarketFront','TeaHouse',1219,666,True,'0.81,0.82,0.82,1')
    for n,x,y,u,v in [('NorthShadedFig',-33,101,0,0),('MiddlePots',673,301,480,192),('CornerTeaCart',646,565,384,96),('LowerStoreBasket',1123,552,480,192),('UpperPlanter',373,125,384,0),('PottedBayForTea',310,564,384,0),('ASeatOnTheLedge',399,566,384,192)]:
        base+=sprite(n,'StreetProps',x,y,region=(u,v,96,96))
    return stage(SCENES/'cq_shibati_lower.tscn',w,h,
        {'LaneHouse':'lane_house','TeaHouse':'tea_house','Market':'market_shop','Outcrop':'sandstone_outcrop'},base,
        {'from_jiaochangkou':(93,245),'from_food_lane':(1326,890),'to_jiaochangkou':(65,243),'to_food_lane':(1392,890),
         'confirm_levels':(524,425),'first_landing':(376,343),'second_landing':(821,555),'side_alley':(626,541),
         'Guide':(570,404),'Sister':(651,531),'MarketBuyer':(1006,706),'Customer':(285,242)},
        pgrid(walk),[(554,397,16,9),(643,524,14,9),(1000,700,16,9),(278,236,16,9)],
        keep_refs=('Sky','Skyline','CqFont','Crowd','Prompt','LocalCast'))

def terrain(w,h,sky='', background='0.22,0.28,0.29,1'):
    scene=f'''[node name="GroundMass" type="ColorRect" parent="Environment"]
offset_right = {w}.0
offset_bottom = {h}.0
mouse_filter = 2
color = Color({background})

'''
    if sky: scene+=sprite('Atmosphere','Sky',0,0)+'[node name="SkylineAssets" parent="Environment" instance=ExtResource("Skyline")]\n\n'
    return scene

def prop(n, x, y, u, v, tint=''):
    return sprite(n,'StreetProps',x,y,tint=tint,region=(u,v,96,96))

def place(n, asset, x, foot, *, flip=False, tint=''):
    h={'Dept':315,'Mixed':245,'Metro':128,'Restaurant':162,'Tea':166,'Market':99,'Bayu':174}[asset]
    return sprite(n,asset,x,foot-h,flip,tint)

def sign(n,message,x,y,width):
    return f'''[node name="{n}" type="Label" parent="Environment"]
offset_left = {x}.0
offset_top = {y}.0
offset_right = {x+width}.0
offset_bottom = {y+24}.0
mouse_filter = 2
theme_override_colors/font_color = Color(0.96, 0.91, 0.80, 1)
theme_override_colors/font_outline_color = Color(0.15, 0.20, 0.22, 1)
theme_override_constants/outline_size = 2
theme_override_fonts/font = ExtResource("CentralFont")
theme_override_font_sizes/font_size = 15
text = "{message}"
horizontal_alignment = 1
vertical_alignment = 1

'''

CENTRAL={'CentralFont':'res://assets/art/ui/fonts/noto_sc.otf','Dept':'dept_store','Mixed':'mixeduse',
         'Metro':'station_portal','Restaurant':'red_front','Tea':'tea_house','Market':'market_shop','Bayu':'lane_house'}

def jiaochangkou():
    # Wide station-side pavement, two crossings, then a south terrace and
    # downhill landing at the turn into Shibati, outside the line of traffic.
    w,h=1408,736
    pavement=[(0,6,44,8),(0,12,44,15),(30,14,44,17),(30,18,42,21),(35,20,43,23)]
    crossings=[(6,7,9,13),(24,7,27,13)]
    flights=[(31,16,35,19),(36,20,40,22)]
    walk=[(20,211,1356,260),(192,246,288,400),(768,245,864,400),(20,380,1376,476),
          *pgrid(pavement[2:]+flights)]
    pave_set=set().union(*(cells(*r) for r in pavement+crossings+flights))
    t=terrain(w,h,'sky')+layer('CityStoneAtRetainingEdge',pave([(0,12,44,23)],4))
    t+=layer('TerraceFace',ledge(pave_set))+layer('StationAndStairheadPaving',pave(pavement+crossings,1))
    # Preserve the live two-way carriageway and its original tactile roadway marks.
    source=(SCENES/'cq_jiaochangkou_upper.tscn').read_text()
    for m in NODE_RE.finditer(source):
        if m[1] in ['ZhongxingRoad','StationTactileWalk','ZebraStripes','YellowDivision','DirectionMarkings','StoneKerbs','StopBars']:
            t+=m[0]
    t+=layer('DownhillSteps',stairs(flights))+layer('TerraceEdge',outline(pave_set))
    t+=place('MainStationEntry','Metro',36,209)
    t+=place('StationNoodleBlock','Mixed',236,210)
    t+=place('NorthMixedUseAnchor','Dept',490,210,tint='0.88,0.91,0.93,1')
    t+=place('StationEastBakery','Mixed',817,211,flip=True,tint='0.86,0.88,0.89,1')
    t+=place('PortalWalkCorner','Restaurant',1063,212,tint='0.85,0.88,0.90,1')
    t+=place('DownhillStore','Bayu',712,649,tint='0.86,0.87,0.91,1')
    t+=place('StoneTurnTeaRoom','Tea',-6,705,flip=True,tint='0.80,0.83,0.84,1')
    t+=sign('OnStationFascia','1  2  较场口',57,105,156)
    t+=sign('ShibatiStepSign','十八梯  ↓',1150,522,109)
    for m in NODE_RE.finditer(source):
        if m[1] in ['Traffic406','Traffic602','Traffic1033','Lamp455','Lamp967','Signal300','Signal877','UpperTree1131']:
            t+=m[0]
    for a,x,y in [('StationKioskTree',-38,115),('LandingFoliage',1277,445)]:
        t+=prop(a,x,y,0,0)
    return stage(SCENES/'cq_jiaochangkou_upper.tscn',w,h,CENTRAL,t,
        {'to_shibati':(1253,693),'from_shibati':(1214,674),'TaxiQueue':(463,434)},
        [(x,y,X-x,Y-y) for x,y,X,Y in walk[:4]]+walk[4:],[(170,225,14,8),(607,224,15,7)],
        keep_refs=('Sky','Skyline','Yuzhong','Fronts','CqFont','Crowd','Prompt','LocalCast'))

def food_lane():
    # Below the family shop terrace, a small market court can be traversed
    # between two stairs. The east way no longer exits straight along a strip.
    w,h=1280,704
    upper=(0,10,40,13)
    lower=(5,15,38,20)
    east=(33,19,40,22)
    land=[upper,lower,east,(22,9,26,11),(4,9,7,11)]
    flights=[(7,12,11,16),(31,12,35,16)]
    field=set().union(*(cells(*r) for r in land+flights))
    t=terrain(w,h)+layer('MarketHillsideUnderlay',pave([(0,6,40,22)],4))
    t+=layer('StreetRetainingCourses',ledge(field))+layer('TwoMarketLevels',pave(land,0))
    t+=layer('MarketStairFlights',stairs(flights))+layer('LowStoneGuards',outline(field))
    t+=place('TeaShopAtShibati','Bayu',34,324,tint='0.89,0.90,0.87,1')
    t+=place('UpperApothecary','Tea',312,320,flip=True,tint='0.82,0.86,0.82,1')
    t+=place('UpperNoodleShop','Market',498,322,tint='0.87,0.88,0.91,1')
    t+=place('FamilyHotpotEntrance','Restaurant',640,320)
    t+=place('StairHeadMerchants','Mixed',921,320,tint='0.83,0.87,0.83,1')
    t+=prop('SideCourtyardWorkBench',392,422,384,96)
    t+=prop('CoveredServiceCounter',680,421,480,96)
    t+=sign('HotpotFascia','家常火锅',692,211,163)
    t+=sign('JiefangbeiLaneSign','解放碑  →',1119,530,116)
    t+=prop('LeftBasketDelivery',47,230,480,192)+prop('SnackCart',106,225,288,96)
    t+=prop('LowerMarketAwning',148,423,480,96)+prop('RoofSideTeaUrn',895,428,384,96)
    t+=prop('EastColdMorningFig',1218,212,96,0)
    t+=prop('SteamOutside',847,252,192,384)
    t+=prop('BackCourtShopBasket',568,421,480,192)
    t+=prop('StoneWallRestBench',809,423,384,192)
    t+=prop('StairheadFig',1103,419,0,0,'0.86,0.88,0.87,1')
    return stage(SCENES/'cq_food_lane.tscn',w,h,CENTRAL,t,
        {'from_jiefangbei':(1142,653),'to_jiefangbei':(1211,655),'from_hotpot_shop':(769,352),
         'food_vendor':(188,334),'Vendor':(186,325),'LookingForSupper':(537,370),'QueueingNeighbor':(841,357),
         'to_hotpot_shop':(768,330)},
        pgrid(land+flights),[(175,317,13,10),(534,367,12,7),(835,353,14,8),
                            (226,483,61,22),(895,481,27,12),(401,484,37,13),(615,488,40,14),(718,487,43,12),(849,487,49,10)],
        keep_refs=('4_lvqva','5_vwnk4','6_mal00','LocalCast'))

def jiefangbei():
    # Clear cross-shaped shopping hall: north and south arms meet a real
    # paved forecourt around the clock. Central bed hides no passable ground.
    w,h=1344,672
    streets=[(0,6,42,9),(13,5,19,10),(0,8,8,16),(12,8,22,16),(26,8,42,16),
             (5,12,38,16),(0,16,42,18),(12,17,22,21)]
    planted=[(8,9,12,12),(22,9,26,12),(0,18,11,21),(23,18,42,21)]
    t=terrain(w,h,'sky','0.21,0.23,0.30,1')+layer('LowBlocksBeyondTheWalk',pave([(0,7,42,21)],4),'0.80,0.83,0.93,1')
    t+=layer('CrossOfGraniteStreets',pave(streets,1),'0.90,0.89,1,1')
    t+=layer('SquareStoneInlay',pave([(12,9,22,14),(6,14,37,15)],0),'0.89,0.85,0.86,1')
    t+=layer('HardEdgedRainGardens',pave(planted,4),'0.87,0.91,0.95,1')
    t+=place('NorthDepartmentStore','Dept',6,194,tint='0.88,0.88,0.96,1')
    t+=place('MinquanWestBookshop','Mixed',250,191,tint='0.82,0.82,0.91,1')
    t+=place('OfficesAtMinzuCorner','Dept',606,191,flip=True,tint='0.72,0.79,0.92,1')
    t+=place('OldPrintOffice','Mixed',919,195,tint='0.83,0.84,0.92,1')
    t+=place('ClockSquareBakery','Restaurant',1073,195,tint='0.74,0.81,0.90,1')


    for a,x,y,u,v in [('PlanterNW',278,265,384,0),('CanopyNE',693,267,192,0),('StallAtSouthCross',865,430,288,96),('EastJunctionFig',1261,145,288,0),('OldSquareShopStand',56,311,384,96),('SouthPlantingFig',250,466,288,0),('SoutherlyBench',310,500,384,192),('SouthShadeLamp',671,462,96,96)]:
        t+=prop(a,x,y,u,v,'0.80,0.82,0.93,1')
    t+=sign('DirectionalEast','洪崖洞  →',1169,224,104)
    return stage(SCENES/'cq_jiefangbei.tscn',w,h,CENTRAL,t,
        {'from_food_lane':(191,407),'from_hongyadong':(1210,253),'to_hongyadong':(1267,257),
         'to_inn':(814,224),'from_inn':(814,259),'to_food_lane':(147,397),'Sightseer':(403,527)},
        pgrid(streets),[(490,279,55,35),(851,285,35,46),(888,484,40,27)],
        keep_refs=('Sky','Skyline','InnArt','Monument','Crowd','CqFont','Prompt','LocalCast'),
        keep_nodes=('LiberationMonument','ClockInn'))


if __name__=='__main__':
    commands={'shibati_lower':native_shibati, 'jiaochangkou_upper':jiaochangkou, 'food_lane':food_lane, 'jiefangbei':jiefangbei}
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('name',choices=commands.keys())
    ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--replace',action='store_true')
    opt=ap.parse_args()
    dest=opt.out.resolve()
    if dest.exists() and not opt.replace: ap.error('output already exists; provide --replace to replace that specific scene')
    dest.write_text(commands[opt.name]().rstrip()+'\n')
