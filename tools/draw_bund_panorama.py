"""Draw the native-resolution Bund gameplay horizon; x runs north to south."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

WIDTH, HEIGHT, BANK = 1920, 211, 151
rng = Random(3171)
image = Image.new("RGB", (WIDTH, HEIGHT), "#bdcbd1")
draw = ImageDraw.Draw(image)

# A continuous banded haze gradient, one far bank and no repeated sections.
for y, color in [(0,"#8faabd"),(17,"#9db6c4"),(38,"#a7bbc7"),(62,"#b3c3cb"),
                 (83,"#becad0"),(104,"#c8d0d0"),(126,"#cfd5cf")]:
    draw.rectangle((0,y,WIDTH-1,BANK),fill=color)
for x,y,w in [(38,40,228),(389,23,178),(940,36,224),(1536,22,245),(1765,58,112)]:
    for dx,dy,span in [(0,6,w),(27,2,w-74),(59,0,w//2)]:
        draw.rectangle((x+dx,y+dy,x+dx+span,y+dy+2),fill="#ccd7d7")

def slab(x, top, w, base, front, side, glazing, window=True):
    draw.rectangle((x,top,x+w,base),fill=front)
    draw.rectangle((x+w-6,top+2,x+w,base),fill=side)
    draw.line((x,top,x+w-1,top),fill=glazing)
    if window:
        for yy in range(top+6,base-1,6):
            for xx in range(x+4,x+w-8,7):
                if (xx+yy)%11 < 8:
                    draw.line((xx,yy,xx+2,yy),fill=glazing)

# Lower North Bund/river park opposite the northern end; the financial
# district rises only once, beyond the Pearl Tower and the riverside park.
for x in range(-12,WIDTH,31):
    central = 650 < x < 1390
    top = rng.randint(99,124) if central else rng.randint(114,137)
    slab(x,top,rng.randint(25,41),150,"#889da3","#788e99","#a8b8b8")
for x,top,w in [(280,109,49),(348,91,37),(545,98,67),(604,114,39),
                (725,86,36),(806,96,54),(989,83,39),(1180,85,33),(1301,79,37),
                (1480,100,61),(1550,103,33),(1636,108,54),(1740,102,47)]:
    slab(x,top,w,149,"#778f9c","#657f90","#a6b9ba")

# Oriental Pearl: antenna, two main spheres and splayed tripod.
pearl=656
draw.line((pearl,37,pearl,12),fill="#506779",width=2)
draw.rectangle((pearl-2,29,pearl+2,149),fill="#576d7b")
for dx in (-16,16):
    draw.line((pearl+dx,148,pearl+(5 if dx>0 else -5),94),fill="#657c87",width=4)
for yc, radius in [(45,8),(72,12),(105,18)]:
    draw.ellipse((pearl-radius,yc-radius//2,pearl+radius,yc+radius//2),fill="#976775",outline="#5e5d71")
    draw.line((pearl-radius+4,yc-2,pearl+radius-4,yc-2),fill="#c7989a",width=2)

# Jin Mao's stepped crown, SWFC's open trapezoid, and Shanghai Tower's twist.
jm=1040
for y,w in [(54,9),(60,16),(67,22),(74,30),(82,37),(91,46)]:
    slab(jm-w//2,y,w,150,"#647d8f","#536f82","#aebabc")
draw.line((jm,45,jm,55),fill="#4b6377",width=1)
xf=1118
draw.polygon([(xf-30,146),(xf-23,42),(xf+23,42),(xf+27,146)],fill="#607e97")
draw.polygon([(xf-19,52),(xf+19,52),(xf+13,63),(xf-13,63)],fill="#a7bbc7")
for y in range(67,145,6):
    draw.line((xf-19,y,xf+20,y),fill="#86a0ad")
tx=1208
for y in range(22,149):
    t=(y-22)/126
    left=tx+round(16*(1-t)**2)-round(29*t)
    right=tx+18+round(16*t)
    draw.line((left,y,right,y),fill="#758f9f" if y%5 else "#9daeb5")
    draw.point((right-2,y),fill="#546e82")
draw.line((1223,22,1226,22),fill="#c5cfce",width=2)
for x in range(6,WIDTH,18):
    if rng.random()<.75:
        yy=rng.randint(143,148)
        draw.ellipse((x,yy-4,x+rng.randint(6,15),152),fill=rng.choice(["#657d78","#7b9085","#8a9a8c"]))
draw.rectangle((0,151,WIDTH-1,153),fill="#a3a69c")
for y,color in [(154,"#8dabae"),(163,"#86a4ab"),(177,"#7e9ba6"),(190,"#74939e"),(201,"#6e8e99")]:
    draw.rectangle((0,y,WIDTH-1,HEIGHT-1),fill=color)
for _ in range(510):
    x=rng.randrange(WIDTH)
    y=rng.randrange(155,HEIGHT)
    draw.line((x,y,min(WIDTH-1,x+rng.randrange(3,43)),y),fill=rng.choice(["#87a5ae","#96b0b4","#7898a3","#7794a1"]))
for x,y,w in [(258,178,43),(1476,163,27)]:
    draw.polygon([(x,y),(x+w,y),(x+w-6,y+4),(x+5,y+4)],fill="#526b7a")
    draw.rectangle((x+8,y-4,x+w-10,y-1),fill="#d7d0b7")
    draw.line((x-26,y+4,x+4,y+4),fill="#b6c8c2")

root = Path(__file__).resolve().parents[1]
image.save(root/"assets/art/backgrounds/bund_huangpu_panorama.png", optimize=True)
