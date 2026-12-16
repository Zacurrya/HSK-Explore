"""Explicit editor bake. 32px grid, zero gutters. Run before importing in Godot."""
from pathlib import Path
from PIL import Image,ImageDraw
import struct,base64,random
rng=random.Random(812)
art=Path('assets/art')
props=art/'props'
sh=Path('scenes/chapter_02_shanghai')
su=Path('scenes/chapter_03_suzhou')
def canvas(w,h):
 global im,d
 im=Image.new('RGBA',(w,h))
 d=ImageDraw.Draw(im)
def box(x,y,r,b,c):d.rectangle((x,y,r,b),'#'+c)
def line(p,c,w=1):d.line(p,'#'+c,w)
def poly(p,c):d.polygon(p,'#'+c)
def oval(p,c):d.ellipse(p,'#'+c)
ink='182c41'
cream='ffeed0'
red='c94433'
gold='ffc268'
# Ferry row 0: teak variants, glazing, pillar, sill, handrail, eaves, stair
# row 1: deck edges indexed by left/right/top bitmask
def atlas(name,rows):
 assert im.size==(256,32*rows)
 im.save(art/'tilesets'/(name+'.png'))
 s=f'''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="res://assets/art/tilesets/{name}.png" id="1"]

[sub_resource type="TileSetAtlasSource" id="Cells"]
texture = ExtResource("1")
texture_region_size = Vector2i(32, 32)
'''
 for y in range(rows):
  for x in range(8):
   a=im.crop((32*x,32*y,32*x+32,32*y+32)).getchannel('A')
   assert a.getbbox()
   if y==1 or y==0 and x<2:assert a.getextrema()==(255,255)
   s+=f'{x}:{y}/0 = 0\n'
 Path('assets/tilesets/'+name+'.tres').write_text(s+'\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("Cells")\n')
canvas(256,96)
for i in range(10):
 x=i%8*32;y=32 if i<8 else 0
 for j in range(4):
  t=y+j*8
  box(x,t,x+31,t+7,rng.choice(['b17750','b57a54','b87e58']))
  box(x,t,x+31,t,'daa06d');box(x,t+7,x+31,t+7,'874e3e')
  u=x+rng.randrange(4,16);line([u,t+4,u+11,t+4],'ab6846')
  if (j+i)%3==0:line([u,t,u,t+7],'834d3b')
 if i<8:
  for bit,u in [(1,x),(2,x+29)]:
   if i&bit:box(u,32,u+2,63,ink)
  if i&4:box(x,32,x+31,35,ink)
for x in [64,128]:
 for a,b,c in [(0,3,ink),(4,5,cream),(26,28,'728c93'),(29,31,ink)]:box(x,a,x+31,b,c)
 poly([x,25,x+14,6,x+21,6,x+7,25],'c0edff60')
for x,w,c in [(96,31,ink),(98,27,'819398'),(99,22,'dfd7bb'),(100,14,cream)]:box(x,0,x+w,31,c)
box(128,6,159,25,'ddd3b5');box(128,11,159,16,red)
for y in [6,17,28]:
 box(160,y,191,y+3,ink);box(160,y,191,y+1,cream if y>6 else gold)
box(160,6,163,31,ink);box(161,6,162,30,cream)
for y,t,c in [(0,31,ink),(2,22,'ebdbc0'),(4,7,cream),(11,18,red),(24,26,'617789')]:box(192,y,223,t,c)
for y in range(0,32,8):
 box(224,y,255,y+7,ink);box(224,y,255,y+3,'8597a0');box(224,y,255,y+1,cream)
# Row 2: upholstered seating, lifering, ventilated panel, stair side caps, rubber deck, threshold.
for x in [0,32]:
 box(x+2,64,x+29,94,ink)
 box(x+4,66,x+27,86,'2d637a');box(x+5,67,x+26,68,'6fb0b7')
 for j in range(8,27,5):box(x+j,70,x+j,82,'21475e')
 box(x+2,84,x+29,89,'468d99');box(x+3,84,x+28,85,'86bfbb')
 box(x+5,93,x+26,95,'302a36')
