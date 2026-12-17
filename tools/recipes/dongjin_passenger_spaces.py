"""Explicit editor recipe. Run from repository root. Native 32px tiling and hand-pixelled fixtures."""
from pathlib import Path
import base64,struct,random,json
from PIL import Image,ImageDraw
root=Path(__file__).resolve().parents[2]
art=root/'assets/art/props/dongjin'
art.mkdir(exist_ok=True,parents=True)
# Desaturated marine steel, warm ivory enamel, oiled teak, red safety equipment.
K='#21323c'; D='#344b54'; M='#617c81'; L='#9baaaa'; W='#d5d7c5'; H='#ede7c8'
T='#386570'; U='#4d8791'; V='#85b1a5'; BR='#76533e'; WO='#a77a50'; G='#ccab74'; RED='#ac4838'; COR='#db7350'
def new(w,h): return Image.new('RGBA',(w,h))
def box(d,x,y,w,h,c):d.rectangle((x,y,x+w-1,y+h-1),fill=c)
def ln(d,pts,c,w=1):d.line(pts,fill=c,width=w)
def rivets(d,x,y,n,dx=12):
 for i in range(n):
  box(d,x+i*dx,y,2,2,D);box(d,x+i*dx,y,1,1,W)
def prop(name,w,h,fn):
 im=new(w,h);fn(ImageDraw.Draw(im));im.save(art/(name+'.png'))
def port(d):
 # steel face around a broad transparent glass opening; lower rubbing strake and frame.
 d.rounded_rectangle((1,2,94,68),radius=8,outline=D,width=4)
 d.rounded_rectangle((3,4,92,66),radius=6,outline=W,width=2)
 ln(d,[(8,67),(87,67)],M,2)
 box(d,46,5,3,60,D);box(d,46,5,1,60,L)
 for x in (7,88):
  for y in (4,62):box(d,x,y,2,2,H)
 # A few local glass glints, not an opaque illustration of windows.
 for x,y in [(12,16),(69,11),(59,43)]:
  ln(d,[(x,y+7),(x+6,y)],(221,239,221,100),2)
def bench(d):
 # Pairs of upholstered seats on bolted pedestals, integral foot and grab bars
 for x in (10,43):
  box(d,x+4,31,6,13,D);box(d,x+4,30,2,10,L);box(d,x+1,43,13,2,K)
  d.rounded_rectangle((x-3,1,x+21,31),radius=5,fill=K)
  d.rounded_rectangle((x-1,3,x+19,25),radius=4,fill=T)
  box(d,x+2,5,15,2,V);box(d,x+2,8,15,12,U)
  for j in (5,9,13):ln(d,[(x+j,10),(x+j,18)],T)
  d.polygon([(x-1,24),(x+18,24),(x+21,29),(x+21,34),(x-4,34)],fill=K)
  box(d,x-2,26,22,4,U);box(d,x-1,26,19,1,V)
 for x in (4,65):box(d,x,18,2,15,L);box(d,x,17,4,2,W)
def ring(d):
 d.ellipse((2,2,29,29),outline=BR,width=1)
 d.ellipse((5,4,27,26),outline=K,width=7)
 d.ellipse((6,5,26,25),outline=COR,width=5)
 for a in (36,126,216,306):d.arc((6,5,26,25),a,a+29,fill=H,width=5)
 ln(d,[(2,14),(0,25),(4,27),(8,23)],G)
def rail(d):
 box(d,0,5,64,5,D);box(d,0,4,64,2,H);box(d,0,7,64,1,L)
 for y in (16,26):box(d,0,y,64,2,M);box(d,0,y,64,1,W)
 for x in (6,53):box(d,x,8,4,29,D);box(d,x,8,2,28,L);box(d,x-2,35,8,3,D)
def stairs(d):
 # Front-on companionway: parallel rails converge toward the upper landing.
 d.polygon([(2,99),(14,8),(72,8),(86,99)],fill=K)
 for y in range(9,95,8):
  inset=13-int(y*.12);left=inset;right=86-inset
  box(d,left,y,right-left,5,M);box(d,left,y,right-left,2,W);box(d,left+2,y+5,right-left-4,2,D)
 for side in [0,1]:
  x=lambda n: n if side==0 else 86-n
  for y in (12,44,79):
   k=14-int(y*.12);ln(d,[(x(k),y+10),(x(k),y-8)],L,3)
  ln(d,[(x(14),1),(x(1),83)],K,4);ln(d,[(x(14),0),(x(1),82)],W,2)
 box(d,0,94,86,4,G)
