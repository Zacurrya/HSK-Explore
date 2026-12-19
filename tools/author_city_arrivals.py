"""Author five city-specific playable approach scenes. Default output is a NEW staging directory.
No generator runs in the game. After reviewing the scenes, copy only the intended files.
"""
import base64, json, struct, sys
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
if len(sys.argv)!=2:raise SystemExit("Usage: python tools/author_city_arrivals.py NEW_STAGING_DIR")
out=Path(sys.argv[1]);out.mkdir(exist_ok=False,parents=True)
def js(f):return json.loads((ROOT/f).read_text())
def rect(x,y,w,h):return (x,y,w,h)
DATA=[
 ('donghe',4,'hangzhou','Donghe canal landing','hangzhou_guesthouse_lane','Follow the willow bank into the guesthouse lane','Enter the lane',390,889,0),
 ('tangkou',5,'huangshan','Tangkou foothill lane','huangshan_lodge','Climb the stone steps to the lodge lane','Enter lodge lane',620,170,0),
 ('kiln_lane',6,'jingdezhen','Kiln workers’ entrance','ceramics_district','Walk through the open kiln gate into the courtyard','Enter courtyard',330,518,0),
 ('forest_gate',8,'zhangjiajie','Forest Park south approach','','Take the woodland path between the timber posts','Enter the park',476,592,8),
 ('liziba',9,'chongqing','Liziba riverside approach','','Take the steps down and follow the river rail east','Enter viewing plaza',450,973,9)]
