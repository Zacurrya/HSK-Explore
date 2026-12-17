"""Original depth cues for the playable Optics Valley bridge and Dream Plaza gallery."""
from pathlib import Path
from PIL import Image, ImageDraw
import random
from math import cos, sin, tau

root=Path(__file__).resolve().parents[1]/"assets/art/props"
rng=random.Random(2624)
im=Image.new("RGBA",(640,160))
d=ImageDraw.Draw(im)
d.rectangle((0,0,639,159),fill="#8a9c9f")
for y in range(160):
    d.line((0,y,639,y),fill=(140+y//8,156-y//5,160-y//5))
for x in range(0,640,92):
    off=rng.randrange(12,45)
    wide=rng.randrange(48,72)
    d.polygon(((x,-3+off),(x+wide,-9+off),(x+wide+26,12+off),(x+21,22+off)),fill=rng.choice(["#bc8a6c","#a98470","#978b77"]))
    d.polygon(((x+21,22+off),(x+wide+26,12+off),(x+wide+26,80+off),(x+21,95+off)),fill="#b2a28d")
    d.polygon(((x,-3+off),(x+21,22+off),(x+21,95+off),(x,68+off)),fill="#756a63")
    for j in range(3):
        yy=off+30+j*18
        d.line((x+22,yy,x+wide+25,yy-10),fill="#857e70",width=2)
        for k in range(4):
            xx=x+27+11*k
            dy=k*2
            d.rectangle((xx,yy+3-dy,xx+5,yy+10-dy),fill="#596e73")
    for n in range(21):
        j=rng.randrange(0,wide)
        yy=off+rng.randrange(0,15)
        d.line((x+j+11,yy,x+j+18,yy),fill=rng.choice(["#a77560","#c59573","#956e5e"]))
for y in [124,137,153]:
    d.line((0,y,639,y-46),fill="#878b82",width=2)
for j in range(49):
    x=rng.randrange(640);y=int(148-x*.075)+rng.randrange(-5,13)
    d.ellipse((x,y,x+5,y+3),fill=rng.choice(["#7b856e","#a09885","#6b7b71","#9c796d"]))
im.save(root/"optics_span_lower_street.png",optimize=True)

im=Image.new("RGBA",(192,320))
d=ImageDraw.Draw(im)
d.rounded_rectangle((1,1,190,318),radius=48,fill="#7b8584",outline="#b7ad98",width=4)
d.rounded_rectangle((8,9,183,310),radius=43,fill="#a4a59b",outline="#5f6a6b",width=6)
d.rounded_rectangle((19,21,172,302),radius=35,fill="#b3b3a7",outline="#d0c8b3",width=3)
for y in range(40,289,8):
    x=25+max(0,31-(y-20),31-(302-y))
    d.line((x,y,192-x,y),fill="#9e9e92")
    for xx in range(x+((y//8)%2)*8,192-x,16):
        d.line((xx,y,xx,y+7),fill="#aaaa9d")
for z in [(31,132,160,203),(50,144,141,191),(66,153,126,182)]:
    d.ellipse(z,fill="#85978f",outline="#cbc3aa",width=2)
    d.ellipse((z[0]+4,z[1]+4,z[2]-4,z[3]-4),fill="#a0b0a5",outline="#819188",width=1)
for i in range(16):
    aa=tau*i/16
    x=96+int(cos(aa)*75);y=160+int(sin(aa)*113)
    d.rectangle((x-2,y-2,x+2,y+2),fill="#d4c9ad",outline="#887f6f")
im.save(root/"dream_atrium_below.png",optimize=True)
