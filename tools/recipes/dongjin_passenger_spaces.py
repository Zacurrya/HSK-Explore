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
 # A continuous river, seen through a rounded brass-edged sash; no printed skyline.
 d.rounded_rectangle((0,1,103,77),radius=6,outline='#5a4238',width=4)
 d.rounded_rectangle((3,4,100,74),radius=4,outline='#b49572',width=3)
 d.rounded_rectangle((5,6,98,72),radius=2,outline='#34505a',width=2)
 box(d,50,6,3,67,'#334953');box(d,50,7,1,65,'#d0c4ae')
 for x in (8,56):
  ln(d,[(x,16),(x+7,9),(x+11,9),(x,20)],(215,240,242,76),2)
 box(d,0,76,104,3,'#704a36');box(d,1,76,102,1,'#d6a56b')
def bench(d):
 # A shared varnished slat bench with moulded iron ends, not two office-chair pedestals.
 ink='#463b38'; green='#315853'; pale='#8cafa0'
 d.ellipse((0,36,71,44),fill=(54,37,40,61))
 for x in (7,60):
  d.polygon([(x,26),(x+5,26),(x+6,42),(x+2,42)],fill=green)
  ln(d,[(x+2,31),(x+3,40)],pale);box(d,x,41,9,2,ink)
 d.rounded_rectangle((5,2,65,23),radius=3,fill=ink)
 for y in (4,10,16):
  box(d,7,y,57,4,'#a65e39');box(d,8,y,55,1,'#e1aa6d');box(d,8,y+2,53,1,'#be8151')
  for x in (10,60):box(d,x,y+1,1,1,'#63483c')
 d.polygon([(5,22),(65,22),(69,29),(67,34),(3,34),(2,29)],fill=ink)
 for y,x,w,col in [(23,6,58,'#c38551'),(25,5,60,'#e0a770'),(26,5,61,'#995e3f'),(28,4,62,'#d39762'),(30,5,61,'#825039')]:box(d,x,y,w,2,col)
 for x in (2,66):
  ln(d,[(x,29),(x,17),(x+2,14),(x+4,16),(x+4,22)],green,3)
  ln(d,[(x,25),(x,18),(x+2,16)],pale)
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
 # The steps disappear into a shaded opening, with independently readable treads and rails.
 d.polygon([(10,1),(76,1),(85,95),(1,95)],fill='#374948')
 d.polygon([(15,1),(72,1),(71,17),(16,17)],fill='#242f35')
 for i in range(10):
  y=16+i*8;left=13-i;w=87-2*left
  box(d,left,y,w,5,('#88745c','#91795f')[i%2]);box(d,left,y,w,2,'#d4b98b')
  box(d,left+1,y+5,w-2,2,'#534b43')
 for side in (0,1):
  X=lambda x:x if side==0 else 86-x
  for y in (17,46,75):
   k=13-y//9;ln(d,[(X(k),y-8),(X(k),y+10)],'#455757',3);ln(d,[(X(k),y-7),(X(k),y+6)],'#a6aa93')
  ln(d,[(X(13),1),(X(1),84)],'#443d3b',5);ln(d,[(X(13),0),(X(1),83)],'#c99059',3);ln(d,[(X(13),0),(X(1),82)],'#e9c693')
 box(d,1,94,85,4,'#5e5045');box(d,1,94,84,2,'#e3ba74')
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
 # A single modest river landing shelter with projecting eaves, pale enamel columns,
 # a deep route fascia, actual open passenger entry and a short lattice balustrade.
 d.polygon([(0,15),(20,2),(137,2),(157,15),(155,20),(2,20)],fill='#384b4a')
 d.polygon([(4,14),(21,4),(135,4),(152,14)],fill='#658781')
 for x in range(22,139,14):ln(d,[(x,5),(x-7,14)],'#8ca69b',2)
 box(d,1,15,154,3,'#dac6a2');box(d,3,18,150,4,'#684e40')
 for x in (9,145):
  box(d,x,20,6,44,'#4c605a');box(d,x+1,21,3,38,'#e3d0a9');box(d,x-2,58,10,6,'#7c8172')
  ln(d,[(x+3,32),(x+11 if x<100 else x-6,23)],'#83958b',3)
 d.rounded_rectangle((26,21,131,40),radius=2,fill='#3f514b',outline='#ae8c60',width=2)
 ln(d,[(31,38),(126,38)],'#6d8271')
 for a,b in ((15,40),(119,144)):
  for y in (49,60):box(d,a,y,b-a,2,'#8b9e91')
  for x in range(a+3,b,7):box(d,x,49,2,13,'#718a80')