route={}
class Room:
 def __init__(self,key,park,exit):
  self.local=None;self.key=key;self.park=park;self.exit=exit;self.res={};self.layers={};self.nodes=[];self.blocks=[];self.i=0
 def resource(self,p,t='Texture2D'):
  k=(p,t)
  if k not in self.res:self.res[k]='R'+str(len(self.res))
  return self.res[k]
 def tile(self,tiles,layer,x,y,uv):
  assert len(uv)>=2
  self.layers.setdefault((tiles,layer),{})[x,y]=uv[:2]
 def spr(self,name,p,x,y,region=None,z=-1,scale=1):
  r=self.resource(p);self.i+=1
  h=region[3] if region else Image.open(ROOT/p).height
  self.nodes.extend([f'[node name="{name}{self.i}" type="Sprite2D" parent="Environment"]',f'position = Vector2({x}, {y})',f'z_index = {z}',f'texture = ExtResource("{r}")',f'offset = Vector2(0, {-h/2:g})',f'scale = Vector2({scale:g}, {scale:g})'])
  if region:self.nodes+=['region_enabled = true',f'region_rect = Rect2({", ".join(map(str,region))})','region_filter_clip_enabled = true']
  self.nodes+=['']
 def shape(self,key,x,y,w,h,disabled=False):self.blocks.append((key,x,y,w,h,disabled))
 def fixture(self,n,p,x,y,region=None,foot=None,scale=1):
  self.spr(n,p,x,y,region,scale=scale)
  if foot:
   w,h=foot;self.shape(n+str(self.i),x-w/2,y-h,w,h)
 def atlas(self,kit,keys,n,x,y,foot=None):
  r=[a*32 for a in keys[n]]
  self.fixture(n.title(),f'assets/art/tilesets/{kit}.png',x,y,r,foot)
 def guy(self,n,x,y,index):
  self.spr(n,'assets/art/characters/crowds/local_residents.png',x,y,(0,{'LaneResident':2976,'Porter':1440,'Potter':2880,'Hiker':2688,'LocalCommuter':1248}[n],64,96),scale=.5625)
  self.local=(x+31,y+12)
  self.shape(n+'Feet',x-8,y-6,16,6)
 def add_city(self):
  k=self.key
  yuz=js('assets/art/tilesets/yuzhong_index.json');street=js('assets/art/tilesets/bund_streets_index.json')['cells']
  hz=js('assets/art/tilesets/hangzhou_courtyard.json');hs=js('assets/art/tilesets/huangshan_ascent.json')
  jz=js('assets/art/tilesets/jingdezhen_market.json')['cells']
  lz=js('assets/art/tilesets/chongqing/liziba_native.json') if k=='liziba' else {}
  for y in range(15):
   for x in range(32):
    v=(x*7+y*3+(x*y)//3)%4
    if k=='liziba':
     # An ordinary riverside turnout west of the lookout. The CITY is north/up; the Jialing is south.
     # The steps descend in the direction of play. The lower promenade continues east into the existing plaza.
     name=('ivy'+str(v) if y<2 and (x+2*y)%7<=1 else 'retaining'+str(v)) if y<3 else 'sand'+str(v) if y==3 else 'asphalt'+str(v) if y in (4,5,6) else 'granite'+str(v) if y in (7,10,11,12) else 'retaining'+str(v) if y in (8,9) else 'water'+str(v)
     if y in (8,9) and 16<=x<=19:name='steps'
     self.tile('liziba_native','Ground',x,y,lz[name])
     # Street paint, kerbs and railing contain real alpha: keep asphalt or water beneath them.
     if y==4:self.tile('liziba_native','Kerbs',x,y,lz['curbN'])
     if y==5 and x%7 in (2,3):self.tile('liziba_native','LanePaint',x,y,lz['laneDash'])
     if y==6:self.tile('liziba_native','Kerbs',x,y,lz['kerbRamp' if x in (13,14,15) else 'curbS'])
     if y==13:self.tile('liziba_native','RiverRail',x,y,lz['railBody' if x not in (0,31) else 'railStart' if x==0 else 'railEnd'])
     if y==8 and (x<16 or x>19):self.tile('liziba_native','WallCaps',x,y,lz['cap'])
     if y in (8,9) and x in (15,20):self.tile('liziba_native','StairRails',x,y,lz['railL' if x==15 else 'railR'])
     continue
    if k=='kiln_lane':
     # A local four-surface kiln palette, not the Bund road or Wuhan parking kit.
     kit='kiln_loading_yard'
     if y<2 or (y<5 and not 14<=x<=17):uv=(2+x%2,2+y%2)
     elif 3<=y<=5 and 14<=x<=17:uv=(x%4,3+y)
     elif y<8 and (15<=x<=16 or y<6):uv=(x%2,y%2)
     elif y<9:uv=(2+x%2,y%2)
     elif y==9 and 8<=x<=11:uv=(0 if x==8 else 2 if x==11 else 1,5)
     elif y==13 and x%6==3:uv=(3,5)
     elif y==9:uv=(2 if x in (4,16,27) else x%2,4)
     else:uv=(x%2,2+y%2)
     self.tile(kit,'Ground',x,y,uv)
     continue
    if k=='donghe':kit='hangzhou_courtyard';uv=hz[('canal' if y<4 or (y<6 and x<10) else 'limestone')+str(v)]
    elif k=='tangkou':kit='huangshan_ascent';uv=hs[('scrub' if y<4 else 'earth' if y<5 else 'flag')+str(v)]
    elif k=='kiln_lane':kit='jingdezhen_market';uv=jz[('workshop_brick_' if y<4 else 'courtyard_brick_' if y<6 else 'reclaimed_stone_')+str(v)]
    elif k=='forest_gate':
     # A real trail branches off the stone forecourt, bends past the rail and carries on beyond it.
     kit='wulingyuan';center=19 if y<4 else (18 if y<7 else 17)
     track=abs(x-center)<=1
     bank=12 if y<5 else (8 if y<7 else 0)
     uv=((8 if track and y<7 else bank)+(x%2+2*(y%2)),0)
    else:kit='yuzhong';uv=yuz[('garden' if y<4 else 'paving')+str(v)]
    if 10<=y<=13:
     kit='bund_streets';uv=street['asphalt'+str(v)]
     if y==12 and x%6 in [1,2]:uv=street['dash']
    elif y==9:
     kit='bund_streets';uv=street['pale'+str(v)] if abs(x*32+16-self.park)<103 else street['north_curb']
    elif y==14:
     kit='yuzhong';uv=yuz['kerb_S']
    self.tile(kit,'Ground',x,y,uv)
  # A painted road bay, rather than a floating navigation symbol.
  if k not in ('kiln_lane','liziba'):
   for dx in (-3,3):
    self.tile('bund_streets','BayEnds',int(self.park//32)+dx,9,street['ramp_top'])
   self.fixture('CycleRack','assets/art/props/wuhan/curb_cycle_bay.png',self.park-72,290,foot=(45,7))
  self.shape('PedestrianCurb',0,245 if k=='liziba' else 263,1024,10);self.shape('NearVerge',0,416 if k=='liziba' else 442,1024,64)
  self.shape('ParkedBike',self.park-22,228 if k=='liziba' else 309 if k=='kiln_lane' else 283,45,9,True)
  if k=='donghe':
   self.shape('CanalWater',0,0,1024,122);self.shape('CanalReturn',0,124,315,64)
   for x in range(32):
    if x in [27,28]:
     for y in range(4):self.tile('hangzhou_courtyard','LaneBeyond',x,y,hz['stones'+str((x+y)%4)])
    else:self.tile('hangzhou_courtyard','BankEdge',x,6 if x<10 else 4,hz['trim1'])
   for x in [90,310,585]:self.atlas('hangzhou_courtyard',hz,'willow1',x,220 if x<=310 else 177,(15,12))
   for x in range(336,665,32):self.atlas('hangzhou_courtyard',hz,'rail',x,153)
   self.atlas('hangzhou_courtyard',hz,'skiff',517,111)
   # The opening between the two shopfronts actually leads into Donghe Lane.
   for a,b in [(690,6),(929,4)]:
    for i in range(b):
     x=a+i*32;self.atlas('hangzhou_courtyard',hz,'glass' if i%2 else 'beam',x,168)
     self.atlas('hangzhou_courtyard',hz,'eavemid',x,88)
    self.shape('Shop'+str(a),a-16,125,b*32,43)
   self.atlas('hangzhou_courtyard',hz,'lantern',805,131)
   self.atlas('hangzhou_courtyard',hz,'basket0',770,202,(24,8))
   self.guy('LaneResident',903,201,1)
  elif k=='tangkou':
   self.shape('TreeLine',0,0,1024,121)
   for x in range(4,7):
    for y in (3,):self.tile('huangshan_ascent','InnPath',x,y,hs['flag'+str((x+y)%4)])
   for x in range(3,9):
    self.atlas('huangshan_ascent',hs,'door' if x==5 else 'screen' if x%2==0 else 'plaster',x*32+16,129)
    self.atlas('huangshan_ascent',hs,'roofleft' if x==3 else 'roofright' if x==8 else 'roofmid',x*32+16,79)
   for x,n,y in [(35,'outcrop0',164),(297,'crooked',180),(440,'outcrop2',146),(632,'bent_pine',163),(850,'crooked',139),(980,'outcrop1',190)]:
    self.atlas('huangshan_ascent',hs,n,x,y,(52,15))
   for x in range(4,7):
    for y in range(4,8):
     self.tile('huangshan_ascent','Steps',x,y,hs[('steptop' if y==4 else 'stepend' if y==7 else 'stepflight')+str(x-4)])
   for x in [112,240]:
    self.atlas('huangshan_ascent',hs,'rucksack',x,189,(20,8))
   self.atlas('huangshan_ascent',hs,'bench',425,203,(49,10))
   self.guy('Porter',290,226,0)
  elif k=='kiln_lane':
   art='assets/art/props/jingdezhen/loading_yard/'
   self.shape('WestWorkshop',0,0,473,197)
   self.shape('EastWorkshop',563,0,461,197)
   self.shape('InnerWall',473,0,90,63)
   # Side bays use the local facade masonry and roof profile, not a city panorama.
   for x in [17,107,197,839,929,1019]:
    self.spr('SideBay',art+'gate.png',x,195,(87,11,90,124))
   self.spr('InsidePorcelainShelf',art+'rack.png',555,140,z=-3,scale=.70)
   self.spr('FactoryEntrance',art+'gate.png',518,200)
   # The roof covers the avatar when the doorway is actually crossed.
   self.spr('DoorLintel',art+'gate.png',518,112,(215,0,122,47),z=1)
   self.fixture('GreenwareRack',art+'rack.png',695,203,foot=(38,8))
   self.fixture('Handcart',art+'cart.png',220,228,foot=(54,8))
   self.fixture('DryingTrestle',art+'table.png',616,228,foot=(60,8))
   self.fixture('PackingTrestle',art+'table.png',875,211,foot=(60,8))
   self.guy('Potter',403,224,2)
  elif k=='forest_gate':
   # Clear between two physical, capped timber posts. No game action at the closed ticket office.
   self.shape('ForestWest',0,0,540,145);self.shape('ForestEast',647,0,377,145)
   self.shape('DistantTreeLine',540,0,107,40)
   self.spr('DistantRidge','assets/art/backgrounds/zhangjiajie/forest_gate.png',512,72,z=-5)
   for x,y,n in [(76,155,'pine_0'),(239,141,'pine_3'),(440,139,'pine_1'),(710,118,'pine_3'),(977,150,'pine_1')]:
    self.fixture('Pine','assets/art/props/zhangjiajie/'+n+'.png',x,y,foot=(17,11))
   for x,y,n in [(166,163,'scrub_0'),(344,144,'scrub_1'),(484,155,'stream_fern_cobbles'),(686,150,'scrub_3')]:
    self.fixture('ForestMargin','assets/art/props/zhangjiajie/'+n+'.png',x,y,foot=(22,7))
   for x,y,n,scale in [(651,80,'stream_exposed_roots',.65),(574,101,'stream_fern_cobbles',.58),(548,133,'stream_exposed_roots',.64),(638,151,'scrub_1',.48),(545,169,'stream_fern_cobbles',.64)]:
    self.spr('SoftTrailEdge','assets/art/props/zhangjiajie/'+n+'.png',x,y,z=-2,scale=scale)
   for x in [12,13,14,15,16,20,21,22]:
    self.tile('wulingyuan','TimberRail',x,5,(0 if x in (12,20) else 2 if x in (16,22) else 1,6))
   self.shape('WestTimberRail',385,174,148,9);self.shape('EastTimberRail',648,174,82,9)
   self.fixture('TrailMap','assets/art/props/zhangjiajie/trail_map.png',405,214,foot=(95,12))
   self.fixture('TicketOffice','assets/art/props/zhangjiajie/ticket_shelter.png',876,173,foot=(193,17))
   self.fixture('TrailBench','assets/art/props/zhangjiajie/bench.png',220,216,foot=(65,10))
   self.guy('Hiker',492,233,0)
  else:
   # Flanking retaining walls make the stair the physical connection, not a decorative staircase glued to a wall.
   self.shape('UpperBank',0,0,1024,96)
   self.shape('LowerRetainingWest',0,251,499,67);self.shape('LowerRetainingEast',651,251,373,67)
   self.fixture('SingleStreetfront','assets/art/props/chongqing_blocks/tea_house.png',177,112,foot=(145,8))
   self.spr('SandstoneCut','assets/art/props/chongqing_blocks/sandstone_outcrop.png',742,90)
   self.spr('WesternSandstone','assets/art/props/chongqing_blocks/sandstone_outcrop.png',-35,90)
   # Two separate rest areas, leaving the long eastern sightline and path completely open.
   self.fixture('WestShade','assets/art/props/wuhan/camphor_seat.png',253,391,foot=(49,9))
   self.fixture('UpperShade','assets/art/props/wuhan/camphor_seat.png',894,117,foot=(49,9))
   # Low bike-hitch rails share the station's painted street hardware.
   self.spr('BikeHitch','assets/art/tilesets/chongqing/liziba_native.png',411,247,(416,64,32,32))
   self.spr('BikeHitchEnd','assets/art/tilesets/chongqing/liziba_native.png',379,247,(384,64,32,32))
   self.guy('LocalCommuter',651,375,2)
 def save(self,folder):
  def group(n):return [f'[node name="{n}" type="Node2D" parent="."]','']
  def marker(n,g,x,y):return [f'[node name="{n}" type="Marker2D" parent="{g}"]',f'position = Vector2({x}, {y})','']
  self.add_city()
  terrain=[]
  for i,((kit,layer),cells) in enumerate(self.layers.items()):
   r=self.resource('assets/tilesets/'+kit+'.tres','TileSet')
   buf=b'\0\0'+b''.join(struct.pack('<6h',x,y,0,*cell,0) for (x,y),cell in cells.items())
   terrain += [f'[node name="{layer}{i}" type="TileMapLayer" parent="Environment"]',f'z_index = {-10 if layer=="Ground" else -7}','tile_map_data = PackedByteArray("'+base64.b64encode(buf).decode()+'")',f'tile_set = ExtResource("{r}")','collision_enabled = false','']
  bike=self.resource('assets/art/vehicles/electric_moped.png')
  header=['[gd_scene format=4]','']+[f'[ext_resource type="{t}" path="res://{p}" id="{r}"]' for (p,t),r in self.res.items()]+['']
  body=[f'[node name="Arrival{self.key.title().replace("_","")}" type="Node2D"]','texture_filter = 1','metadata/world_width = 1024.0','metadata/world_height = 480.0','metadata/native_region = true','metadata/native_click_navigation = true','metadata/native_chunks = PackedStringArray("airport_floor","shanghai_native")','']+group('Environment')+terrain+self.nodes
  body+=[f'[node name="ArrivalMoped" type="Sprite2D" parent="Environment"]',f'position = Vector2({self.park}, {203 if self.key=="liziba" else 290 if self.key=="kiln_lane" else 260})','visible = false',f'texture = ExtResource("{bike}")','region_enabled = true','region_rect = Rect2(64, 0, 64, 72)','']
  body+=group('NPCs')+group('Objectives')+marker('LocalTip','Objectives',*self.local)+marker('ParkMoped','Objectives',self.park,224 if self.key=='liziba' else 309)+marker('WalkIntoTown','Objectives',self.exit,152 if self.key=='kiln_lane' else 111 if self.key=='forest_gate' else 362 if self.key=='liziba' else 172)
  body+=group('SpawnPoints')+marker('Arrival','SpawnPoints',52,177 if self.key=='liziba' else 349)+marker('StandByMoped','SpawnPoints',self.park+29,240 if self.key=='liziba' else 287)+group('Exits')+group('Collisions')
  for i,(key,x,y,w,h,disabled) in enumerate(self.blocks):
   header += [f'[sub_resource type="RectangleShape2D" id="B{i}"]',f'size = Vector2({w}, {h})','']
   body += [f'[node name="{key}" type="StaticBody2D" parent="Collisions"]',f'position = Vector2({x+w/2:g}, {y+h/2:g})',f'[node name="Shape" type="CollisionShape2D" parent="Collisions/{key}"]',f'shape = SubResource("B{i}")','disabled = '+str(disabled).lower(),'']
  path=out/folder/('arrival_'+self.key+'.tscn');path.parent.mkdir(parents=True,exist_ok=True);path.write_text('\n'.join(header+body))
for key,n,city,room,next_id,walk,verb,park,gate,onward in DATA:
 Room(key,park,gate).save('scenes/chapter_%02d_%s'%(n,city))
 data=dict(area='arrival_'+key,room=room,chapter=n,objective='Pull into the marked bay',park_goal='Pull into the marked bay and park',walk_goal=walk,enter_verb=verb,target=[park,224 if key=='liziba' else 309],next=next_id,arrival='SpawnPoints/Arrival',marker='Objectives/ParkMoped',road=True,beats=[])
 if onward:data['onward']=onward
 route['arrival_'+key]=data
p=out/'city_arrivals_dialogue_candidate.json';p.write_text(json.dumps({'id':'table/city_arrivals','kind':'table','status':'active','data':route},indent=2,ensure_ascii=False)+'\n')
