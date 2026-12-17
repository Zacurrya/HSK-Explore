"""Raster landmarks for the fictionalised Wuhan layouts (see docs/WUHAN_GEOGRAPHY.md)."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

ROOT=Path(__file__).resolve().parents[1]/"assets/art/props"
g=Random(7104)
a=Image.new("RGBA",(544,96))
p=ImageDraw.Draw(a)

# 64 x 64 verge tree, only canopy spills outside the existing planter collision.
x=0
p.ellipse((x+6,47,x+56,63),fill="#354c496b")
p.rectangle((x+30,32,x+34,58),fill="#675f4a")
p.line((x+30,35,x+16,21),fill="#796f56",width=3)
p.polygon([(x+3,31),(x+10,17),(x+20,13),(x+27,6),(x+39,7),(x+52,15),
           (x+61,28),(x+58,41),(x+47,47),(x+11,45)],fill="#4f735c")
for i in range(64):
    xx=g.randint(9,53); yy=g.randint(12,40)
    if ((xx-33)/26)**2+((yy-28)/17)**2<1:
        p.rectangle((x+xx,yy,x+xx+g.randrange(1,5),yy+1),fill=g.choice(("#6b8d6c","#648566","#7d9b72","#587b5f")))
p.line((x+20,48,x+28,46),fill="#426154")

# Main heart, fountain, miniature dome, bandstand and cafe canopy.
for j in range(5):
    x=0+64*(j+1)
    p.ellipse((x+4,54,x+59,63),fill="#5b595870")
    p.rectangle((x+6,47,x+57,57),fill="#777972")
    p.rectangle((x+5,45,x+58,49),fill="#b7afa0")
    if j==0:
        p.polygon([(x+31,47),(x+8,26),(x+5,16),(x+10,7),(x+24,7),(x+31,13),
                   (x+39,7),(x+52,7),(x+59,15),(x+55,26)],fill="#ad555c",outline="#753e51",width=2)
        p.line((x+11,15,x+17,10,x+24,10),fill="#e1a18f",width=2)
        p.line((x+43,10,x+52,13),fill="#d38980",width=2)
    elif j==1:
        p.ellipse((x+7,36,x+56,55),fill="#809d91",outline="#d0c3aa",width=3)
        p.ellipse((x+14,40,x+50,51),fill="#6d9497")
        p.polygon([(x+31,20),(x+34,39),(x+27,42),(x+27,36)],fill="#b7d0c5")
        p.arc((x+19,31,x+45,45),200,340,fill="#cedecc")
        p.point((x+35,36),fill="#e4ddd0")
    elif j==2:
        p.ellipse((x+11,10,x+52,45),fill="#a77b6a",outline="#735d61",width=2)
        p.arc((x+18,10,x+47,45),167,370,fill="#d0a891",width=2)
        p.rectangle((x+12,31,x+51,48),fill="#d2c0a5")
        for off in (20,30,40): p.rectangle((x+off,33,x+off+4,46), fill="#778992")
        p.line((x+32,3,x+32,12),fill="#767567",width=2)
    elif j==3:
        p.rectangle((x+12,25,x+14,46),fill="#715f56")
        p.rectangle((x+49,25,x+51,46),fill="#715f56")
        p.polygon([(x+6,27),(x+31,10),(x+56,27)],fill="#8e746b",outline="#62554e",width=2)
        p.line((x+17,25,x+30,15,x+45,25),fill="#c3aa89",width=2)
        p.rectangle((x+20,39,x+43,46),fill="#ad9b83")
    else:
        p.rectangle((x+12,19,x+51,46),fill="#b8b6a9")
        p.rectangle((x+17,31,x+46,46),fill="#7b9695")
        p.rectangle((x+10,25,x+53,30),fill="#798e99")
        for off in (13,23,33,43,51): p.rectangle((x+off,25,x+off+3,30),fill="#c9d1c5")
        p.rectangle((x+19,18,x+44,22),fill="#8c946f")
# Warm red gate roofs for Snake Hill; stairs in the level remain independently walkable.
x=384
for left,right,top,bottom in [(384,479,19,42),(395,468,10,22)]:
    p.polygon([(left,top+6),(left+12,top),(right-12,top),(right,top+6),
               (right-3,bottom),(left+3,bottom)],fill="#607657",outline="#405249",width=2)
    for xx in range(left+7,right-3,5):
        p.line((xx,top+7,xx,bottom-3),fill="#81906c")
    p.line((left+3,bottom-2,right-3,bottom-2),fill="#b89c6f")
p.rectangle((x+10,44,x+84,75),fill="#b27359")
for xx in [x+14,x+79]: p.rectangle((xx,43,xx+5,77),fill="#754a41")
p.rectangle((x+31,53,x+65,77),fill="#5d5c4d")
p.rectangle((x+37,44,x+60,50),fill="#725642")
p.rectangle((x+4,76,x+92,80),fill="#b4a888")
p.rectangle((x+1,81,x+95,85),fill="#a09881")

# Wuluo Road forecourt: low stylised finless porpoise sculpture on stone plinth.
x=480
p.ellipse((x+2,46,x+61,61),fill="#737b7b")
p.ellipse((x+2,41,x+61,54),fill="#c3c6be")
p.polygon([(x+12,38),(x+17,27),(x+29,15),(x+39,11),(x+50,12),
           (x+56,18),(x+52,23),(x+41,26),(x+32,36),(x+27,42),
           (x+19,47),(x+14,43),(x+6,45)],fill="#779999",outline="#5b7a81")
p.line((x+20,27,x+33,16,x+47,14),fill="#c1ceba",width=2)
p.point((x+50,18),fill="#536c76")
a.save(ROOT/"wuhan_landmarks.png",optimize=True)

# Look westward from the Snake Hill overlook: compressed bridge and river.
w,h=640,64
b=Image.new("RGB",(w,h))
p=ImageDraw.Draw(b)
for y,c in [(0,"#8da4ad"),(9,"#9cb1b8"),(17,"#adbec0"),(24,"#c3c9bb"),
            (28,"#b9c5b4"),(35,"#879f9f"),(44,"#789594"),(51,"#6b8c91")]:
    p.rectangle((0,y,w-1,h-1),fill=c)
for x in range(0,w,14):
    y=g.randint(24,33)
    p.rectangle((x,y,x+g.randint(10,16),35),fill=g.choice(("#8caba2","#879da0","#96aba4")))
for x in range(640):
    if g.randrange(5)==0:
        y=g.randrange(37,62)
        p.line((x,y,min(639,x+g.randint(4,18)),y),fill=g.choice(("#8ea6a1","#789697","#6d9095")))
p.polygon([(0,41),(63,42),(71,47),(0,54)],fill="#789074")
p.polygon([(469,38),(604,31),(639,33),(639,43),(545,45)],fill="#7d987f")
p.line((26,43,567,40),fill="#576e72",width=3)
for x in range(34,568,23):
    p.line((x,40,x+12,34,x+23,40),fill="#667d7a")
for x in range(55,560,65):
    p.line((x,44,x,56),fill="#647b7e",width=3)
for x in [169,383,483]:
    p.line((x,53,x+19,53),fill="#b0af91",width=2)
    p.line((x-10,55,x+19,55),fill="#96aca8")
p.rectangle((0,57,639,63),fill="#6d5048")
for x in range(0,w,64):
    p.rectangle((x,1,x+3,63),fill="#714f44")
    p.line((x+4,2,x+4,56),fill="#ad8b6c")
p.line((0,55,639,55),fill="#b08c6d",width=2)
b.save(ROOT/"wuhan_tower_overlook.png",optimize=True)