def lamp(d):
 d.ellipse((0,0,26,9),fill='#5c554b');d.ellipse((2,2,24,8),fill='#d3b077')
 d.ellipse((5,3,21,7),fill='#ffedb5');box(d,1,4,25,1,'#a18d6a')
def decklid(d):
 d.polygon([(6,0),(52,0),(59,7),(2,7)],fill='#abc1ac')
 d.polygon([(2,7),(59,7),(57,27),(2,27)],fill='#597975');box(d,3,9,52,14,'#81978a')
 for x in range(7,54,6):ln(d,[(x,11),(x-2,19)],'#496969')
 box(d,1,25,57,3,'#566b65');box(d,5,3,45,2,'#c7cbb0')
def cabin_bench(d):
 # Fitted passenger seating: sea-green cushions on a continuous teak frame;
 # short bolted feet and individual seams locate it in the boat, not an office.
 d.ellipse((1,37,70,44),fill=(54,37,40,60))
 for x in (8,58):
  box(d,x,29,6,14,'#43534e');box(d,x+1,32,2,9,'#9eac97');box(d,x-1,41,8,2,'#564d42')
 d.rounded_rectangle((3,2,68,27),radius=5,fill='#354d4b')
 d.rounded_rectangle((5,4,66,24),radius=4,fill='#71988a')
 for x in (7,36):
  d.rounded_rectangle((x,7,x+27,22),radius=3,fill='#4d7b70')
  box(d,x+3,7,20,1,'#89aa95');box(d,x+3,21,20,1,'#3e6a61')
 d.polygon([(5,23),(66,23),(70,29),(68,34),(3,34),(1,30)],fill='#3f544d')
 d.polygon([(6,24),(64,24),(68,29),(3,29)],fill='#75a08b')
 box(d,3,30,65,3,'#9c714d');box(d,5,30,62,1,'#cca06b')
 for x in (2,67):
  ln(d,[(x,28),(x,18),(x+1,16),(x+3,16)],'#43534d',3);box(d,x-1,16,5,2,'#b09c72')
def companion_hood(d):
 # Shallow coaming over an open stair cutout; daylight can still pass along the rail.
 d.polygon([(1,15),(15,4),(88,4),(99,13),(97,18),(2,18)],fill='#496661')
 d.polygon([(6,13),(16,6),(86,6),(94,13)],fill='#a9bb9f')
 box(d,3,15,93,3,'#e5d5ad');box(d,5,18,88,3,'#826f52')
 for x in (8,90):
  box(d,x,19,6,48,'#688878');box(d,x+1,20,3,45,'#dbcbaa')
 d.polygon([(13,22),(23,22),(23,53),(15,61)],fill='#77988b')
 for y in (24,39):box(d,15,y,6,11,'#426864');box(d,16,y,3,8,'#71938a')
def saloon_reader():
 # Use the existing resident's own hair, shirt, face and hands; tailor only the
 # seated trousers and shoes to this reading pose. This is not a new NPC style.
 original=Image.open(root/'assets/art/characters/crowds/residents.png').convert('RGBA')
 person=original.crop((0,15*96,64,16*96)).resize((40,60),Image.Resampling.NEAREST)
 seated=new(40,56);seated.paste(person.crop((0,0,40,48)),(0,-2));d=ImageDraw.Draw(seated)
 pants='#555769';edge='#302f38';shoe='#39363b'
 for x in (12,22):
  d.rounded_rectangle((x-1,43,x+6,50),radius=2,fill=edge);box(d,x,43,5,5,pants)
  box(d,x+1,49,5,4,edge);box(d,x-1,52,8,2,shoe);box(d,x-1,53,7,1,'#8a8380')
 d.polygon([(10,35),(18,36),(20,38),(22,36),(30,35),(28,42),(21,43),(19,43),(12,41)],fill='#6a4e3c')
 d.polygon([(11,35),(18,36),(20,38),(20,42),(12,39)],fill='#e6d5b6')
 d.polygon([(21,38),(23,36),(29,35),(27,40),(21,42)],fill='#bdaf95')
 out=root/'assets/art/characters/crowds/dongjin_reader.png';seated.save(out)
