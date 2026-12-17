"""Bake Chapter 8's authored route. Never run on game start.
python tools/build_wulingyuan.py --replace-scenes   (explicitly discards manual scene edits)
python tools/build_wulingyuan.py --ladder-only      (Tianmen only)
"""
from pathlib import Path
from base64 import b64encode
import math,random,struct,sys
D=Path('scenes/chapter_08_zhangjiajie')
LADDER_ONLY = '--ladder-only' in sys.argv
if not LADDER_ONLY and '--replace-scenes' not in sys.argv:raise SystemExit('Use --replace-scenes to overwrite the generated locations.')
(D/'parts').mkdir(parents=True,exist_ok=True)
R=random.Random(6341)
keys=['wulingyuan_south_gate','golden_whip_stream','shuirao_simen','bailong_station','yuanjiajie_ridge','tianmen_ladder']
def node(name,typ,parent='.',attrs=''):
    kind=('type="'+typ+'"') if not typ.startswith('$') else ''
    base=f'parent="{parent}"' if parent else ''
    instance=f'instance=ExtResource("{typ[1:]}")' if not kind else ''
    return f'\n[node name="{name}" {kind} {base}{instance}]\n{attrs}\n'
def pos(x,y):return f'position = Vector2({x}, {y})\n'
def res(i,path,t='Texture2D'):return f'[ext_resource type="{t}" path="res://{path}" id="{i}"]\n'
def build_lift():
    # Orthographic, 32 px / m. Nested meshes are editable in their native scene.
    head='[gd_scene format=3]\n'
    body=node('BailongLift','Node3D',None)
    body+=node('StraightOn','Camera3D','.', 'position = Vector3(0, 0, 16)\nprojection = 1\nsize = 37.0\ncurrent = true')
    for k,v in [('Steel','233443'),('Jade','3c6f77'),('Silver','a8bdb4'),('Trim','e8c17b'),('Glass','437c91'),('Shade','152632'),('Glint','8ecacf'),('Doors','30515c'),('Lamp','ffbf49')]:
        color=', '.join(str(round(i/255,4)) for i in bytes.fromhex(v))
        head+=f'\n[sub_resource type="StandardMaterial3D" id="{k}"]\nshading_mode = 0\nalbedo_color = Color({color}, 1)\n'
    boxes={}
    def bar(group,name,x,y,z,w,h,dep,p,angle=0):
        nonlocal head,body
        key=(w,h,dep,p)
        if key not in boxes:
            boxes[key]='Mesh'+str(len(boxes))
            head+=f'\n[sub_resource type="BoxMesh" id="{boxes[key]}"]\nmaterial = SubResource("{p}")\nsize = Vector3({w/32}, {h/32}, {dep/32})\n'
        body+=node(name,'MeshInstance3D',group,f'position = Vector3({x/32}, {y/32}, {z/32})\nrotation_degrees = Vector3(0, 0, {angle})\nmesh = SubResource("{boxes[key]}")')
    for lane,x in enumerate([-92,0,92]):
        bay=['West','Central','East'][lane]
        body+=node(bay,'Node3D')
        for i in [-1,1]:
            side='Left' if i<0 else 'Right'
            bar(bay,side+'Beam',x+i*43,16,0,10,1136,10,'Steel')
            bar(bay,side+'Sun',x+i*43+2,16,6,3,1136,2,'Silver')
        for j in range(15):
            y=-536+j*76
            bar(bay,'Cross'+str(j),x,y,-4,86,5,6,'Steel')
            bar(bay,'Strut'+str(j),x,y+38,-6,110,4.5,4,'Jade',42*(-1)**j)
            bar(bay,'Rim'+str(j),x,y+38,-3,109,1,1,'Silver',42*(-1)**j)
        cabin=bay+'Car';body+=node(cabin,'Node3D','.',f'position = Vector3({x/32}, {[-23,-512,233][lane]/32}, 0)')
        for i,(y,w,h,c) in enumerate([(44,89,12,'Steel'),(47,84,3,'Silver'),(-34,90,13,'Steel'),(-31,87,5,'Trim'),(4,87,70,'Shade'),(39,89,3,'Trim')]):
            bar(cabin,'Frame'+str(i),0,y,16,w,h,9,c)
        for i in range(4):
            xx=-30+20*i
            bar(cabin,'Glass'+str(i),xx,6,24,18,60,3,'Glass' if i in [0,3] else 'Doors')
            bar(cabin,'Glint'+str(i),xx+5,6,26,2,60,1,'Glint')
            bar(cabin,'Sill'+str(i),xx,-17,26,18,2,1,'Silver')
        bar(cabin,'Signal',0,43,25,20,3,1,'Lamp')
    (D/'parts/bailong_lift.tscn').write_text(head+body)
