"""Author original native-scale station modules. Stages output outside the checkout by default."""
from pathlib import Path
from PIL import Image, ImageDraw
import argparse, base64, struct
R=Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser()
parser.add_argument('--out',type=Path,required=True,help='staging root for the editable resources')
OUT=parser.parse_args().out.resolve()
DIR='assets/art/props/suzhou_station'
T='assets/art/tilesets/suzhou_arrival_materials.png'
TS='assets/tilesets/suzhou_arrival_materials.tres'
PART='scenes/chapter_03_suzhou/parts'
for f in [DIR,T.rsplit('/',1)[0],TS.rsplit('/',1)[0],PART]:(OUT/f).mkdir(exist_ok=True,parents=True)
def ink(s):return '#'+s
class Canvas:
 def __init__(self,w,h):self.i=Image.new('RGBA',(w,h));self.d=ImageDraw.Draw(self.i)
 def b(self,x,y,w,h,c):self.d.rectangle((x,y,x+w-1,y+h-1),fill=ink(c))
 def l(self,xy,c,w=1):self.d.line(xy, fill=ink(c),width=w)
 def p(self,xy,c):self.d.polygon(xy,fill=ink(c))
 def oval(self,box,c):self.d.ellipse(box,fill=ink(c))
 def save(self,k):self.i.save(OUT/DIR/(k+'.png'))
# Tile atlas: floor, tactile straight / intersection, stair treads, wall and trim.
tiles={}
def tile(k):
 c=Canvas(32,32);tiles[k]=c;return c
for k,base in enumerate(['b8bab3','bcbdb4','b4b6ad','a9ada7','b1b8b1','aaafa9','a1aaa5','afb4aa']):
 c=tile(k);c.b(0,0,32,32,base);c.l([(0,31),(31,31)],'9da59e');c.l([(31,0),(31,30)],'a0a69d')
 c.l([(1,0),(30,0)],'c3c6bb')
 # Sparse marks in runs, not procedural television snow.
 for x,y in [(2+k,8),(21-k,18),(7+(k*3)%14,25)]:c.b(x,y,2,1,'b2b6ab')
for k,base in [(8,'c9c7bb'),(9,'bdc0b7'),(10,'c3c4ba')]:
 c=tile(k);c.b(0,0,32,32,base);c.l([(31,0),(31,31)],'a6aca1');c.b(0,31,32,1,'a4a99f');c.b(0,1,31,1,'d2d2c5')
for k,ports in {11:"LR",12:"UD",13:"LRUD",20:"RU",21:"LU",22:"LRD",23:"D",24:"U"}.items():
 c=tile(k)
 for port in ports:
  if port in "LR":
   for yy in [12,16,20]:
    x=0 if port=="L" else 15
    c.b(x,yy,17,2,'b49d6e');c.b(x,yy,17,1,'d8c38d')
  else:
   for xx in [12,16,20]:
    y=0 if port=="U" else 15
    c.b(xx,y,2,17,'b49d6e');c.b(xx,y,2,17,'cfb980')
 if k not in [11,12]:
  c.b(9,9,16,16,'c4b381')
  for y in [11,16,21]:
   for x in [11,16,21]:c.b(x,y,2,2,'9d895e');c.b(x,y,2,1,'e2d19f')
# Canopy soffit, warm-white flat panels; column wraps and the rhombus are fixtures.
for k in [14,15,16,17]:
 c=tile(k);c.b(0,0,32,32,['677575','9aaba2','afb9ad','73827c'][k-14])
 for y in range(2,32,4):c.b(0,y,32,1,['71807c','a4b0a5','bcc4b7','849187'][k-14])
 c.b(31,0,1,32,'78857e')