saloon_reader()
def register_fittings():
 for entry in [('port',104,80,port),('bench',72,46,bench),('ring',32,29,ring),('rail',64,38,rail),('stairs',88,100,stairs),('stairwell',86,56,stairwell),('girder',128,90,girder),('locker',33,46,locker),('hatch',43,69,hatch),('drum',55,31,drum),('vent',34,34,cowl),('kiosk',30,47,ticket),('canopy',158,65,canopy),('lamp',27,10,lamp),('decklid',60,29,decklid),('cabin_bench',72,46,cabin_bench),('companion_hood',101,69,companion_hood)]:prop(*entry)
register_fittings()
# Forty 32px variants: saloon linoleum, weather deck non-slip covering, upper/lower
# enamel panels, and pontoon grating. Cell-local variation, fixed light, no random seams.
atlas=new(256,160)
for row in range(5):
 for v in range(8):
  cell=new(32,32);d=ImageDraw.Draw(cell);rnd=random.Random(813+row*13+v)
  if row<2:
   # Oiled timber and lighter weathered boards on the balcony. Long, offset joints;
   # no tile-aligned 32px square seams, noisy pseudo-rivets or isolated black drains.
   ramp=(('#a97852','#b9885e','#b38158','#bf9169','#795941','#d0a173'),('#a49a7f','#b5ac8f','#afa78a','#b9b095','#847f69','#c5bda2'))[row]
   for j in range(3):
    y=(0,11,22)[j];h=(11,11,10)[j]
    c=ramp[(v+j)%4];box(d,0,y,32,h,c);box(d,0,y,32,1,ramp[4])
    box(d,0,y+1,32,1,ramp[5])
    if (v+j*2)%4==0:
     x=(5+v*9+j*11)%31;box(d,x,y+1,1,h-1,ramp[4])
    for _ in range(2):
     x=rnd.randrange(32);yy=y+rnd.randrange(3,h-1);box(d,x,yy,min(rnd.randrange(3,11),32-x),1,ramp[(j+v+1)%4])
  elif row in (2,3):
   box(d,0,0,32,32,'#dfd6b9' if row==2 else '#50736c')
   if row==2:
    box(d,0,0,32,1,'#d2c5a6')
   else:
    box(d,1,3,30,21,'#42685f');box(d,2,4,28,19,'#5a7d70');box(d,2,4,27,1,'#69877a')
    box(d,0,28,32,4,'#334f4c');box(d,0,27,32,1,'#b39465')
  else:
   box(d,0,0,32,32,'#8b8d7c')
   for y in (2,7,12,17,22,27):
    box(d,0,y,32,2,'#727a6f');box(d,0,y,32,1,'#a3a28b')
   for x in (5,21):box(d,x,0,1,32,'#84897b')
   if v in (2,5):box(d,13,1,1,29,'#969c87')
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
def stage_sprite(name,asset,x,seat_y,anchor_y):
 # Sorting at the front foot of the bench means a traveller can pass both sides.
 return N(name,'Sprite2D','.',pos(x,anchor_y)+f'offset = Vector2(0,{seat_y-anchor_y})\ntexture = ExtResource("{asset}")\ncentered = false\n')
def poly(name,points,color,parent='Environment'):
 return N(name,'Polygon2D',parent,'polygon = PackedVector2Array('+', '.join(str(n) for pt in points for n in pt)+')\ncolor = '+color+'\n')