oval((64,64,95,95),ink);oval((66,66,93,93),red)
for j in [68,85]:
 for k in [68,85]:oval((j,k,j+6,k+6),cream)
oval((71,71,88,88),'872c2f');d.ellipse((73,73,86,86),fill=(0,0,0,0))
box(96,64,127,95,ink)
for t in range(66,95,4):box(98,t,125,t+1,'7893a1')
for x in (128,160):
 box(x,64,x+31,95,ink)
 box(x+2,64,x+29,95,'41677a')
 box(x+5,64,x+26,95,'7296a0')
 box(x+12,64,x+19,95,'8c4537')
 box(x+13,64,x+17,95,gold)
box(192,64,255,95,'374e5e')
for j in range(64,95,4):box(192,j,255,j,'526879')
box(224,92,255,95,gold)
atlas('huangpu_deck',3)
# Canal row 0: four open-water textures, horizontal quay, vertical coping, two reed clusters
# rows 1-2: stone/quay transitions, bitmask L R T B.
canvas(256,96)
for i in range(24):
 x=i%8*32;y=i//8*32
 if i in [6,7]:
  for j in range(14):
   u=x+rng.randrange(6,26);line([u,31,u+rng.randrange(-6,6),rng.randrange(2,26)],rng.choice(['395840','87ad50','c8cd69']),2)
  continue
 box(x,y,x+31,y+31,'397878')
 for k in range(13):
  u=x+rng.randrange(24);v=y+rng.randrange(32)
  line([u,v,u+rng.randrange(2,9),v],rng.choice(['468587','35716f','508e8b','306d70']))
 if i<4:continue
 for j in range(4):
  t=y+j*8
  for u,r in [(0,14),(15,31)] if j%2 else [(0,31)]:
   box(x+u,t,x+r,t+7,'424958');box(x+u,t,x+r-1,t+6,rng.choice(['737779','878685','706f72']))
   line([x+u,t,x+r-1,t],'bdb9a9')
 mask=i-8 if i>=8 else [8,2][i-4]
 for j,c in enumerate(['316965','254656','253646','495557','98978b','dad6bb']):
  for bit,u in [(1,x+j),(2,x+31-j)]:
   if mask&bit:line([u,y,u,y+31],c)
  for bit,v in [(4,y+j),(8,y+31-j)]:
   if mask&bit:line([x,v,x+31,v],c)
atlas('pingjiang_water',3)
canvas(166,40)
oval((7,21,158,39),'19334499')
for x in [1,147]:line([x,34,x+16,34],'a3ddd1')
for y,c in [(0,'241d29'),(2,'ac6333'),(4,'44262a')]:
 poly([y,2+y,27,10+y,137,10+y,165-y,2+y,155-y,23,132,35-y,30,35-y,9+y,24],c)
for y,c in [(13,gold),(15,'d48240'),(17,'7d422c'),(22,'b96230'),(27,'915030'),(29,'d99648')]:
 u=y-5;line([u,y-7,30,y,135,y,165-u,y-7],c,2)
for x in range(31,138,15):
 box(x,15,x+3,29,'412533');box(x,15,x,26,'eb9d52');box(x+1,18,x+2,19,gold)
for x in [14,144]:
 box(x,9,x+6,16,ink);box(x+1,9,x+5,14,red);box(x+2,10,x+3,13,gold)
im.save(props/'sampan.png')
canvas(24,12)
poly([0,1,7,4,13,0,16,2,21,3,23,6,21,9,15,10,11,11,8,8,6,8,0,11,2,6],'69393a')
poly([1,2,8,5,8,7,1,10,3,6],'ef8742')
oval((6,3,22,8),'ffe6bd');oval((9,3,13,7),'ec5228');oval((16,3,20,6),'fd7229')
line([11,3,14,1,15,2],gold);line([14,7,11,10,15,9],'ff9c41')
box(19,5,20,6,ink);box(19,5,19,5,cream)
im.save(props/'koi.png')
canvas(192,96)
for y in [32,54]:
 box(19,y,156,y+21,ink);box(21,y+2,155,y+20,cream)
 for x in range(25,151,11):
  box(x,y+4,x+8,y+14,'24415c');box(x+1,y+5,x+7,y+10,'5291a4')
  line([x+1,y+10,x+5,y+5],'9bd0cf')
 box(15,y-1,161,y+1,red);box(17,y+17,156,y+18,'efab51')
