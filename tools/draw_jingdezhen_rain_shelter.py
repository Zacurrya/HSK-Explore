"""Reproducible 32px modular roadside rain shelter kit."""
from pathlib import Path
from PIL import Image, ImageDraw
ROOT=Path(__file__).resolve().parents[1]
out=ROOT/"assets/art/tilesets/jingdezhen_rain_shelter.png"
im=Image.new("RGBA",(512,384),(0,0,0,0)); d=ImageDraw.Draw(im)
ink="#302532"; asphalt="#51494b"; road="#65595a"; stone="#7b7770"; pale="#b4aaa0"; beam="#633d37"; red="#a44f3e"; roof="#273a50"; teal="#527878"; gold="#d6aa65"; wood="#82503b"; dark="#432f33"
def cell(x,y): return x*32,y*32,x*32+31,y*32+31
def tile(x,y,kind):
 b=cell(x,y)
 if kind=="asphalt":
  d.rectangle(b,fill=asphalt)
  for yy in range(y*32+4,y*32+32,8):
   for xx in range(x*32+3,x*32+32,11): d.point((xx+((yy//8)%2)*4,yy),fill="#756a69")
 elif kind=="paving":
  d.rectangle(b,fill="#82786f")
  d.line((b[0],b[1]+15,b[2],b[1]+15),fill="#685f5a")
  d.line((b[0]+15,b[1],b[0]+15,b[1]+15),fill="#685f5a")
  d.line((b[0]+7,b[1]+16,b[0]+7,b[3]),fill="#685f5a")
 elif kind=="gravel":
  d.rectangle(b,fill="#77736d")
  for xx,yy in [(4,6),(17,9),(25,4),(9,24),(22,19),(30,28)]: d.point((x*32+xx,y*32+yy),fill="#aea69a")
 elif kind=="water":
  d.rectangle(b,fill="#455e68")
  for yy in [7,20,28]: d.line((b[0]+3,b[1]+yy,b[2]-4,b[1]+yy),fill="#819ba0")
 elif kind=="roof":
  d.rectangle(b,fill=ink); d.rectangle((b[0]+1,b[1]+2,b[2]-1,b[1]+24),fill=roof)
  for yy in range(b[1]+6,b[1]+25,6): d.line((b[0]+2,yy,b[2]-2,yy),fill="#587182")
  d.rectangle((b[0],b[1]+25,b[2],b[1]+30),fill=red); d.line((b[0],b[1]+24,b[2],b[1]+24),fill=gold)
 elif kind=="wood":
  d.rectangle(b,fill="#604338")
  d.line((b[0],b[1]+5,b[2],b[1]+5),fill="#a06d4b")
  d.line((b[0],b[1]+21,b[2],b[1]+21),fill="#a06d4b")
 elif kind=="post":
  d.rectangle(b,fill="#68756d")
  d.rectangle((b[0]+11,b[1],b[0]+20,b[3]),fill=teal)
  d.line((b[0]+11,b[1],b[0]+11,b[3]),fill="#98aa91")
 elif kind=="screen":
  d.rectangle(b,fill=ink); d.rectangle((b[0]+2,b[1]+2,b[2]-2,b[3]-2),fill=beam)
  for yy in range(b[1]+5,b[3]-3,6): d.line((b[0]+3,yy,b[2]-3,yy),fill="#ad7950")
 elif kind=="puddle":
  d.ellipse((b[0]+2,b[1]+10,b[2]-2,b[3]-6),fill="#435a65")
  d.line((b[0]+9,b[1]+16,b[2]-9,b[1]+16),fill="#99b1b0")
 elif kind=="curb":
  d.rectangle(b,fill=stone); d.rectangle((b[0],b[1]+18,b[2],b[3]),fill="#b9ada0")
  d.line((b[0],b[1]+17,b[2],b[1]+17),fill=ink)
# 16x12 kit with modular floors, joins, roofing, drainage and fixtures.
kinds=[
["asphalt"]*8+["paving"]*4+["gravel"]*4,
["water","water","puddle","puddle","curb","curb","curb","curb","wood","wood","wood","wood","screen","screen","screen","screen"],
["roof"]*8+["post"]*4+["screen"]*4,
["roof"]*8+["post"]*4+["screen"]*4,
["wood"]*8+["paving"]*4+["gravel"]*4,
["curb"]*8+["water"]*4+["puddle"]*4,
["post"]*8+["screen"]*4+["wood"]*4,
["roof"]*8+["curb"]*4+["paving"]*4,
["asphalt"]*8+["wood"]*4+["gravel"]*4,
["water"]*8+["puddle"]*4+["curb"]*4,
["screen"]*8+["post"]*4+["wood"]*4,
["paving"]*8+["gravel"]*4+["asphalt"]*4]
for y,row in enumerate(kinds):
 for x,k in enumerate(row): tile(x,y,k)
im.save(out)
# Independent prop atlas: 8x5 cells. Shelter fascia, truck, parked mopeds, water urn/bench.
props=Image.new("RGBA",(256,160),(0,0,0,0)); p=ImageDraw.Draw(props)
# Truck, 4x2 tiles
p.rectangle((5,20,121,70),fill=ink); p.rectangle((8,23,91,64),fill="#b9b6a6");p.rectangle((94,31,119,64),fill="#9d5542")
p.rectangle((99,35,113,48),fill="#8ab0b3"); p.rectangle((16,29,80,58),fill="#e2d9c4")
p.line((17,32,79,32),fill="#84695a",width=2); p.rectangle((11,62,116,70),fill="#533a37")
for x in [29,91]: p.ellipse((x,61,x+18,79),fill=ink);p.ellipse((x+5,66,x+13,74),fill="#b6aaa0")
p.rectangle((5,19,121,24),fill="#dfb969");p.rectangle((15,36,82,40),fill="#d2b878")
# two mopeds 2x2 each
for ox in [128,192]:
 p.line((ox+9,116,ox+25,116),fill=ink,width=3);p.ellipse((ox+7,111,ox+15,119),fill=ink);p.ellipse((ox+25,111,ox+33,119),fill=ink)
 p.line((ox+14,112,ox+20,105,ox+27,111),fill="#6eb2a8",width=4);p.line((ox+18,104,ox+24,100),fill=ink,width=2)
 p.ellipse((ox+15,96,ox+22,104),fill="#efd3a3");p.line((ox+18,103,ox+19,110),fill="#28374a",width=4)
# Rain-shelter sign board and bench
p.rectangle((8,88,120,105),fill=ink);p.rectangle((11,91,117,102),fill=beam);p.rectangle((16,94,111,98),fill="#d7b37a")
p.rectangle((16,137,105,143),fill=wood);p.rectangle((21,144,26,156),fill=ink);p.rectangle((94,144,99,156),fill=ink)
props.save(ROOT/"assets/art/props/jingdezhen/rain_shelter_props.png")