sc=root/'scenes/chapter_02_shanghai'
for cabin in (True,False):
 room='day_ferry_cabin' if cabin else 'day_huangpu_ferry';uid='cib4sftsyg2xv' if cabin else 'bieobjtrw8bou'
 obstacles=[('BenchFeetA',124,218,70,13),('BenchFeetB',280,218,70,13)] if cabin else [('Bollard',389,214,49,13)]
 obstacles += [('PortAftSeat',157,303,64,12),('StarboardAftSeat',570,303,64,12)]
 s=f'[gd_scene format=4 uid="uid://{uid}"]\n'+E+Prs(['port','cabin_bench','stairs','ring','hatch','locker','lamp'] if cabin else ['rail','stairwell','drum','ring','vent','bench','decklid','companion_hood'])+ext('Texture2D','assets/art/backgrounds/bund_huangpu_panorama.png','Sky')+ext('Texture2D','assets/art/characters/crowds/residents.png','Residents')+ext('PackedScene','scenes/shared/interaction_bubble.tscn','Bubble')+ext('Script','scripts/characters/depth_traveller.gd','DepthPlayer')
 if cabin:s+=ext('Texture2D','assets/art/characters/crowds/dongjin_reader.png','Reader')
 for w,h in sorted({(w,h) for n,cx,cy,w,h in obstacles}):
  s+=f'\n[sub_resource type="RectangleShape2D" id="Box{w}by{h}"]\nsize=Vector2({w},{h})\n'
 s+=f'\n[node name="{room}" type="Node2D"]\ny_sort_enabled=true\ntexture_filter=1\nmetadata/world_width=640\nmetadata/world_height=360\nmetadata/scroll_x=true\nmetadata/world_origin_x=0\nmetadata/native_click_navigation=true\nmetadata/native_chunks=PackedStringArray("airport_floor","shanghai_native")\n'+N('Environment','Node2D','.')
 s+=N('RiverView','Sprite2D','Environment',('position=Vector2(-568,-41)\n' if cabin else 'position=Vector2(-592,0)\n')+'texture=ExtResource("Sky")\ncentered=false\n')
 if cabin:
  # The continuous window band frames water and sky. Leave roughly one head of
  # clearance over the stair and keep the detailed joinery away from the sightline.
  s+=tiles('UpperDeckhead',0,0,20,2,2)
  for i in range(20):
   x=i*32
   s+=rect('DeckheadBead'+str(i),x,0,2,46,'#c7b99c')
  s+=rect('Cornice',0,39,640,13,'#5a493c')+rect('UpperLip',0,40,640,3,'#c79867')+rect('UnderLip',0,48,640,3,'#946a4b')
  s+=rect('OpeningTop',0,51,640,6,'#dcc7a6')+rect('BackLight',0,57,640,2,'#937d66')
  for i,x in enumerate((5,115,225,335)):
   s+=rect('Stile'+str(i),x-6,55,8,88,'#d9c8a5')+rect('StileEdge'+str(i),x-5,57,2,80,'#a68d6d')+sprite('Port'+str(i),'port',x,59)
  s+=tiles('StairBulkhead',440,51,7,5,2)+tiles('Wainscot',0,138,14,2,3)
  s+=rect('WindowSill',0,136,444,7,'#75503b')+rect('PolishedSill',0,136,444,2,'#d8b57c')
  s+=tiles('NonSlipSaloon',0,198,20,6,0)+rect('Skirting',0,193,640,7,'#594940')+rect('SkirtingLip',0,192,640,2,'#a38868')
  for i,x in enumerate((9,119,229,339)):
   s+=poly('WindowLight'+str(i),[(x+17,201),(x+89,201),(x+44,278),(x-31,278)],'Color(1,0.85,0.56,0.14)')
   s+=poly('GlazingShadow'+str(i),[(x+51,201),(x+54,201),(x+8,278),(x+5,278)],'Color(0.36,0.30,0.31,0.16)')
  s+=rect('StepWell',481,78,88,116,'#806c55')+rect('OpenStairThroat',486,82,78,107,'#334a49')+sprite('Companionway','stairs',484,102)
  s+=sprite('CrewDoor','hatch',582,127)+sprite('RescueRing','ring',13,154)+sprite('Locker','locker',398,146)
  s+=rect('StairsEnamel',479,54,100,19,'#3c5b54')+sign('Up','观景甲板  ↑',493,55,11)
  for i,x in enumerate((61,171,281,391,526)):s+=sprite('CabinLight'+str(i),'lamp',x,19)
  for i,x in enumerate((88,244)):s+=stage_sprite('WindowBench'+str(i),'cabin_bench',x,177,218)
  s+=stage_sprite('SeatedReader','Reader',104,163,219)
 else:
  s+=tiles('WeatherDeck',0,196,20,6,1)+rect('Waterway',0,194,640,6,'#587773')
  for i in range(10):s+=sprite('Bulwark'+str(i),'rail',64*i,157)
  s+=rect('HandrailShadow',0,163,640,3,'#574c42')+rect('Brightwork',0,159,640,3,'#d0a36d')
  for i,x in enumerate(range(8,640,64)):
   s+=poly('StanchionShadow'+str(i),[(x,199),(x+3,199),(x-9,217),(x-13,217)],'Color(0.17,0.28,0.27,0.17)')
  s+=sprite('CompanionwayHood','companion_hood',31,131)+sprite('PortStairHead','stairwell',40,161)+sprite('SafetyRing','ring',276,163)+sprite('SecondRing','ring',477,163)
  s+=sprite('VentilatorCover','decklid',142,170)+sprite('MooringBitts','drum',362,188)+sprite('Vent','vent',595,164)
  s+=rect('StairSignPanel',44,178,34,16,'#3c5b54')+sign('StairSign','舱内',49,178,10)
  s+=rect('Scupper',0,347,640,7,'#647c70')+rect('BoatEdge',0,354,640,6,'#d9d0ae')
  for i,x in enumerate(range(12,640,64)):s+=rect('Drain'+str(i),x,350,18,2,'#405953')
 for i,x in enumerate((123,536)):s+=stage_sprite('AftBench'+str(i),'cabin_bench' if cabin else 'bench',x,262,303)
 s+=N('DepthTraveller','Node2D','.', 'script=ExtResource("DepthPlayer")\n')+N('NPCs','Node2D','.','y_sort_enabled=true\n')
 if cabin:s+=person('Commuter','shanghai.fact.ferry_tea',342,251,7,room)
 else:s+=person('FERRY_CROSS','shanghai.story.ferry_cross',535,255,17,room,True)+person('Passenger','shanghai.fact.ferry_ticket_recall',245,238,10,room)
 if not cabin:
  s+=N('SkylineWatcher','Node2D','NPCs',pos(431,204))+N('Sprite','Sprite2D','NPCs/SkylineWatcher',pos(0,-30)+'scale=Vector2(0.625,0.625)\ntexture=ExtResource("Residents")\nregion_enabled=true\nregion_rect=Rect2(128,576,64,96)\n')
 s+=N('Collisions','Node2D','.')+''.join(collider(*o) for o in obstacles)
 s+=markers('Objectives',{'ferry_cabin':(528,230)} if cabin else {})+markers('SpawnPoints',{'ferry_cabin':(60,270),'ferry_cabin_ferry_cross':(477,260)} if cabin else {'ferry_cross':(154,263)})+markers('Exits',{} if cabin else {'ferry_cross_ferry_cabin':(80,226)})
 (sc/(room+'.tscn')).write_text(s)