def stairwell(d):
 d.polygon([(7,23),(70,23),(85,55),(0,55)],fill=D)
 for i in range(5):
  y=25+i*5;box(d,9-i,y,61+i*3,3,M);box(d,9-i,y,61+i*3,1,W)
 for x in (4,76):box(d,x,11,3,39,D);box(d,x,11,1,37,H)
 ln(d,[(4,13),(13,4),(70,4),(77,14)],D,4);ln(d,[(4,12),(13,3),(70,3),(77,13)],H,2)
def girder(d):
 d.polygon([(0,0),(128,0),(128,5),(26,6),(8,23),(7,89),(0,89)],fill=D)
 ln(d,[(6,80),(6,20),(23,5),(126,5)],M,2);rivets(d,10,2,10)
def locker(d):
 d.rounded_rectangle((0,0,32,45),radius=2,fill=D);box(d,2,2,29,40,W)
 box(d,4,4,25,6,RED);box(d,6,15,21,21,L);box(d,7,16,19,19,H)
 for x in (10,17,24):box(d,x,19,2,11,RED)
 box(d,23,36,5,2,D)
def hatch(d):
 d.rounded_rectangle((0,0,42,68),radius=5,fill=D)
 d.rounded_rectangle((2,2,40,67),radius=5,fill=L)
 d.rounded_rectangle((5,4,37,64),radius=3,fill=W)
 d.rounded_rectangle((10,10,30,32),radius=5,fill=D);box(d,13,14,15,15,T);ln(d,[(15,24),(22,17)],V,2)
 box(d,28,40,6,2,D);box(d,7,59,28,3,L)
def drum(d):
 d.ellipse((0,17,53,29),fill=D)
 for x in (4,29):
  d.ellipse((x,2,x+17,10),fill=L);box(d,x+3,6,12,17,K);d.ellipse((x,16,x+17,23),fill=D)
 for i in range(3):ln(d,[(5,11+i*2),(12,14+i*2),(38,12+i*2),(46,9+i*2)],G)
def cowl(d):
 d.ellipse((4,22,30,32),fill=D);box(d,9,10,17,18,W);box(d,9,11,4,17,M)
 d.rounded_rectangle((0,0,29,14),radius=6,fill=D);d.rounded_rectangle((2,1,27,11),radius=5,fill=W);d.ellipse((2,3,14,11),fill=T)
def ticket(d):
 d.rounded_rectangle((2,0,27,43),radius=2,fill=D);box(d,4,3,21,38,W);box(d,6,5,17,13,T);box(d,8,7,13,7,V)
 box(d,8,23,11,2,D);box(d,6,30,17,7,M);box(d,0,42,29,5,D)
def canopy(d):
 d.polygon([(0,12),(16,3),(141,3),(157,12),(154,18),(1,18)],fill=D)
 ln(d,[(2,12),(16,5),(141,5),(154,12)],V,2);box(d,2,13,152,3,U)
 for x in (7,145):box(d,x,17,5,44,D);box(d,x,17,2,43,L)
 for x in (12,131):ln(d,[(x,16),(x+10,16),(x,26)],M,2)
 box(d,43,17,70,13,T);box(d,45,18,66,1,V)
for entry in [('port',96,72,port),('bench',72,46,bench),('ring',32,29,ring),('rail',64,38,rail),('stairs',88,100,stairs),('stairwell',86,56,stairwell),('girder',128,90,girder),('locker',33,46,locker),('hatch',43,69,hatch),('drum',55,31,drum),('vent',34,34,cowl),('kiosk',30,47,ticket),('canopy',158,62,canopy)]:prop(*entry)
# Forty 32px variants: saloon linoleum, weather deck non-slip covering, upper/lower
# enamel panels, and pontoon grating. Cell-local variation, fixed light, no random seams.
atlas=new(256,160)
for row in range(5):
 for v in range(8):
  cell=new(32,32);d=ImageDraw.Draw(cell);rnd=random.Random(813+row*13+v)
  if row<2:
   f,lo,hi=('#768d8c','#6a807e','#839794') if row==0 else ('#72898c','#607a7d','#91a0a0')
   box(d,0,0,32,32,f)
   for i in range(15 if row==0 else 28):
    x,y=rnd.randrange(31),rnd.randrange(31);ln(d,[(x,y),(x+1,y)],lo if i%2 else hi)
   if row==1 and v%4==0:ln(d,[(0,0),(0,31)],lo);rivets(d,2,3,1)
   if row==0 and v==6:box(d,0,28,32,3,D);box(d,0,28,32,1,L)
  elif row in (2,3):
   box(d,0,0,32,32,'#c2cbbd' if row==2 else '#a3b2a9');box(d,0,0,1,32,'#98aba2');rivets(d,2,4,1)
   if row==3:box(d,0,25,32,3,U);box(d,0,28,32,4,D)
  else:
   box(d,0,0,32,32,M)
   for y in range(2,32,4):ln(d,[(0,y),(31,y)],D)
   for x in range(3,32,8):ln(d,[(x,0),(x,31)],L)
  atlas.paste(cell,(32*v,32*row))