def area(x,y,w,h):
    return [(u,v) for v in range(y,y+h) for u in range(x,x+w)]
def stream_fork_cliffs(bed, floor):
    # The west-bank rock strip is a drop, not a walking surface. Connect the
    # upper bridge path to the fork by a distinct two-tile stone stair instead.
    face = [(14, y) for y in range(10, 16)] + [(12, 15), (13, 15)]
    for x, y in face:
        floor.pop((x, y), None)
        bed[x, y] = (4 + (x * 3 + y) % 4, 1)
    for y in range(10, 14):
        floor[12, y] = (8, 1)
        floor[13, y] = (9, 1)
    for x in (12, 13):
        floor[x, 14] = (4 + x % 4, 0)
    for x in (12, 13, 14):
        floor[x, 16] = (8 + x % 4, 0)

class Plan:
    def __init__(s,id,w,h,back,atlas='wulingyuan',script=''):
        s.id=id;s.w=w;s.h=h;s.layers=[];s.shore={}
        s.floor={};s.bed={};s.rails={};s.water={};s.detail={};s.raw='';s.header='[gd_scene format=3]\n'
        s.header+=res('Trail',f'assets/tilesets/{atlas}.tres','TileSet')+res('Residents','assets/art/characters/crowds/residents.png')+res('Bubble','scenes/shared/interaction_bubble.tscn','PackedScene')
        if script:s.header+=res('Grade',script,'Script')
        attrs='script = ExtResource("Grade")\n' if script else ''
        s.raw=node(keys[id],'Node2D',None,attrs+f'metadata/world_width = {w*32}\nmetadata/world_height = {h*32}')
        for grp in ['Environment','NPCs','SpawnPoints','Objectives','Exits']:s.raw+=node(grp,'Node2D')
        s.names={};s.resources=[]
        if back:s.sprite('Backdrop',back,0,0,-10,'backgrounds')
    def resource(s,key,folder):
        if key not in s.resources:
            s.header+=res(key,'assets/art/'+folder+'/zhangjiajie/'+key+'.png')
            s.resources.append(key)
    def sprite(s,name,key,x,y,z=1,folder='props',extra=''):
        s.resource(key,folder)
        index=s.names.get(name,0);s.names[name]=index+1
        s.raw+=node(name+('_'+str(index) if index else ''),'Sprite2D','Environment',pos(x,y)+f'centered = false\nz_index = {z}\ntexture = ExtResource("{key}")\n'+extra)
    def text(s,name,p,x,y,w,h,txt,fs=11):
        s.raw+=node(name,'Label',p,f'''offset_left = {x}
offset_top = {y}
offset_right = {x+w}
offset_bottom = {y+h}
mouse_filter = 2
theme_override_colors/font_color = Color(1, 0.91, 0.7, 1)
theme_override_font_sizes/font_size = {fs}
text = "{txt}"
horizontal_alignment = 1
vertical_alignment = 1''')
    def sign(s,key,x,y,text):
        s.sprite(key,'waypost',x,y)
        s.text('Lettering','Environment/'+key,8,11,105,28,text,11)
    def inscription(s,key,x,y,name):
        s.sprite(key,'tianmen_tablet',x,y)
        s.raw+=node('Inscription','CenterContainer','Environment/'+key,
            f'offset_right = 56.0\noffset_bottom = 42.0\nmouse_filter = 2\nmetadata/word = "{name}"')
    def actor(s,name,x,y,row,dialogue='',facing=0,kind=None):
        who='NPCs/'+name
        s.raw+=node(name,'Node2D','NPCs',pos(x,y)+f'z_index = 4\nmetadata/dialogue_id = "{dialogue}"')
        s.resource('shadow','props')
        s.raw+=node('Shadow','Sprite2D',who,'texture = ExtResource("shadow")')
        s.raw+=node('Sprite','Sprite2D',who,pos(0,-26)+f'scale = Vector2(0.59375, 0.59375)\ntexture = ExtResource("Residents")\nregion_enabled = true\nregion_rect = Rect2({64*facing}, {row*384}, 64, 96)')
        if kind is None:kind = 'blue' if dialogue in ('zjj.hiker','zjj.mei.ford') else 'orange' if name=='Mei' else 'white'
        if dialogue:s.raw+=node('InteractionBubble','$Bubble',who,pos(0,-66)+f'kind = "{kind}"\ndialogue_id = "{dialogue}"\ninteraction_offset = Vector2(0, 66)\ninteraction_radius = 61.0')
    def pine(s,x,y,i):s.sprite('Pine','pine_'+str(i),x-72,y-150)
    def shrubs(s,x,y,u):
        for i in range(x,u,66):s.sprite('Ferns','scrub_'+str(R.randrange(4)),i,y+R.randint(-7,7))
    def mark(s,kind,name,x,y,meta=''):s.raw+=node(name,'Marker2D',kind,pos(x,y)+meta)
    def spawn(s,x,y,backx=None,backy=None):
        s.mark('SpawnPoints','Arrival',x,y)
        if backx:s.mark('SpawnPoints','Returning',backx,backy)
    def goal(s,name,x,y,to=None):
        grp='Exits' if to is not None else 'Objectives'
        meta = ('metadata/destination = "'+keys[to]+'"\n' if to is not None else '')+'metadata/interaction = true'
        s.mark(grp,name,x,y,meta)
    def foundation(s,y):
        for cell in area(0,y,s.w,s.h-y):s.bed[cell]=(R.randrange(12,16),0)
    def path(s,x,y,w,h,mat=0):
        for cell in area(x,y,w,h):
            u,v=cell;c=R.randrange(4)
            s.floor[cell]={'stair':(8 if u==x else 9 if u==x+w-1 else 11,1),'deck':(c+4,6),'ford':(c+12,5),'drain':(8+c,6)}.get(mat,(mat+c,0) if type(mat)==int else None)
    def rail(s,x,y,w):
        for u in range(w):s.rails[x+u,y]=(0 if u==0 else 2 if u==w-1 else 1 if u%2 else 3,6)
    def cliff(s,x,y,w,h):
        for cell in area(x,y,w,h):s.bed[cell]=(R.randrange(4,8),1)
    def creek(s,x,y,w,h):
        for cell in area(x,y,w,h):s.water[cell]=(R.randrange(4),1)
    def build(s):
        # Native two-by-two rock/earth/water studies join on world coordinates.
        if s.id!=5:
            for layer in (s.bed,s.water,s.shore,s.floor):
                for (x,y),(u,v) in layer.items():
                    if v==0 or (v==1 and u<8):layer[x,y]=(u//4*4+x%2+2*(y%2),v)
        if LADDER_ONLY and s.id != 5:return
        def layer(name,tiles,z):
            data=bytearray(struct.pack('<h',0))
            for (x,y),(u,v) in sorted(tiles.items()):
                assert 0<=x<s.w and 0<=y<s.h,(name,x,y)
                data+=struct.pack('<hhhhhh',x,y,0,u,v,0)
            if tiles:s.raw+=node(name,'TileMapLayer','Environment',f'z_index = {z}\ntile_map_data = PackedByteArray("{b64encode(data).decode()}")\ntile_set = ExtResource("Trail")')
        def borders(tiles,name,row,z):
            outlines={};corners={}
            for (x,y),tile in tiles.items():
                if row==2 and tile[1]==5:continue
                mask=sum(1<<b for b,(i,j) in enumerate(((0,-1),(1,0),(0,1),(-1,0))) if (x+i,y+j) not in tiles)
                if mask:outlines[x,y]=(mask,row)
                for j in [-1,1]:
                    for i in [-1,1]:
                        if (x+i,y+j) not in tiles and (x+i,y) in tiles and (x,y+j) in tiles:
                            corners[x,y]=((row-2)*4+(i>0)+2*(j>0),5)
            layer(name+'Edge',outlines,z);layer(name+'Corners',corners,z)
        for cell in s.bed:
            if cell not in s.floor and cell not in s.water and s.bed[cell][1]==0 and s.bed[cell][0]>=12 and R.random()<.52:s.detail[cell]=(R.randrange(12,16),6)
        for cell in s.shore:s.detail.pop(cell,None)
        s.water.update(s.shore)
        if s.id==1:
            # Rock cut fronts are never an extension of the walkable top.
            fronts=area(1,15,8,2)+area(9,18,8,1)+area(29,17,10,1)+area(39,15,7,2)+area(45,10,2,2)+area(46,12,1,3)
            faces={(x,y):(4+x%2+2*(y%2),1) for x,y in fronts}
            faces.update({pt:uv for pt,uv in s.floor.items() if uv[1]==1 and 4<=uv[0]<8})
            for pt in faces:s.floor.pop(pt,None)
            layer('RockCuts',faces,-2)
            for (x,y),(u,v) in s.water.items():
                if (x-1,y) not in s.water or (x+1,y) not in s.water:s.water[x,y]=(12+2*int((x+1,y) not in s.water)+y%2,v)
        layer('Ground',s.bed,-6);layer('Moss',s.detail,-5);layer('Water',s.water,-4);borders(s.water,'Stream',3,-3)
        layer('Footpath',s.floor,-2)
        if not s.layers:borders(s.floor,'Steps',2,-1)
        for name,tiles,z in s.layers:layer(name,tiles,z)
        layer('SafetyRail',s.rails,0)
        (D/(keys[s.id]+'.tscn')).write_text(s.header+s.raw)
if not LADDER_ONLY:build_lift()
# Forest Park South Gate: lowered plaza, elevated trailhead and shelter.
s=Plan(0,30,15,'forest_gate');s.foundation(7)
s.cliff(15,8,15,2);s.path(2,8,12,5);s.path(5,13,6,2)
s.path(12,10,7,3);s.path(17,6,3,5,'stair');s.path(17,6,12,2,4);s.path(24,6,4,3,4)
s.rail(20,5,4);s.rail(14,9,3)
s.sprite('Office','ticket_shelter',8,111);s.text('Name','Environment/Office',55,55,146,22,'FOREST PARK  /  SOUTH',11)
s.sprite('Routes','trail_map',278,168);s.sprite('Seat','bench',368,414)
s.sign('Stream',754,116,'Golden Whip  >')
s.actor('Mei',335,294,1,'zjj.mei.gate')
s.actor('Hiker',108,280,4,'',2)
s.actor('Ranger',693,218,6,'',1)
s.pine(496,243,0);s.pine(927,235,1);s.pine(3,370,3)
s.shrubs(-25,418,140);s.shrubs(456,417,590);s.shrubs(645,338,945)
# A visible day-trip shortcut for a visitor previewing only Tianmen.
s.sign('DayTrip',31,373,'Tiānmén  >')
s.goal('Trip',227,442,5);s.mark('SpawnPoints','FromTianmen',238,397)
s.spawn(208,302,781,228);s.goal('Next',882,223,1);s.build()
# Golden Whip Stream: either take the stepping stones or follow the upstream footbridge.
s=Plan(1,48,20,'ravine');s.foundation(8)
s.cliff(0,9,19,2);s.cliff(31,9,17,2)
s.creek(19,8,11,12);s.creek(17,14,3,6);s.creek(30,8,3,5);s.creek(29,17,3,3)
s.path(1,12,11,3,8);s.path(9,12,3,5,'stair');s.path(9,16,8,2,4)
s.path(12,9,3,8,8);s.path(12,8,7,2,4);s.path(19,8,14,2,'deck')
s.path(33,8,6,3,4);s.path(33,10,3,6,'stair');s.path(29,14,10,3,4)
s.path(17,16,6,1,'ford');s.path(22,15,8,1,'ford')
s.path(36,12,10,3,8);s.path(42,9,3,4,'stair');s.path(42,8,5,2,4)
s.rail(19,7,14);s.rail(0,11,8);s.rail(36,11,6)
s.sign('South',23,313,'<  South Gate');s.sign('Hub',1345,176,'Shuirao Simen  >')
s.actor('Mei',357,407,1,'zjj.mei.ford')
s.actor('Walker',1161,500,5,'',1);s.actor('Photographer',500,302,0,'',2)
for x,y,i in [(99,264,0),(226,289,1),(302,316,2),(66,608,1),(224,618,0),(1214,256,3),(1280,296,1),(1543,399,2),(1374,621,0),(1474,609,3),(1243,632,2)]:s.pine(x,y,i)
for x,y,u in [(156,290,309),(0,473,227),(508,364,534),(48,591,398),(1083,571,1398),(1384,576,1491)]:s.shrubs(x,y,u)
# Continue the stream beneath each sloping bank. Keep additions separate
# from the original PRNG stream to avoid rerolling the rest of the trail.
for cell in area(17,12,2,2)+area(30,16,2,1)+area(30,13,2,1):
    s.shore[cell]=(sum(cell)%4,1)
# Break up the square river margins without obscuring the two crossing choices.
for i,(x,y) in enumerate([(448,304),(448,472),(896,304),(896,472)]):
    s.sprite('Riverbank','golden_whip_bank_'+str(i),x,y,-2)
s.sprite('FordRoot','stream_exposed_roots',460,441,-1)
s.sprite('RockPoolFern','stream_fern_cobbles',505,365,-1)
s.sprite('BridgeBank','stream_pine_ledge',920,400,-1)
s.sprite('UpstreamRoots','stream_exposed_roots',1163,330,-1)
s.mark('Objectives','Upstream',824,301,'metadata/interaction = true\nmetadata/proximity_only = true')
stream_fork_cliffs(s.bed, s.floor)
s.spawn(147,437,1371,292);s.goal('Previous',56,427,0);s.goal('Next',1460,290,2);s.build()
# Four Gates is a transfer, not a claim that the next cliff is within a few steps.
s=Plan(2,29,16,'four_gates');s.foundation(7)
s.creek(0,7,12,3)
for cell in area(12,7,17,3):s.bed[cell]=(R.randrange(4,8),0)
s.creek(0,10,5,6);s.path(1,8,11,2,'deck');s.rail(1,7,11)
s.path(9,10,3,3,'stair');s.path(8,12,17,3,4);s.path(14,10,12,2,0);s.path(14,12,12,1,'drain')
s.sprite('Shuttle','valley_shuttle',570,218);s.sign('Stop',420,247,'Bailong lift  >')
s.sign('Path',24,176,'<  Trail');s.sprite('Seat','bench',625,321,extra='metadata/foot_obstacle = Rect2(-5, 24, 97, 18)')
s.pine(201,445,2);s.pine(904,214,1);s.shrubs(220,474,820)
s.header+=res('Bay','assets/tilesets/bund_streets.tres','TileSet')
bay=b'\0\0'+b''.join(struct.pack('<6h',x,y,0,7 if y==9 else (x+y)%4,2,0) for y,xs in {7:range(19,29),8:range(17,29),9:range(17,29)}.items() for x in xs)
s.raw+=node('ShuttlePullOff','TileMapLayer','Environment','z_index = -3\ntile_map_data = PackedByteArray("'+b64encode(bay).decode()+'")\ntile_set = ExtResource("Bay")')
s.actor('Driver',553,365,3,'zjj.driver');s.actor('Traveller',796,365,7,'',1)
s.sprite('StreamBank','stream_fern_cobbles',158,461,-1)
s.sprite('RootsUnderPine','stream_exposed_roots',46,342,-1)
s.spawn(138,305,627,422);s.goal('Previous',62,301,1);s.goal('Next',744,352,3);s.build()
s=Plan(3,30,43,'bailong');s.foundation(37);s.cliff(11,38,19,2)
s.path(1,39,12,3,4);s.path(11,37,4,4,'stair');s.path(11,37,15,2,4);s.path(16,36,9,2)
s.rail(2,38,7);s.rail(22,35,3);s.rail(16,35,3)
s.header+=res('Lift','scenes/chapter_08_zhangjiajie/parts/bailong_lift.tscn','PackedScene')
s.raw+=node('Shaft','SubViewportContainer','Environment','''offset_left = 480.0
offset_right = 800.0
offset_bottom = 1184.0
mouse_filter = 2
texture_filter = 1''')
s.raw+=node('World','SubViewport','Environment/Shaft','''transparent_bg = true
own_world_3d = true
size = Vector2i(320, 1184)
render_target_update_mode = 1''')
s.raw+=node('Lift','$Lift','Environment/Shaft/World')
s.mark('Objectives','Top',640,176)
s.mark('Objectives','CarFloor',640,1131)
s.sign('Bus',22,1168,'<  Valley bus');s.sign('LiftEntry',338,1101,'Bailong  >')
s.pine(198,1196,2);s.pine(836,1155,0);s.pine(903,1201,1);s.pine(925,1329,2);s.shrubs(501,1301,859)
s.actor('Attendant',550,1190,3,'zjj.attendant');s.actor('Waiting',747,1199,7,'',1)
s.spawn(143,1297,624,1206);s.goal('Previous',55,1300,2);s.goal('Next',640,1164,4);s.build()
s=Plan(4,48,16,'')
for key,layer,factor in [('distant_reserve',-12,.64),('sandstone_slots',-11,.34),('southern_column',-10,.07)]:
    s.sprite(key,key,0,0,layer,'backgrounds','metadata/parallax = '+str(factor))
s.foundation(12);s.cliff(1,11,47,5);s.cliff(8,10,12,1);s.cliff(36,10,11,1)
s.path(1,10,10,3,4);s.path(8,8,3,3,'stair');s.path(8,8,10,2,0)
s.path(15,8,5,3,0);s.path(17,11,3,3,'stair');s.path(17,13,15,2,'deck')
s.path(28,10,4,4,'stair');s.path(28,10,11,2,4);s.path(36,8,3,3,'stair');s.path(36,8,11,2,0)
for a,b,c in [(1,9,7),(8,7,12),(20,12,8),(28,9,8),(36,7,11)]:s.rail(a,b,c)
s.sprite('Bend','buttress',55,144);s.sprite('Spur','buttress',703,216)
s.sign('Landing',2,241,'<  Lift');s.pine(1474,253,1);s.pine(1059,298,3);s.pine(425,466,0)
s.shrubs(32,423,249);s.shrubs(354,449,471);s.shrubs(1149,356,1494);s.shrubs(1026,465,1497)
s.actor('Hiker',442,300,5,'zjj.hiker');s.actor('Mei',1384,296,1,'zjj.mei.ridge')
s.actor('Visitor',995,356,4,'',2)
s.goal('Trip',1206,303,5);s.mark('SpawnPoints','FromTianmen',1292,298)
s.sprite('LedgePine','stream_pine_ledge',658,350,-1)
s.sprite('CliffFern','stream_fern_cobbles',1190,406,-1)
s.spawn(136,385);s.goal('Previous',61,367,3);s.goal('Vista',545,293);s.goal('Photo',1458,297);s.build()

# Separate day trip, not a path between parks. The ladder and its terraces are
# one uninterrupted walk. The adjacent side platforms leave the middle lane free.
def heavenly_ladder():
    rng=random.Random(92331)
    s=Plan(5,40,200,'',atlas='tianmen',script='scripts/chapter_08_zhangjiajie/heavenly_ladder.gd')
    for i in range(4):
        s.sprite('Crag',f'tianmen_crags_{i}',0,i*1600,-10,'backgrounds')
    s.sprite('Mouth','tianmen_opening',208,-12,-9,'backgrounds',
             'scale = Vector2(0.5167464, 0.5167464)\nregion_enabled = true\nregion_rect = Rect2(0, 0, 1672, 642)')
    s.sprite('CaveFerns','tianmen_ledge_0',186,257,-7)
    s.sprite('CaveFerns','tianmen_ledge_1',812,257,-7)
    edges={}; foundation={}; brackets={}; scrub={}
    def paving(x,y,w,h,cool=False):
        for point in area(x,y,w,h):s.floor[point]=(rng.randrange(4)+(4 if cool else 0),3)
    def fence(x,y,w,flags=False):
        for i in range(w):
            s.rails[x+i,y]=(5 if i==0 else 6 if i==w-1 else 7 if flags and i%2 else 4,4)
    def upright(x,y,h,left):
        for i in range(h):s.rails[x,y+i]=((0 if left else 1)+(2 if i%2==0 else 0),4)
    def terrace(x,y,w,h,cool=False):
        paving(x,y,w,h,cool)
        for i in range(w):
            foundation[x+i,y+h]=(4+i%4,6)
    # The visitor square below the first tread.
    terrace(10,194,20,5)
    fence(10,193,7);fence(23,193,7)
    s.sprite('PlazaPine','pine_0',222,6070)
    s.sprite('PlazaPine','pine_3',900,6086)
    s.sprite('PlazaWishes','tianmen_wishes',756,6132)
    s.sign('Park',325,6138,'<  Return')
    s.actor('Guide',485,6260,6,'zjj.fact.tianmen.ladder',3)
    s.actor('Mother',843,6244,2,'',2)
    s.actor('Traveller',802,6308,7,'',2)
    s.spawn(640,6310,640,6260)
    s.goal('Previous',374,6251,0)
    s.goal('Look',700,6240)
    # Five shallow rises (4 x 112 plus 111), four steep (4 x 110).
    # Heights in map rows; a tile's custom data records its real tread count.
    y=194
    bays={1:-1,2:1,4:-1,6:1,8:-1}
    inscriptions={1:'如意',2:'青云',4:'长生',6:'琴瑟',8:'有余'}
    for run in range(1,10):
        height=14 if run%2 else 22
        y-=height
        for x,r in area(17,y,6,height):
            tone=4 if (x==17 or run in (3,7,9) or r in (y,y+1)) else 0
            s.floor[x,r]=(tone+rng.randrange(4),2 if run==9 and r==y else 0 if run%2 else 1)
        for x in [16,23]:upright(x,y,height,x==16)
        for i in range(height):
            if i%4==2:
                side=rng.choice([-1,1])
                scrub[15 if side==-1 else 24,y+i]=(rng.randrange(8),7)
        if run==9:break
        y-=3
        paving(17,y,6,3,run in (3,7))
        side=bays.get(run,0)
        left=11 if side==-1 else 17
        right=28 if side==1 else 22
        upright(left-1,y,3,True)
        upright(right+1,y,3,False)
        if side:
            x=11 if side<0 else 23
            terrace(x,y,6,3,run>5)
            fence(x,y-1,6,run not in (2,4))
            s.inscription('Tablet'+str(run),x*32+(123 if side<0 else 18),y*32-61,inscriptions[run])
            s.mark('Objectives',f'Bay{run}',x*32+96,y*32+48)
            if run in (1,6,8):
                s.sprite('Wishes','tianmen_wishes',x*32+(9 if side<0 else 85),y*32-75)
            if run in (2,4):
                s.sprite('RestSeat','bench',x*32+(11 if side<0 else 84),y*32-42)
            if run==1:s.actor('Grandpa',416,y*32+55,4,'zjj.fact.tianmen.rest',3)
            if run==2:s.actor('Climber',822,y*32+48,0,'zjj.tianmen.rest',1,kind='blue')
            if run==4:s.actor('Sister',391,y*32+51,5,'zjj.tianmen.wish',3)
            if run==6:s.actor('Watcher',875,y*32+49,7,'',2)
            if run==8:s.actor('Brother',395,y*32+45,2,'zjj.tianmen.photo',3)
        if run in (3,5,7):
            s.sprite('LedgePine','pine_'+str(run%4),341 if run!=5 else 783,y*32-93)
    assert y==12
    terrace(13,8,14,4,True)
    fence(13,7,14)
    s.sprite('WishesAtCave','tianmen_wishes',426,180)
    s.actor('Mei',716,297,1,'zjj.mei.cave',1)
    s.goal('Call',640,280)
    s.goal('Descent',467,312)
    for x,y in s.floor:
        n,e,b,w=[(x+i,y+j) not in s.floor for i,j in [(0,-1),(1,0),(0,1),(-1,0)]]
        sides=(n,e,b,w)
        if any(sides):
            corner=next((i for i,c in enumerate((n and w,n and e,b and w,b and e)) if c),-1)
            edges[x,y]=(corner+4 if corner>=0 else sides.index(True),5)
        else:
            for i,(dx,dy) in enumerate([(-1,-1),(1,-1),(-1,1),(1,1)]):
                if (x+dx,y+dy) not in s.floor:brackets[x,y]=(i,6)
    s.layers=[('Foundations',foundation,-5),('Lip',edges,-1),('Junctions',brackets,-1),('Ferns',scrub,0)]
    s.build()

heavenly_ladder()