# One shelter serves the existing boarding point: open river side above, narrow shore
# gangway and threshold below. Keep the surrounding promenade and its occupants visible.
pier='[gd_scene format=4]\n'+E+Prs(['canopy','kiosk'])+ext('PackedScene','scenes/chapter_02_shanghai/parts/dongjin_berth_vessel.tscn','Moored')+'\n[node name="JinlingLanding" type="Node2D"]\ntexture_filter=1\n'
pier+='\n[node name="BerthingVessel" parent="." instance=ExtResource("Moored")]\n'+pos(199,-65)
pier+=tiles('PontoonGrating',79,-5,3,4,4,'.')+sprite('BerthCanopy','canopy',32,-60,'.')+sign('Plaque','金陵东路渡口',79,-40,11,'.')
pier+=poly('LandingLeftCheek',[(67,-5),(78,-5),(78,121),(67,123)],'Color(0.28,0.38,0.34,1)','.')+poly('LandingRightCheek',[(176,-5),(183,-7),(183,121),(176,123)],'Color(0.28,0.38,0.34,1)','.')
for i in (0,1):
 x=77 if i==0 else 175
 for j in (0,21,43,65,87,109,123):
  pier+=rect('GatePost%d_%d'%(i,j),x,-10+j,3,11,'#687969','.')
 pier+=poly('PassageRail'+str(i),[(x,-13),(x+2,-13),(x+2,111),(x,111)],'Color(0.82,0.81,0.69,1)','.')