atlaspath=root/'assets/art/tilesets/dongjin_passenger.png';atlas.save(atlaspath)
tres=root/'assets/tilesets/dongjin_passenger.tres';tres.write_text('[gd_resource type="TileSet" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/art/tilesets/dongjin_passenger.png" id="1"]\n\n[sub_resource type="TileSetAtlasSource" id="Cells"]\ntexture = ExtResource("1")\ntexture_region_size = Vector2i(32, 32)\n'+''.join(f'{x}:{y}/0 = 0\n' for y in range(5) for x in range(8))+'\n[resource]\ntile_size = Vector2i(32,32)\nsources/0 = SubResource("Cells")\n')
def ext(kind,path,id):return f'[ext_resource type="{kind}" path="res://{path}" id="{id}"]\n'
def N(name,typ='Node2D',parent='Environment',fields=''):
 return f'\n[node name="{name}" type="{typ}" parent="{parent}"]\n'+fields
def pos(x,y):return f'position = Vector2({x}, {y})\n'
def sprite(n,asset,x,y,parent='Environment'):
 return N(n,'Sprite2D',parent,pos(x,y)+f'texture = ExtResource("{asset}")\ncentered = false\n')
def rgb(c):return 'Color('+', '.join(str(round(int(c[k:k+2],16)/255,3)) for k in (1,3,5))+', 1)'
def rect(n,x,y,w,h,c,parent='Environment'):
 return N(n,'ColorRect',parent,f'offset_left = {x}.0\noffset_top = {y}.0\noffset_right = {x+w}.0\noffset_bottom = {y+h}.0\nmouse_filter = 2\ncolor = {rgb(c)}\n')
def tiles(n,x,y,cols,rows,mid,parent='Environment',skip=()):
 data=b'\0\0'+b''.join(struct.pack('<hhhhhh',i,j,0,(3*i+j*5+i*j)%8,mid,0) for j in range(rows) for i in range(cols) if (i,j) not in skip)
 return N(n,'TileMapLayer',parent,pos(x,y)+'tile_set = ExtResource("Kit")\ntile_map_data = PackedByteArray("'+base64.b64encode(data).decode()+'")\n')
def sign(n,txt,x,y,size,parent='Environment'):
 return N(n,'Label',parent,f'offset_left={x}.0\noffset_top={y}.0\nmouse_filter=2\ntheme_override_fonts/font=ExtResource("Font")\ntheme_override_font_sizes/font_size={size}\ntheme_override_colors/font_color={rgb(H)}\ntext="{txt}"\n')
def person(n,id,x,y,idx,room,story=False):
 k='orange' if story else 'blue'
 return N(n,'Node2D','NPCs',pos(x,y)+f'metadata/dialogue_id="{id}"\n')+N('Sprite','Sprite2D','NPCs/'+n,pos(0,-30)+f'scale = Vector2(0.625,0.625)\ntexture = ExtResource("Residents")\nregion_enabled=true\nregion_rect=Rect2(0,{idx*96},64,96)\n')+f'\n[node name="InteractionBubble" parent="NPCs/{n}" instance=ExtResource("Bubble")]\n'+pos(0,-62)+f'kind="{k}"\n'+('metadata/optional_recall=true\n' if not story else '')+('story_stage="ferry_cross"\n' if story else f'dialogue_id="{id}"\n')+f'interaction_offset=Vector2(0,70)\nroom_keys=PackedStringArray("{room}")\n'