box(56,20,79,30,ink);box(57,24,78,28,red)
box(118,19,119,31,ink);poly([120,20,99,17,103,22,98,25,120,24],red)
box(127,26,149,31,ink);box(129,27,147,30,'78b4c3')
for x in range(4,187,9):box(x,65,x+1,74,ink)
line([4,65,185,65],cream)
poly([1,72,149,72,191,67,173,85,14,85],ink)
line([6,75,146,75,184,71],red,3)
for x in range(20,175,24):
 oval((x,70,x+9,80),'101e30');oval((x+3,73,x+6,77),'56617a')
for i in range(100):
 x=rng.randrange(178);y=rng.randrange(84,94)
 line([x,y,x+rng.randrange(2,14),y],rng.choice(['ebf5dd','85bbb9','bfd0c5']))
out=art/'cinematics/shanghai';out.mkdir(exist_ok=True)
im.save(out/'dongjin.png')

def layer(name,cells,offset=(0,0),resource='E2'):
 raw=b'\0\0'+b''.join(struct.pack('<hhhhhh',x,y,0,u,v,0) for x,y,u,v in cells)
 return f'''
[node name="{name}" type="TileMapLayer" parent="Environment"]
position = Vector2{offset}
tile_set = ExtResource("{resource}")
tile_map_data = PackedByteArray("{base64.b64encode(raw).decode()}")
'''
def marker(group,name,x,y):
 return f'''
[node name="{name}" type="Marker2D" parent="{group}"]
position = Vector2({x}, {y})
'''
def label(text,x,y):
 return f'''
[node name="Direction" type="Label" parent="Environment"]
offset_left = {x}
offset_top = {y}
theme_override_fonts/font = ExtResource("E3")
theme_override_font_sizes/font_size = 12
theme_override_colors/font_color = Color(1,0.94,0.79,1)
theme_override_colors/font_outline_color = Color(0.08,0.15,0.2,1)
theme_override_constants/outline_size = 4
text = "{text}"
'''
file=sh/'day_huangpu_ferry.tscn'
old=file.read_text()
prefix=(old.split('[node name="Deck')[0].rstrip()+'\n').replace('shanghai_waterfront_cells','huangpu_deck')
# River-level reference: https://commons.wikimedia.org/wiki/File:Pudong_Shanghai_November_2017_panorama.jpg
prefix=prefix.replace("jiangnan.png","dongjin_pudong.png").replace("0, 838, 1254, 412","0, 0, 1774, 887").replace("offset_bottom = 211.0","offset_bottom = 256.0")
npc=old[old.index('[node name="FERRY_CROSS"'):].split('[node name="ferry_cross"')[0]
for upper in [False,True]:
 s=prefix if upper else prefix.replace('day_huangpu_ferry','day_ferry_cabin')
 if not upper:
  s=''.join(l for l in s.splitlines(True) if 'residents.png' not in l and 'pudong_people.png' not in l)
 s+=layer('Deck' ,[(x,y,(x+y)%2,0) for y in range(6) for x in range(20)],(0,192))
 s+=layer('Rail',[(x,0,5,0) for x in range(20)],(0,160))
 start=1 if upper else 15
 if not upper:
  s+=layer('Saloon',[(x,y,6 if y<2 else 4 if y==5 else 3 if x%4==0 or x==19 else 2,0) for y in range(6) for x in range(20)])
  s+=label('DONGJIN   /   OBSERVATION DECK   ↑',414,28)
  s+=marker('Objectives','ferry_cabin',528,230)+marker('SpawnPoints','ferry_cabin',60,270)
 else:
  s+=label('↓   CABIN',62,119)+'\n'+npc+marker('SpawnPoints','ferry_cross',154,263)+marker('Exits','ferry_cross_ferry_cabin',80,226)
 s+=layer('Fittings',[(x,0,2,2) for x in ([7,13,18] if upper else [4,12])],(0,151))
 if not upper:
  s+=layer('Seats',[(x,y,x%2,2) for x in [1,2,3,6,7,8,10,11,12] for y in [0]],(0,171))
  s+=marker('SpawnPoints','ferry_cabin_ferry_cross',477,260)
 s+=layer('Stairway',[(start+x,y,4 if x==0 else 5 if x==4 else 7,2 if x in (0,4) else 0) for x in range(5) for y in range(2 if upper else 4)],(0,136 if upper else 72))
 direction=s[s.index('[node name="Direction"'):].split('\n\n')[0]
 s=s.replace(direction+'\n\n','')+'\n'+direction+'\n'
 (file if upper else sh/'day_ferry_cabin.tscn').write_text(s)
