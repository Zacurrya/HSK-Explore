"""Bake Chapter 8's authored route. Never run on game start.
python tools/build_wulingyuan.py --replace-scenes   (explicitly discards manual scene edits)
"""
from pathlib import Path
from base64 import b64encode
import math,random,struct,sys
D=Path('scenes/chapter_08_zhangjiajie')
if '--replace-scenes' not in sys.argv:raise SystemExit('Use --replace-scenes to overwrite the generated locations.')
(D/'parts').mkdir(parents=True,exist_ok=True)
R=random.Random(6341)
keys=['wulingyuan_south_gate','golden_whip_stream','shuirao_simen','bailong_station','yuanjiajie_ridge']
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
class Plan:
    def __init__(s,id,w,h,back):
        s.id=id;s.w=w;s.h=h
        s.floor={};s.bed={};s.rails={};s.water={};s.detail={};s.raw='';s.header='[gd_scene format=3]\n'
        s.header+=res('Trail','assets/tilesets/wulingyuan.tres','TileSet')+res('Residents','assets/art/characters/crowds/residents.png')+res('Bubble','scenes/shared/interaction_bubble.tscn','PackedScene')
        s.raw=node(keys[id],'Node2D',None,f'metadata/world_width = {w*32}\nmetadata/world_height = {h*32}')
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
    def actor(s,name,x,y,row,dialogue='',facing=0):
        who='NPCs/'+name
        s.raw+=node(name,'Node2D','NPCs',pos(x,y)+f'z_index = 4\nmetadata/dialogue_id = "{dialogue}"')
        s.resource('shadow','props')
        s.raw+=node('Shadow','Sprite2D',who,'texture = ExtResource("shadow")')
        s.raw+=node('Sprite','Sprite2D',who,pos(0,-26)+f'scale = Vector2(0.59375, 0.59375)\ntexture = ExtResource("Residents")\nregion_enabled = true\nregion_rect = Rect2({64*facing}, {row*384}, 64, 96)')
        if dialogue:s.raw+=node('InteractionBubble','$Bubble',who,pos(0,-66)+f'kind = "{'blue' if dialogue in ('zjj.hiker','zjj.mei.ford') else 'orange' if name=='Mei' else 'white'}"\ndialogue_id = "{dialogue}"\ninteraction_offset = Vector2(0, 66)\ninteraction_radius = 61.0')
    def pine(s,x,y,i):s.sprite('Pine','pine_'+str(i),x-72,y-150)
    def shrubs(s,x,y,u):
        for i in range(x,u,66):s.sprite('Ferns','scrub_'+str(R.randrange(4)),i,y+R.randint(-7,7))
    def mark(s,kind,name,x,y,meta=''):s.raw+=node(name,'Marker2D',kind,pos(x,y)+meta)
    def spawn(s,x,y,backx=None,backy=None):
        s.mark('SpawnPoints','Arrival',x,y)
        if backx:s.mark('SpawnPoints','Returning',backx,backy)
    def goal(s,name,x,y,to=None):
        grp='Exits' if to is not None else 'Objectives'
        s.mark(grp,name,x,y,'metadata/destination = "'+keys[to]+'"' if to is not None else '')
        s.resource('marker','props')
        s.raw+=node('Beacon','Sprite2D',grp+'/'+name,pos(0,-24)+'z_index = 8\ntexture = ExtResource("marker")\nscale = Vector2(0.62, 0.62)')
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
        layer('Ground',s.bed,-6);layer('Moss',s.detail,-5);layer('Water',s.water,-4);borders(s.water,'Stream',3,-3)
        layer('Footpath',s.floor,-2);borders(s.floor,'Steps',2,-1);layer('SafetyRail',s.rails,0)
        (D/(keys[s.id]+'.tscn')).write_text(s.header+s.raw)
build_lift()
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
s.actor('Walker',1161,500,5,'',1);s.actor('Photographer',478,283,0,'',2)
for x,y,i in [(99,264,0),(226,289,1),(302,316,2),(66,608,1),(224,618,0),(1214,256,3),(1280,296,1),(1543,399,2),(1374,621,0),(1474,609,3),(1243,632,2)]:s.pine(x,y,i)
for x,y,u in [(156,290,309),(0,473,227),(508,364,534),(48,591,398),(1083,571,1398),(1384,576,1491)]:s.shrubs(x,y,u)
s.spawn(147,437,1371,292);s.goal('Previous',56,427,0);s.goal('Next',1460,290,2);s.build()
# Four Gates is a transfer, not a claim that the next cliff is within a few steps.
s=Plan(2,29,16,'four_gates');s.foundation(7)
s.creek(0,7,12,3)
for cell in area(12,7,17,3):s.bed[cell]=(R.randrange(4,8),0)
s.creek(0,10,5,6);s.path(1,8,11,2,'deck');s.rail(1,7,11)
s.path(9,10,3,3,'stair');s.path(8,12,17,3,4);s.path(14,10,12,2,0);s.path(14,12,12,1,'drain')
s.sprite('Shuttle','valley_shuttle',570,233);s.sign('Stop',420,247,'Bailong lift  >')
s.sign('Path',24,176,'<  Trail');s.sprite('Seat','bench',796,279)
s.pine(201,445,2);s.pine(872,304,1);s.shrubs(220,474,820)
s.actor('Driver',553,365,3,'zjj.driver');s.actor('Traveller',796,365,7,'',1)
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
s.spawn(136,385);s.goal('Previous',61,367,3);s.goal('Vista',545,293);s.goal('Photo',1458,297);s.build()