def markers(group,points):return N(group,'Node2D','.')+''.join(N(n,'Marker2D',group,pos(*xy)) for n,xy in points.items())
def collider(n,cx,cy,w,h):return N(n,'StaticBody2D','Collisions',pos(cx,cy))+N('Shape','CollisionShape2D','Collisions/'+n,f'shape=SubResource("Box{w}by{h}")\n')
props=['port','bench','ring','rail','stairs','stairwell','girder','locker','hatch','drum','vent','kiosk','canopy']
E=ext('TileSet','assets/tilesets/dongjin_passenger.tres','Kit')+ext('FontFile','assets/art/ui/fonts/noto_sc.otf','Font')
def Prs(names):return ''.join(ext('Texture2D','assets/art/props/dongjin/'+a+'.png',a) for a in names)
sc=root/'scenes/chapter_02_shanghai'
for cabin in [True,False]:
 room='day_ferry_cabin' if cabin else 'day_huangpu_ferry';uid='cib4sftsyg2xv' if cabin else 'bieobjtrw8bou'
 obstacles=[('BenchFeetA',124,223,70,10),('BenchFeetB',280,223,70,10)] if cabin else [('Bollard',389,218,49,9)]
 obstacles += [('PortAftSeat',69,330,64,10),('StarboardAftSeat',570,330,64,10)]
 s=f'[gd_scene format=4 uid="uid://{uid}"]\n'+E+Prs(['port','bench','stairs','ring','hatch','locker','girder'] if cabin else ['rail','stairwell','drum','ring','vent','bench'])+ext('Texture2D','assets/art/backgrounds/bund_huangpu_panorama.png','Sky')+ext('Texture2D','assets/art/characters/crowds/residents.png','Residents')+ext('PackedScene','scenes/shared/interaction_bubble.tscn','Bubble')
 for w,h in sorted({(w,h) for n,cx,cy,w,h in obstacles}):
  s+=f'\n[sub_resource type="RectangleShape2D" id="Box{w}by{h}"]\nsize=Vector2({w},{h})\n'
 s+=f'\n[node name="{room}" type="Node2D"]\ntexture_filter=1\nmetadata/world_width=640\nmetadata/world_height=360\nmetadata/scroll_x=true\nmetadata/world_origin_x=0\nmetadata/native_click_navigation=true\nmetadata/native_chunks=PackedStringArray("airport_floor","shanghai_native")\n'+N('Environment','Node2D','.')
 s+=N('RiverView','Sprite2D','Environment','position=Vector2(-568,0)\ntexture=ExtResource("Sky")\ncentered=false\n')
 if cabin:
  # Five windows view the same real continuous river image, through clear openings.
  s+=tiles('UpperDeckhead',0,0,20,2,2)
  s+=rect('RoofShadow',0,45,640,15,D)+rect('TimberCover',0,51,640,5,WO)+rect('EdgeHighlight',0,56,640,2,G)
  for x in (0,118,236,354):
   s+=tiles('WindowMullion'+str(x),x-10,55,1,3,2)+sprite('Window'+str(x),'port',x+22,64)
  s+=tiles('AfterBulkhead',464,52,6,4,2)+tiles('WaistPanelling',0,135,20,2,3)
  s+=tiles('NonSlipSaloon',0,198,20,6,0)+rect('Threshold',0,197,640,4,D)
  s+=sprite('Companionway','stairs',484,102)+sprite('CrewDoor','hatch',581,129)+sprite('RescueRing','ring',5,149)+sprite('Locker','locker',399,147)
  for i,x in enumerate((88,244)):s+=sprite('SeatPair'+str(i),'bench',x,183)
  for i,x in enumerate((0,225,452)):s+=sprite('KneeBeam'+str(i),'girder',x,0)
  s+=rect('StairsEnamel',482,76,93,19,T)+sign('Up','观景甲板  ↑',494,76,11)
  for i,x in enumerate((83,311,561)):s+=rect('LightBox'+str(i),x,28,41,5,D)+rect('Light'+str(i),x+3,29,35,2,H)
 else:
  s+=tiles('WeatherDeck',0,196,20,6,1)+rect('Waterway',0,195,640,5,D)
  for i in range(10):s+=sprite('Bulwark'+str(i),'rail',64*i,159)
  s+=sprite('PortStairHead','stairwell',40,161)+sprite('SafetyRing','ring',291,168)+sprite('MooringBitts','drum',362,192)+sprite('Vent','vent',592,166)
  s+=rect('StairSignPanel',44,178,34,16,T)+sign('StairSign','舱内',49,178,10)
  # Painted inboard edge: only the very bottom lip, below the accessible feet.
  s+=rect('Scupper',0,350,640,4,D)+rect('BoatEdge',0,354,640,6,W)
 # Two rows of seats establish passenger scale without touching the central boarding aisle.
 for i,x in enumerate((35,536)):
  s+=sprite('AftSeatPair'+str(i),'bench',x,287)
 s+=N('NPCs','Node2D','.')
 if cabin:s+=person('Commuter','shanghai.fact.ferry_tea',342,251,7,room)
 else:s+=person('FERRY_CROSS','shanghai.story.ferry_cross',535,255,17,room,True)+person('Passenger','shanghai.fact.ferry_ticket_recall',245,238,10,room)
 s+=N('Collisions','Node2D','.')+''.join(collider(*o) for o in obstacles)
 s+=markers('Objectives',{'ferry_cabin':(528,230)} if cabin else {})+markers('SpawnPoints',{'ferry_cabin':(60,270),'ferry_cabin_ferry_cross':(477,260)} if cabin else {'ferry_cross':(154,263)})+markers('Exits',{} if cabin else {'ferry_cross_ferry_cabin':(80,226)})
 (sc/(room+'.tscn')).write_text(s)