# Moving foreground on a saved river stage.
def river(name,sy,h,screen,script):
 return f'''[gd_scene format=3]
[ext_resource type="Texture2D" path="res://assets/art/backgrounds/jiangnan.png" id="E1"]
[ext_resource type="TileSet" path="res://assets/tilesets/pingjiang_water.tres" id="E2"]
[ext_resource type="Script" path="res://scripts/{script}.gd" id="Script"]
[ext_resource type="Texture2D" path="res://assets/art/cinematics/shanghai/dongjin.png" id="Boat"]
[ext_resource type="Texture2D" path="res://assets/art/props/willow.png" id="Tree"]

[node name="{name}" type="Node2D"]
texture_filter = 1
script = ExtResource("Script")

[node name="Environment" type="Node2D" parent="."]
show_behind_parent = true
'''+layer('Water',[(x,y,rng.randrange(4),0) for y in range(12) for x in range(-5,21)])+f'''
[node name="Skyline" type="Sprite2D" parent="Environment"]
texture = ExtResource("E1")
centered = false
scale = Vector2({screen/1254}, {screen/1254})
region_enabled = true
region_rect = Rect2(0, {sy}, 1254, {h})
'''
s='''[gd_scene format=3]

[ext_resource type="Texture2D" path="res://assets/art/backgrounds/dongjin_pudong.png" id="E1"]
[ext_resource type="Script" path="res://scripts/chapter_02_shanghai/river_crossing.gd" id="Script"]
[ext_resource type="Texture2D" path="res://assets/art/cinematics/shanghai/dongjin.png" id="Boat"]

[node name="Crossing" type="Node2D"]
texture_filter = 1
script = ExtResource("Script")

[node name="Environment" type="Node2D" parent="."]

[node name="Skyline" type="Sprite2D" parent="Environment"]
texture = ExtResource("E1")
centered = false
scale = Vector2(0.405863, 0.405863)
'''+marker('Environment','PanEnd',-80,0)
s+='''
[node name="Ferry" type="Sprite2D" parent="."]
position = Vector2(-96, 302)
texture = ExtResource("Boat")
'''+marker('.','Arrival',740,269)
(sh/'river_crossing.tscn').write_text(s)
s=river('CanalRide',183,129,740,'chapter_03_suzhou/canal_challenge')
for j in range(22):
 s+=f"""
[node name="Ripple{j}" type="Sprite2D" parent="Environment"]
position = Vector2({-10+rng.randrange(10)}, {76+j*3})
centered = false
scale = Vector2(0.6, 0.6)
modulate = Color(0.7, 0.95, 1, {(22-j)*0.026})
texture = ExtResource("E1")
region_enabled = true
region_rect = Rect2(0, {306-j*4}, 1254, 5)
"""
for i,x in enumerate([0,16]):
 s+=layer(['Left','Right'][i],[(u,v,(2-i) if u==x+(0 if i else 3) else 0,1) for u in range(x,x+4) for v in range(2)],(0,66))
 s+=layer('Quay'+str(i),[(u,v,((2-i) if u==x+(0 if i else 3) else 0)+(4 if v==0 else 0),1) for u in range(x,x+4) for v in range(9)],(0,130))
 s+=layer('Grass'+str(i),[(x+(0 if i else 3),v,6+v%2,0) for v in (0,2,5)],(0,129))
for x in [0,36,69,512,552,600]:
 s+=f'''
[node name="Willow{x}" type="Sprite2D" parent="Environment"]
position = Vector2({x}, -24)
centered = false
texture = ExtResource("Tree")
'''
(su/'canal_ride.tscn').write_text(s)