pier+=sprite('Reader','kiosk',147,12,'.')+rect('GangwayEdge',78,-1,3,125,'#596e65','.')+rect('GangwayLip',79,120,97,3,'#c3a361','.')
(sc/'parts/dongjin_pier.tscn').write_text(pier)

# Dongchang's arrival landing mirrors the pedestrian gangway and ticket point at
# East Jinling. It stays inside the existing continuous Lujiazui plaza scene.
landing='[gd_scene format=4]\n'+ext('TileSet','assets/tilesets/dongjin_passenger.tres','Kit')+ext('FontFile','assets/art/ui/fonts/noto_sc.otf','Font')+ext('Texture2D','assets/art/props/dongjin/canopy.png','canopy')+ext('Texture2D','assets/art/props/dongjin/kiosk.png','kiosk')
landing+='\n[node name="WharfExit" type="Node2D"]\ntexture_filter=1\n'
landing+=tiles('LandingDeck',0,60,6,3,1,'.')+tiles('GangwayGrating',0,60,2,3,4,'.')
landing+=sprite('BerthCanopy','canopy',0,0,'.')+sign('DongchangSign','东昌路渡口',38,21,12,'.')+sprite('TicketStation','kiosk',108,38,'.')
(sc/'parts/dongchang_landing.tscn').write_text(landing)
# Register in already-discovered cultural conversations; neither is a story gate.
p=root/'assets/data/chapter_02_shanghai/cultural_npcs.json';obj=json.loads(p.read_text())
for k,sp,pref,word,q in [('tea','COMMUTER','Would you hold my cup for a second? I need both hands on those stairs.','茶','What was in her cup: how do you say tea?'),('ticket_recall','PASSENGER','The wind keeps trying to steal this little paper ticket. I’d better put it in my pocket.','票','What is the little paper ticket called?')]:
 id='shanghai.fact.ferry_'+k
 if not any(f['dialogue_id']==id for f in obj['facts']):obj['facts'].append({'dialogue_id':id,'type':'blue','speaker':sp,'beats':[['say',sp,pref],['if_known',word,[['recall',word,q]]]]})
if obj!=json.loads(p.read_text()):p.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n')
# Recover the wider, hand-painted river view from the original sequence. Adjust the
# violet/magenta twilight cast, retaining reflected gold light and full tower silhouettes.
source=Image.open(root/'assets/art/backgrounds/dongjin_pudong.png').convert('RGB')
source=source.resize((752,376),Image.Resampling.LANCZOS)
pix=source.load()
for y in range(source.height):
 for x in range(source.width):
  r,g,b=pix[x,y]
  violet=max(0,min(85,b-g));pink=max(0,min(65,r-g))
  r=min(255,round(r*.93+10+.08*pink));g=min(255,round(g*.94+13+.51*violet+.30*pink));b=min(255,round(b*.89+14))
  pix[x,y]=(r,g,b)
cine=root/'assets/art/cinematics/shanghai'
source.quantize(colors=192,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).save(cine/'dongjin_river_day.png')
# Standing at a corner of the balcony. The rail disappears OUT of the shot at the
# right, leaving the skyline fully open rather than putting a bar through a landmark.
rail=new(660,360);d=ImageDraw.Draw(rail)
for x,y,bot in ((7,268,360),(79,286,360),(190,314,360),(304,343,360)):
 d.polygon([(x-4,y),(x+4,y),(x+4,bot),(x-5,bot)],fill='#3a4544')
 box(d,x-1,y,4,bot-y,'#9caaa0');box(d,x-2,y,1,bot-y,'#d9d4b8')
for y in (289,316):
 ln(d,[(-8,y),(310,y+79)],'#344d50',3);ln(d,[(-8,y-1),(310,y+78)],'#a0b1a6',1)
for dy,col,w in ((0,'#423c38',12),(-3,'#875937',8),(-5,'#c09560',4),(-6,'#e5c293',2)):
 ln(d,[(-8,266+dy),(391,367+dy)],col,w)
rail.save(cine/'dongjin_balcony_rail.png')
