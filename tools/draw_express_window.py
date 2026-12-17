"""Bake the 4096×57 native Hongqiao–Suzhou dusk window strip.

Stylised route compression, not a view from a surveyed rail alignment.
Geographic context:
https://english.suzhou.gov.cn/szsenglish/szdlwz/202609/e3f0643b003f4eb189f454c2eeeba169.shtml
https://english.suzhou.gov.cn/szsenglish/szzrtj/202609/ce2c0543b75648ddb932aee7fe10ef26.shtml
"""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw


WIDTH, HEIGHT = 4096, 57
rng = Random(23817)
image = Image.new("RGB", (WIDTH, HEIGHT))
draw = ImageDraw.Draw(image)

# A narrow evening sky, with long clouds that cross pane boundaries.
for y, color in [(0, "#626f99"), (4, "#747c9e"), (9, "#8a89a5"),
                 (14, "#a299ad"), (18, "#b9a6b2"), (21, "#ceb3b8"),
                 (25, "#e2c0b8"), (29, "#e8c8b6")]:
    draw.rectangle((0, y, WIDTH - 1, 31), fill=color)
for x, y, w in [(8, 10, 168), (254, 16, 113), (591, 6, 201), (861, 19, 116),
                (1214, 11, 194), (1494, 6, 157), (1833, 15, 226),
                (2134, 10, 119), (2458, 16, 184), (2764, 7, 192),
                (3080, 11, 133), (3391, 16, 161), (3672, 11, 172), (3972, 21, 131)]:
    draw.polygon([(x, y+3), (x+w//5, y+2), (x+w//2, y), (x+w-15, y+1),
                  (x+w, y+3), (x+w//2, y+4)], fill="#a9a2b6")
    draw.line((x+7, y+4, x+w-16, y+4), fill="#c7aeb6")

# Distant low, flat floodplain horizon, with different densities along the route.
for x in range(-8, WIDTH, 8):
    urban = x < 1110 or x > 3220
    y = rng.randint(24, 28) if urban else rng.randint(28, 31)
    draw.rectangle((x, y, x+rng.randint(7, 13), 33),
                   fill=rng.choice(("#8c899a", "#9293a0", "#9b97a2", "#a5a1a7")))
draw.polygon([(0, 31), (378, 30), (612, 32), (950, 31), (1172, 33), (1640, 33),
              (1888, 31), (2404, 32), (2715, 30), (3075, 33), (3411, 31),
              (WIDTH-1, 32), (WIDTH-1, 57), (0, 57)], fill="#5d716e")
draw.rectangle((0, 39, WIDTH-1, 56), fill="#57685f")

def tower(x, top, w, base, main, shade):
    draw.rectangle((x, top, x+w, base), fill=main)
    draw.rectangle((x+w-4, top+1, x+w, base), fill=shade)
    draw.line((x+1, top, x+w-5, top), fill="#a99bae")
    for yy in range(top+3, base-1, 3):
        for xx in range(x+3, x+w-5, 4):
            if (yy+xx) % 7 not in (0, 1, 2):
                draw.point((xx, yy), fill="#c4a88e" if rng.random() < 0.27 else "#8d939a")

# Hongqiao outskirts: slab housing, station-area sheds, and service lanes.
for x in range(-12, 916, 39):
    top = rng.randint(14, 23) if x < 680 else rng.randint(21, 27)
    tower(x, top, rng.randint(13, 33), 35, rng.choice(("#797684", "#7d7788", "#887d88")), "#686878")
for x, w, top in [(26,73,31), (165,79,29), (316,68,32), (447,163,32), (680,112,35), (880,73,37)]:
    draw.rectangle((x, top+3, x+w, 45), fill="#56596a")
    draw.polygon([(x-5,top+4), (x+12,top), (x+w-5,top), (x+w+5,top+4)], fill="#858090")
    for dx in range(7,w-2,12):
        draw.rectangle((x+dx,top+7,x+dx+5,top+8),fill="#ad9a92")
draw.polygon([(0, 49), (110, 51), (343, 48), (547, 53), (746, 49),
              (969, 53), (1088, 52), (1070, 57), (0, 57)], fill="#555865")

# A mix of narrow fields, low canals and lanes on the inland delta section.
for x in range(944, 3344, 45):
    dx, w = rng.randint(5,25), rng.randint(22,53)
    top = rng.randint(34,43)
    color = rng.choice(("#6d7c64", "#77816a", "#748769", "#616e5e", "#83866a", "#737864"))
    draw.polygon([(x, top), (x+w, top), (x+w+dx, 57), (x-dx, 57)], fill=color)
    for row in range(top + 3, 57, 3):
        draw.line((x-dx*(row-top)//(57-top), row, x+w+dx*(row-top)//(57-top), row),
                  fill="#687758")

def canal(x, w, drift):
    points = [(x, 33), (x+w//3, 33), (x+w//2+drift//2, 42),
              (x+w+drift, 56), (x+drift-w//2, 56), (x+drift//2, 44)]
    draw.polygon(points, fill="#657c89", outline="#8b9182")
    for _ in range(w//3):
        yy = rng.randint(35, 56)
        offset = yy-33
        center = x + w//6 + drift*offset//23
        left = center-(w*offset//55+3)
        right = center+(w*offset//55+3)
        xx = rng.randrange(left, right)
        draw.line((xx,yy,min(xx+rng.randint(1,5),right),yy),
                  fill=rng.choice(("#82949a","#738d9a","#9c9c9a")))

for x, w, drift in [(1125,60,-31), (1431,135,45), (1945,70,-17), (2249,225,70),
                    (2676,87,-26), (3005,150,18), (3334,112,-61)]:
    canal(x,w,drift)

def house(x, base, w, wall, roof, gable):
    mid = x+w//2
    draw.rectangle((x+2, base-7, x+w-2, base), fill=wall)
    draw.polygon([(x-2, base-6), (mid-1, base-13), (x+w+2, base-6)], fill=roof)
    draw.line((x-2, base-6, x+w+2, base-6), fill="#464a55")
    draw.polygon([(mid, base-10), (mid+5, base-6), (mid, base-6)], fill=gable)
    draw.rectangle((x+5, base-4, x+6, base-2), fill="#645a60")
    if w > 13:
        draw.point((x+w-6, base-4), fill="#e3b98c")

for center in [1010, 1240, 1578, 1729, 2000, 2150, 2503, 2815, 3145, 3417, 3526]:
    for _ in range(rng.randint(3, 5)):
        width = rng.randint(11, 20)
        house(center, rng.randint(37, 43), width, rng.choice(("#c6b4a7", "#b6a6a0", "#d0b9a9")),
              rng.choice(("#5b5b68", "#685d69", "#706572")), "#a098a0")
        center += width+rng.randint(1, 4)
for left, right, y in [(1445, 1524, 42), (2272, 2402, 42), (3006, 3096, 42)]:
    # Broad, low crossings connect both canal banks, with shadowed spans.
    under = image.crop((left, y-7, right+1, y+3))
    span = right-left
    draw.polygon([(left,y), (left+10,y-3), (left+span//4,y-6),
                  (right-span//4,y-6), (right-10,y-3), (right,y),
                  (right,y+2), (left,y+2)], fill="#9d938a")
    draw.line((left+span//4,y-6,right-span//4,y-6), fill="#c6b3a1")
    for f in (0.25, 0.50, 0.75):
        center = int(span*f)
        opening = int(span*(0.10 if f == 0.50 else 0.07))
        for row, factor in enumerate((0.40, 0.73, 0.90, 1.00, 1.00)):
            width=max(1,int(opening*factor))
            lo, hi, yy = center-width, center+width, row+5
            image.paste(under.crop((lo,yy,hi,yy+1)),(left+lo,y-7+yy))

# Suzhou approaches blend traditional roofs into the built-up modern station.
for x, top, w in [(3191,25,24),(3384,21,17),(3440,20,24),(3481,22,28),
                  (3558,17,27),(3603,23,52),(3687,18,23),(3725,21,18)]:
    tower(x,top,w,37,"#797988","#626878")
for x in range(3524, 3725, 19):
    house(x,45,16,"#bab0a6","#62636d","#8c8791")
# Blunt modern station canopy and its amber-lit platform, not an exact façade.
draw.rectangle((3776,37,4095,57),fill="#5d5a66")
draw.rectangle((3780,45,4095,52),fill="#81796e")
draw.polygon([(3751,36),(3768,28),(4083,29),(4095,33),(4095,37)],fill="#8e8999")
draw.line((3751,36,4095,36),fill="#4b4c61",width=2)
for x in range(3787,4096,23):
    draw.rectangle((x,38,x+2,52),fill="#535365")
    draw.line((x+5,40,x+16,40),fill="#e3bd90")
draw.line((3762,53,4095,53),fill="#c3a684",width=1)
draw.line((3762,55,4095,55),fill="#444957",width=2)

# Foreground reeds/trackside details, broken up enough to avoid a strobe.
for x in range(-7,3730,10):
    if rng.random() < (0.36 if x < 930 else 0.58):
        for dx in range(rng.randint(2,6)):
            yy = rng.randint(51,55)
            draw.line((x+dx,56,x+dx,yy),fill=rng.choice(("#465954","#4e6155","#68765a")))
for x in [122,392,641,839,1046,1308,1743,2095,2443,2742,3080,3378,3662]:
    draw.line((x,21,x,56),fill="#535464",width=1)
    draw.line((x-3,23,x+7,23),fill="#535464",width=1)

root = Path(__file__).resolve().parents[1]
image.save(root / "assets/art/backgrounds/hongqiao_suzhou_rail_dusk.png", optimize=True)
