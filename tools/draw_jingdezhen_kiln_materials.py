"""Original, seam-safe pixel materials for the Jingdezhen exhibit."""
from pathlib import Path
from PIL import Image,ImageDraw
import random

p=Path(__file__).resolve().parents[1]/"assets/art/props/jingdezhen"
p.mkdir(parents=True,exist_ok=True)
rng=random.Random(1369)
im=Image.new("RGB",(96,96),"#605048")
d=ImageDraw.Draw(im)
clay=["#aa745c","#9a6553","#ac775e","#b18065","#916759","#9c7160","#b67b60","#8c6050"]
for row in range(8):
    y=row*12
    for col in range(-1,7):
        x=col*16+(8 if row%2 else 0)
        c=clay[(col+row*3)%len(clay)]
        # Repeat the wrap brick with the same palette and grain on both atlas edges.
        if col==-1 and row%2:c=clay[(5+row*3)%len(clay)]
        d.rectangle((x+1,y+1,x+15,y+10),fill=c)
        d.line((x+1,y+1,x+15,y+1),fill="#bf8d6e")
        d.line((x+2,y+10,x+15,y+10),fill="#80594c")
for _ in range(322):
    x,y=(rng.randrange(96),rng.randrange(96))
    if y%12 in (0,11):continue
    d.point((x,y),fill=rng.choice(["#ae7a64","#885f53","#b38164","#a06e59"]))
im.save(p/"clinker_kiln_brick.png",optimize=True)

# Low discovery-yard backdrop, kept behind the fixed boundary and modelled shed.
bg=Image.new("RGB",(512,59))
d=ImageDraw.Draw(bg)
for y in range(59):
    d.line((0,y,511,y),fill=(133+y,155+y//2,156+y//3))
for x,y in ((0,18),(91,11),(222,23),(391,13),(480,21)):
    for j in range(7):
        xx=x+j*8+rng.randrange(-4,4); yy=y+rng.randrange(-3,4)
        d.line((xx,yy,xx+15,yy),fill="#dfd3b3",width=2)
d.polygon([(0,41),(63,31),(153,42),(241,28),(314,34),(392,27),(447,31),(511,37),(511,59),(0,59)],fill="#85978a")
d.polygon([(0,50),(107,38),(153,41),(198,49),(341,40),(427,43),(511,35),(511,59),(0,59)],fill="#637d71")
for x in range(0,512,4):
    y=45+rng.randrange(-3,12)
    d.ellipse((x,y,x+7,y+5),fill=rng.choice(["#5e7563","#65795f","#7d8b6c","#5a7569"]))
bg.resize((1024,118),Image.Resampling.NEAREST).save(p/"kiln_yard_ridge.png",optimize=True)