c=tile(18);c.b(0,0,32,32,'8e9991');c.b(0,0,32,4,'afbaac');c.b(0,27,32,5,'687770')
c=tile(19);c.b(0,0,32,32,'a6afa7');c.b(0,4,32,6,'dbc186')
for x in range(1,32,4):c.b(x,5,2,3,'b29a66')
c.b(0,12,32,1,'e3e0cd');c.b(0,14,32,7,'788680');c.b(0,21,32,11,'5c6966')
at=Image.new('RGBA',(256,128))
for n,c in tiles.items():at.paste(c.i,((n%8)*32,(n//8)*32))
at.save(OUT/T)
(OUT/TS).write_text('[gd_resource type="TileSet" format=3]\n\n[ext_resource type="Texture2D" path="res://'+T+'" id="Texture"]\n\n[sub_resource type="TileSetAtlasSource" id="Atlas"]\ntexture = ExtResource("Texture")\ntexture_region_size = Vector2i(32,32)\n'+''.join(f'{k%8}:{k//8}/0 = 0\n' for k in tiles)+'\n[resource]\ntile_size = Vector2i(32,32)\nsources/0 = SubResource("Atlas")\n')
# Body-height locker bank, a single shared PIN reader, large luggage cells and small upper doors.
c=Canvas(150,79);c.b(3,7,146,71,'79857e');c.b(1,3,146,72,'465859');c.b(2,3,143,69,'d6d9c9')
c.b(4,6,140,64,'87958c')
for column in range(4):
 x=5+column*27
 for y,h in [(8,20),(29,36)]:
  c.b(x,y,26,h,'516568');c.b(x+1,y+1,24,h-3,'acbdb2');c.b(x+2,y+2,22,h-6,'beccc0')
  c.b(x+2,y+2,21,1,'e4e6d3');c.b(x+20,y+5,3,7,'647a76');c.b(x+20,y+5,2,1,'e1e1c8')
  c.b(x+3,y+4,8,4,'819690');c.b(x+4,y+5,4,1,'e5e5ce')
  if h>25:
   for yy in [y+h-8,y+h-6]:c.b(x+4,yy,10,1,'899e95')
c.b(115,7,28,59,'465b5c');c.b(117,9,23,54,'586e6b')
c.b(119,13,18,13,'263e42');c.b(121,15,14,9,'93c6b3');c.b(122,17,9,1,'577c74');c.b(122,20,5,1,'577c74')
for y in range(30,45,5):
 for x in [120,126,132]:c.b(x,y,4,3,'bcc5b4');c.b(x,y+2,3,1,'89998f')
c.b(121,49,14,2,'304746');c.b(3,70,140,4,'77867e');c.b(5,74,139,3,'4e605d');c.save('lockers')
def door(name,w,h,open=True):
 c=Canvas(w,h);c.b(1,0,w-2,h-2,'aab3a8');c.b(3,3,w-6,h-5,'354849')
 c.b(7,8,w-14,h-11,'5b7070');c.b(9,10,w-18,h-13,'819592')
 middle=w//2
 for side,x in enumerate([9,middle+1]):
  ww=(w-19)//2
  c.b(x,11,ww,h-22,'809897' if side==0 else '98aaa4');c.b(x,14,ww,18,'a5b9b0');c.b(x,34,ww,5,'92a69f')
  c.p([(x,48),(x+ww-2,26),(x+ww-2,34),(x,58)],'b2c1b3')
  c.b(x,54,ww,4,'576f6d');c.b(x,55,ww,1,'e0ce97')
  c.b(x,h-15,ww,5,'647b77')
 if open:
  c.b(middle-17,10,34,h-14,'293f40');c.b(middle-14,14,28,h-22,'3c5553');c.b(middle-12,21,24,h-29,'667e72');c.b(middle-12,32,24,h-43,'819284');c.p([(middle-12,h-12),(middle+12,h-17),(middle+15,h-7),(middle-16,h-7)],'acb6a3')
  c.b(middle-19,11,2,h-14,'c4cdc0');c.b(middle+16,11,2,h-14,'c4cdc0');c.b(middle-14,16,2,h-23,'475c56')
 else:c.b(middle-1,10,3,h-12,'c5cdc1')
 c.b(0,h-5,w,2,'d8dccb');c.b(1,h-3,w-2,2,'6d8079');c.save(name)
door('square_doors',100,81);door('side_door',60,69);door('return_door',72,78)
def column():
 c=Canvas(23,107);c.b(3,3,17,97,'77867e');c.b(1,2,19,98,'bdc3b6');c.b(2,2,4,98,'d4d6c8');c.b(13,2,6,98,'9eaaa0')
 for y in [33,62,87]:c.b(2,y,17,1,'9da99f');c.b(2,y+1,16,1,'cdd1c2')
 c.b(1,81,19,17,'aaafa5');c.b(3,81,3,17,'c8cec1');c.b(1,97,20,4,'74847a');c.b(0,101,22,3,'5c6e66');c.save('pier')
column()
c=Canvas(75,31);c.b(5,24,67,4,'707f77')
for x in [3,27,51]:
 c.b(x+3,4,18,12,'43565b');c.b(x+4,2,16,12,'78908d');c.b(x+5,2,14,2,'adbbb0')
 c.b(x+5,14,15,2,'4f6768');c.p([(x+2,15),(x+20,15),(x+22,20),(x,20)],'a6b8ac');c.b(x,20,22,3,'566e69')
for x in [11,60]:c.b(x,22,3,6,'536562');c.b(x-2,28,7,2,'455653')
c.save('bench')
c=Canvas(54,35);c.b(2,13,50,18,'4e6765');c.b(4,5,47,19,'81938a');c.b(5,3,45,4,'b0b8a7');c.b(4,21,47,10,'6a8076')
for x in range(9,47,5):c.b(x,9,2,12,'526c68');c.b(x,10,1,10,'95a79a')
c.b(2,30,50,3,'455a55');c.save('vent')
def glazing():
 c=Canvas(64,45);c.b(0,0,64,45,'556c6d');c.b(2,3,60,39,'93a8a2')
 c.p([(2,28),(27,3),(39,3),(3,41)],'aabbb0');c.p([(33,42),(62,13),(62,20),(41,42)],'a4b8ae')
 c.l([(1,21),(31,3),(61,21),(31,40),(1,21)],'c0cdc0',2);c.b(31,1,2,42,'627c79');c.b(0,43,64,2,'435956');c.save('clerestory')
glazing()
c=Canvas(132,47);c.p([(2,11),(9,4),(124,4),(131,11),(130,17),(2,17)],'647a76');c.b(5,6,121,4,'d0d6c6')
c.b(5,14,122,29,'8a9e95');c.b(8,16,116,22,'bdc8b9');c.b(11,17,110,2,'d7dccc');c.b(5,39,123,4,'5d736b');c.b(8,43,117,3,'425952')
for x in [14,33,99,118]:c.b(x,19,1,16,'a6b4a9')
c.save('counter')
# One divided-in-depth descent, NOT two decorative islands. Two short runs share one rest landing.
c=Canvas(216,188);c.b(0,0,216,188,'526661');c.b(12,0,192,188,'aab3a8')
y=0
while y<188:
 if 82<=y<96:
  c.b(13,y,190,96-y,'c0c4b6');c.b(13,94,190,2,'9ca99d');y=96;continue
 h=6 if y<83 else 8
 # The upper lip casts a cool shadow into the landing; tread/riser ratio changes with distance.
 grade=min(3,y//47)
 faces=['8d9d97','99a69c','a9b3a7','b9c1b2']; edge=['bbc5b5','c1c8b7','cdd2bf','d6dac8']; shade=['6e847c','7d9085','87998b','92a18f']
 c.b(12,y,192,h,faces[grade]);c.b(14,y,188,2,edge[grade]);c.b(14,y+h-2,188,2,shade[grade])
 for xx in [70,137]:c.b(xx,y+2,1,max(1,h-4),shade[grade])
 if y<8 or y>171:c.b(15,y+1,186,1,'cfb579')
 y+=h
for x,right in [(0,False),(198,True)]:
 c.b(x,0,18,188,'5a706b');c.b(x+2,0,12,188,'a7b8ac');c.b(x+4,0,6,188,'c7d0bf')
 for y in [7,46,86,126,168]:c.b(x+7,y,3,12,'758980')
 c.b(x+6,0,4,183,'465f5d');c.b(x+6,0,2,181,'e0dfc8');c.b(x+4,180,7,5,'788a7e')
# Side stringers taper toward the far landing, with brackets anchored to treads.
for side in [-1,1]:
 a,b=(12,25) if side==-1 else (204,191)
 c.p([(a,187),(a,0),(b,0)],'6e837b')
 c.l([(a,185),(b,0)],'e0dfc9',2)
 for yy in [22,62,107,151]:
  xx=round(b+(a-b)*yy/187);c.b(xx-1,yy,3,10,'597168')
c.save('stair')
# Each architectural panel is individually editable; walkable tile fields never contain a prop.
class Room:
 def __init__(self,n):
  self.n=n;self.res={};self.nodes=[];self.seen=set()
 def ref(self,k,typ,p):
  self.res[k]=f'[ext_resource type="{typ}" path="res://{p}" id="{k}"]';return f'ExtResource("{k}")'
 def node(self,n,t,fields):
  assert n not in self.seen,n
  self.seen.add(n);self.nodes+=['[node name="'+n+'" type="'+t+'" parent="."]\n'+fields]
 def grid(self,n,cells):
  ref=self.ref('Palette','TileSet',TS)
  buf=b'\x00\x00'+b''.join(struct.pack('<hhhhhh',x,y,0,v%8,v//8,0) for (x,y),v in sorted(cells.items()) )
  self.node(n,'TileMapLayer',f'tile_set = {ref}\ntile_map_data = PackedByteArray("{base64.b64encode(buf).decode()}")')
 def sprite(self,n,asset,x,y):
  f=asset if '/' in asset else DIR+'/'+asset+'.png'
  ref=self.ref('tex'+Path(f).stem,'Texture2D',f)
  self.node(n,'Sprite2D',f'position = Vector2({x},{y})\ntexture = {ref}\ncentered = false')
 def rect(self,n,x,y,w,h,col):
  c=', '.join(f'{int(col[i:i+2],16)/255:.4f}' for i in (0,2,4))
  self.node(n,'ColorRect',f'offset_left = {x}\noffset_top = {y}\noffset_right = {x+w}\noffset_bottom = {y+h}\nmouse_filter = 2\ncolor = Color({c},1)')
 def label(self,n,x,y,w,h,string,size=10,col='e4e6d8'):
  ref=self.ref('SC','FontFile','assets/art/ui/fonts/noto_sc.otf');c=', '.join(f'{int(col[i:i+2],16)/255:.4f}' for i in (0,2,4))
  self.node(n,'Label',f'offset_left = {x}\noffset_top = {y}\noffset_right = {x+w}\noffset_bottom = {y+h}\nmouse_filter = 2\ntheme_override_fonts/font = {ref}\ntheme_override_font_sizes/font_size = {size}\ntheme_override_colors/font_color = Color({c},1)\ntext = "{string}"\nhorizontal_alignment = 1\nvertical_alignment = 1')
 def sign(self,n,x,y,w,text):
  self.rect(n+'Bracket',x+2,y+2,w,18,'76857d');self.rect(n+'Case',x,y,w,17,'435650');self.rect(n+'Inner',x+2,y+2,w-4,12,'385e53');self.rect(n+'Edge',x,y,w,1,'a4afa0')
  self.label(n,x+2,y-1,w-4,18,text,10)
 def mural(self,x,y):
  self.rect('MuralBacking',x-4,y-4,188,68,'829084');self.rect('MuralGlaze',x-2,y-2,184,64,'d2ccb8');self.sprite('CanalPanel','assets/art/props/suzhou_station_canal_mural.png',x,y)
 def save(self,path):
  (OUT/PART/path).write_text('[gd_scene format=4]\n\n'+'\n'.join(self.res.values())+'\n\n[node name="'+self.n+'" type="Node2D"]\ntexture_filter = 1\n\n'+'\n\n'.join(self.nodes)+'\n')
def cells(x,y,w,h,fn):return {(X,Y):(fn(X,Y) if callable(fn) else fn) for Y in range(y,y+h) for X in range(x,x+w)}
def hall(r):
 r.grid('StationShell',cells(0,0,20,6,lambda x,y: [14,15,16,8+(x//2)%3,8+(x//2)%3,9][y]))
 for y,c,ht in [(24,'425652',4),(30,'c4cabb',2),(57,'4f615c',5),(62,'c7cabb',2),(186,'8f9b90',3),(189,'66796f',4)]:
  r.rect('Cornice'+str(y),0,y,640,ht,c)
 for ix,x in enumerate([2,109,223,412,527,635]):
  r.rect('BeamFace'+str(ix),x,0,5,58,'acb7a8');r.rect('BeamShade'+str(ix),x+5,0,2,58,'708479')
 for ix,x in enumerate([44,160,298,473,572]):
  r.rect('LightRecess'+str(ix),x,16,27,5,'62716b');r.rect('LightTube'+str(ix),x+2,16,23,2,'e9e2c9')
 r.grid('ConcourseFloor',cells(0,6,20,5,lambda x,y:(x//2+y)%4))
 for x in [20,224,436,616]:r.sprite('Pier'+str(x),'pier',x,88)
def floor(r,y=6,rows=6):
 r.grid('Floor',cells(0,y,20,rows,lambda x,Y: (x//2+Y)%4))
r=Room('SuzhouArrivalHall');hall(r)
for i,x in enumerate([29,92,155,258,321,384,468,531]):r.sprite('HighGlazing'+str(i),'clerestory',x,35)
r.mural(250,100)
r.sprite('StorageBank','lockers',34,126) # right-hand keypad is the A12 interaction.
r.sign('Luggage',60,102,101,'行李寄存  Lockers')
r.label('A12',147,183,24,13,'A12',9,'d6e0bf')
r.sprite('ConcourseBench','bench',290,177)
r.sprite('SouthSquareDoor','square_doors',507,122)
r.sign('SouthSquare',505,99,104,'南广场  South Sq.')
r.grid('TactileNetwork',{**cells(5,8,13,1,11),(5,8):20,(5,7):12,(5,6):23,(17,8):21,(17,7):12,(17,6):23,(10,8):22,(10,9):12})
for i,(x,w) in enumerate([(0,211),(429,211)]):
 r.rect('LandingWall'+str(i),x,308,w,12,'778980');r.rect('LandingStone'+str(i),x,307,w,4,'c4cbbb')
 # Endposts visibly terminate BEFORE the travel opening.
 for j in range(x+5,x+w,34):
  r.rect('LandingPost'+str(j),j,297,3,13,'6e8077');r.rect('LandingGlint'+str(j),j,297,1,12,'bcc6b6')
 r.rect('LandingRail'+str(i),x,295,w,3,'526861');r.rect('LandingRailLight'+str(i),x,295,w,1,'cfd2be')
r.save('suzhou_station_concourse.tscn')
r=Room('SuzhouPlatformPassage')
r.grid('PlatformFloor',cells(0,0,20,8,lambda x,y: [17,14,15,8+(x//2)%3,9,4+(x//2)%4,4+(x//2)%4,19][y]))
# Parent position y=320, row 5 is its 480 platform. Door thresholds meet the accessible platform.
for x in [0,430]:
 r.rect('WingBeam'+str(x),x,22,210,6,'536862');r.rect('BeamUnderlight'+str(x),x+25,27,41,2,'ddd9bd')
 r.rect('LintelRebate'+str(x),x,57,210,4,'6a7f74')
 r.rect('SideEdge'+str(x),x,156,210,4,'6c8075')
for idx,x in enumerate([6,197,426,612]):
 r.sprite('StairWingPier'+str(idx),'pier',x,55)
for idx,x in enumerate([100,453]):r.sprite('SideGlass'+str(idx),'clerestory',x,92)
r.sprite('WaitingDoor','side_door',34,91);r.sprite('InformationDoor','side_door',545,91)
r.sign('WaitingSign',15,65,97,'休息室  Lounge');r.sign('InformationSign',520,65,100,'问讯  Information')
r.sprite('ServiceVent','vent',132,123);r.sprite('EastVent','vent',460,123)
r.sprite('ArrivalStair','stair',212,-18)
# The sign is on the wing, not hung across steps or a traveller's head.
r.sign('PassageSign',98,36,110,'出站通道  To exit')
r.grid('PlatformWarning',cells(0,7,20,1,19))
r.save('suzhou_station_platform_wings.tscn')
for info in [False,True]:
 r=Room('SuzhouInformation' if info else 'SuzhouLounge');hall(r);floor(r,11,1)
 r.sprite('ReturnDoor','return_door',525,125);r.sign('Platform',519,100,85,'站台  Platform')
 if info:
  r.mural(38,125)
  r.sign('CounterName',275,82,94,'问讯处  Help desk')
  # The clerk stays a live sprite from the parent scene; desk is drawn after that actor.
  r.sprite('EastVent','vent',454,158)
 else:
  r.mural(101,88)
  r.sprite('BenchWest','bench',107,176);r.sprite('BenchMiddle','bench',277,176);r.sprite('BenchEast','bench',374,176)
  r.sprite('LoungeVent','vent',352,115);r.sign('RestArea',55,46,110,'休息室  Lounge')
 r.save('suzhou_station_information_wall.tscn' if info else 'suzhou_station_service_hall.tscn')