# A reusable pier. Kept in front of promenade paving, behind passengers.
pier='[gd_scene format=4]\n'+E+Prs(['canopy','kiosk','drum','rail'])+'\n[node name="JinlingLanding" type="Node2D"]\ntexture_filter=1\n'
pier+=tiles('PontoonGrating',0,61,6,2,4,'.')+sprite('BerthCanopy','canopy',20,0,'.')+sign('Plaque','东金线',77,15,10,'.')+sprite('Reader','kiosk',21,42,'.')+sprite('MooringPair','drum',143,43,'.')
(sc/'parts/dongjin_pier.tscn').write_text(pier)
p=sc/'day_bund.tscn';s=p.read_text()
if 'id="DongjinPier"' not in s:
 s=s.replace('[node name=',ext('PackedScene','scenes/chapter_02_shanghai/parts/dongjin_pier.tscn','DongjinPier')+'\n[node name=',1)
 # CitySide supplies the top paving layer. The landing must be after it, not in the old Expansion.
 s=s.replace('[node name="PromenadeWalker1"', '[node name="EastJinlingBoarding" parent="Environment" instance=ExtResource("DongjinPier")]\nposition = Vector2(1728,185)\n\n[node name="PromenadeWalker1"',1);p.write_text(s)
# Register in already-discovered cultural conversations; neither is a story gate.
p=root/'assets/data/chapter_02_shanghai/cultural_npcs.json';obj=json.loads(p.read_text())
for k,sp,pref,word,q in [('tea','COMMUTER','Would you hold my cup for a second? I need both hands on those stairs.','茶','What was in her cup: how do you say tea?'),('ticket_recall','PASSENGER','The wind keeps trying to steal this little paper ticket. I’d better put it in my pocket.','票','What is the little paper ticket called?')]:
 id='shanghai.fact.ferry_'+k
 if not any(f['dialogue_id']==id for f in obj['facts']):obj['facts'].append({'dialogue_id':id,'type':'blue','speaker':sp,'beats':[['say',sp,pref],['if_known',word,[['recall',word,q]]]]})
p.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n')
# Foreground at eye height, viewed from the passenger balcony looking into Lujiazui.
rail=new(660,360);d=ImageDraw.Draw(rail)
d.polygon([(0,14),(70,0),(210,0),(86,8),(0,28)],fill=D)
d.polygon([(0,13),(74,0),(111,0),(0,20)],fill=M)
for x in (5,36,72):box(d,x,16-x//5,2,2,W)
# Warm reflected light on a varnished cap, stainless stanchions and narrow wire stays.
for y in (289,321):
 ln(d,[(-3,y+10),(177,y-3),(403,y-6),(662,y+2)],K,4);ln(d,[(-3,y+9),(177,y-4),(403,y-7),(662,y+1)],L,2)
for x,y,bot in ((39,271,361),(192,258,360),(354,254,360),(555,258,360),(648,261,360)):
 d.polygon([(x-4,y),(x+4,y),(x+5,bot),(x-4,bot)],fill=K)
 box(d,x-2,y,4,bot-y,L);box(d,x-2,y,1,bot-y,W);d.ellipse((x-5,y-1,x+5,y+4),fill=M)
for disp,col,width in [(0,K,12),(-3,BR,8),(-4,WO,4),(-6,G,2)]:
 ln(d,[(-3,277+disp),(177,262+disp),(403,259+disp),(662,267+disp)],col,width)
# An enamel safety collar and coiled rope confined to the extreme left edge.
for y in (265,267,269,271):ln(d,[(22,y),(42,y+4)],G,2)
rpath=root/'assets/art/cinematics/shanghai/dongjin_balcony_rail.png';rail.save(rpath)
