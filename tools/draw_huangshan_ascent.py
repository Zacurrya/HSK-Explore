"""Build original Huangshan pixel art for the editor, without input images.
Supply --replace only for intentional repainting after reviewing local edits.
"""
import json
import math
from pathlib import Path
from random import Random
import sys
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'assets/art'
PREFIX = ART / 'tilesets/huangshan_ascent'
CELLS = {}
rng = Random(52793)
ink, dark, dim, bronze, wood, honey, warm, pale = (
    '#242032', '#392a36', '#583336', '#774238', '#a95d3b', '#d79354', '#f3be76', '#ffdf9c')
night, shale, lead, blue, cool, frost = (
    '#202437', '#303a4e', '#48576a', '#657785', '#94a4a7', '#c8d2c4')
jade = ['#183539','#1a4941','#306449','#588149','#99aa51','#d2c765']
dry = ['#27373b','#3b4844','#536247','#8f954c','#ccaa52','#f5c56b']
sunset = ['#3a3442','#623845','#914338','#c45a3c','#ee893e','#f9bc55']
white, linen = '#fff2d3', '#ddd1b0'
teal, river, mint = '#245158', '#417e79', '#89b09b'
red, fire, plum = '#a72f31', '#eb6639', '#732136'

def save(path, content):
    if not path.exists() or '--replace' in sys.argv:
        if isinstance(content, Image.Image):
            content.save(path)
        else:
            path.write_text(content, encoding='utf-8')

def canvas(key, cols=1, rows=1):
    global d
    CELLS[key] = Image.new('RGBA', (cols * 32, rows * 32))
    d = ImageDraw.Draw(CELLS[key])

def rect(x, y, w, h, c):
    d.rectangle((x, y, x+w-1, y+h-1), c)

def poly(points, color):
    d.polygon(points, color)

def line(points, color, thickness=1):
    d.line(points, color, thickness)

def oval(x, y, w, h, color):
    d.ellipse((x, y, x+w-1, y+h-1), color)

def box(x, y, w, h, fill, outline=ink, top=None):
    rect(x, y, w, h, outline)
    rect(x+1, y+1, w-2, h-2, fill)
    if top:
        rect(x+1,y+1,w-2,1,top)

def speckle(x, y, w, h, colors, n, length=4):
    for _ in range(n):
        rect(x+rng.randrange(w), y+rng.randrange(h), rng.randint(1,length), 1, rng.choice(colors))

def masonry(name, pal, w, h):
    # Tile seams are course joints with half-width offsets on alternating rows.
    canvas(name)
    rect(0,0,32,32,pal[0])
    for y in range(0,32,h):
        for x in range(-w//2 if (y//h)%2 else 0,32,w):
            c = rng.choice(pal[2:])
            rect(x,y,w-1,h-1,c)
            rect(x+1,y,w-3,1,pal[1])
            rect(x,y+1,1,h-3,pal[1])
            speckle(x+2,y+1,w-7,h-3,pal[1:],3)

def sprig(x, y, p, n=28, w=11, h=7):
    for k in range(n):
        u, v = rng.randint(-w,w), rng.randint(-h,h)
        i = min(4,max(0,int((h-v)*2.2/h)+rng.randrange(-2,1)))
        rect(x+u-2,y+v,5,2,p[i])
        rect(x+u-1,y+v-1,3,1,p[i+1])
        if k % 2 == 0:
            rect(x+u+1,y+v-2,1,2,p[i+1])

# Six different ground materials plus weathered granite, pine scrub, steps and edge modules.
for i in range(4):
    masonry('flag'+str(i), ['#79746d','#b6a690','#a69580','#9e927f','#a69a88'],32,16)
    masonry('summit'+str(i), ['#706672','#beb09c','#a0938e','#9a908b','#a99b92'],32,16)
    masonry('deck'+str(i), ['#61383a','#ba7953','#99543b','#9e5b40','#a06545'],32,8)
    masonry('board'+str(i), ['#4a343a','#a3694e','#85513f','#82493f','#84533f'],32,8)
    masonry('clinic'+str(i), ['#879898','#cbd9c8','#b5c9c1','#b5c6bd','#b8c9bf'],16,16)
    masonry('hall'+str(i), ['#5a7275','#94aba4','#7f9592','#7d9691','#7e9a96'],32,16)
    canvas('earth'+str(i))
    rect(0,0,32,32,'#ad8f67')
    speckle(0,0,32,32,['#9d805b','#c4a373','#b99b6d'],35,3)
    for _ in range(6):
        x,y = rng.randint(0,28),rng.randint(0,29)
        rect(x,y+1,4,2,'#957858')
        rect(x+1,y,3,2,'#cfb281')
    canvas('scrub'+str(i))
    rect(0,0,32,32,jade[0])
    for y in (3,12,21,30):
        for x in (1,12,24):
            sprig(x,y,jade,15,7,5)
    canvas('crag'+str(i))
    rect(0,0,32,32,shale)
    for x in range(-6,38,6):
        y = rng.randint(-4,5)
        poly([(x,y-7),(x+5,y-10),(x+4,y+13),(x-3,y+27)],rng.choice([lead,blue,'#576173']))
        line([(x+1,y-10),(x+2,y+8),(x-1,y+18)],'#81858a')
        line([(x+4,y+12),(x-2,y+24),(x-4,y+39)],night)
    speckle(0,0,32,32,[blue,lead,shale],30,3)

for i in range(3):
    for j,kind in enumerate(('top','flight','end')):
        canvas(f'step{kind}{i}')
        rect(0,0,32,32,lead)
        for y in range(0,32,8):
            rect(0,y,32,1,'#e7c698')
            rect(0,y+1,32,4,'#ab9b84')
            rect(0,y+5,32,1,'#84766d')
            rect(0,y+6,32,1,'#665762')
            speckle(1,y+2,26,2,['#c5b699','#9a8b7b'],4)
            x = (y + 13*j) % 29
            rect(x,y+1,1,5,'#84766d')
        if i != 1:
            x = 0 if i == 0 else 26
            rect(x,0,6,32,shale)
            rect(x+1,0,4,32,blue)
            rect(x+1,0,2,32,cool)
            for y in (1,17):
                rect(x,y,6,1,lead)
            if j != 1:
                y = 0 if not j else 22
                box(x,y,6,10,lead,shale,cool)
                rect(x+1,y+2,3,2,linen)

for mask in range(1,16):
    canvas('edge'+str(mask))
    for i,c in enumerate((shale,lead,'#c3b094')):
        if mask&1: rect(0,i,32,1,c)
        if mask&2: rect(31-i,0,1,32,c)
        if mask&4: rect(0,31-i,32,1,c)
        if mask&8: rect(i,0,1,32,c)
for i in range(4):
    canvas('join'+str(i))
    x,y=(29 if i&1 else 0),(29 if i&2 else 0)
    rect(x,y,3,3,'#c3b094')
    rect(x+(i&1),y+(i//2),2,2,lead)

# Continuous handrail ends, stepped timbers and glazed wall sections.
for k in ('left','mid','right'):
    canvas('rail'+k)
    a = 3 if k=='left' else 0
    b = 29 if k=='right' else 32
    for y in (14,22):
        rect(a,y,b-a,4,night)
        rect(a,y+1,b-a,2,bronze)
        rect(a,y,b-a,1,honey)
    for x in ([2,25] if k=='right' else [2]):
        box(x,8,6,24,bronze,night,honey)
        rect(x+1,11,1,15,wood)
        box(x-1,6,8,5,lead,shale,linen)
        rect(x,8,6,1,cool)
        rect(x-1,28,8,4,shale)
        rect(x,28,6,1,blue)
    canvas('roof'+k,1,2)
    sign = -1 if k=='left' else 1 if k=='right' else 0
    for x in range(32):
        bend = int(11*((x if sign==1 else 31-x)/32)**2) if sign else 0
        y = 34-bend
        rect(x,y,1,29,night)
        rect(x,y+3,1,17,shale)
        rect(x,y,1,2,blue)
        if x%5==0:
            rect(x,y+2,1,18,night)
            rect(x,y+20,1,3,blue)
        if x%5==1:
            rect(x,y+4,1,14,lead)
        rect(x,y+20,1,1,cool)
        rect(x,y+24,1,3,dim)
        rect(x,y+24,1,1,honey)
for k in ('wall','screen','aid','gate','door','plaster'):
    canvas(k,1,2)
    is_aid = k in ('aid','door','plaster')
    rect(0,0,32,64,mint if is_aid else bronze)
    rect(0,9,32,45,'#dfdebf' if is_aid else '#d8b587')
    rect(0,10,32,5,'#b0bfa9' if is_aid else '#9f795e')
    rect(0,54,32,9,teal if is_aid else dim)
    rect(0,61,32,2,shale)
    if k in ('screen','aid'):
        box(1,17,30,30,teal if is_aid else dim,ink,honey)
        for x in (4,13,22):
            for y in (20,31):
                box(x,y,7,11, '#96d2cd' if is_aid else warm, river if is_aid else bronze, white)
                rect(x+1,y+1,1,7,mint if is_aid else honey)
        rect(0,47,32,3,blue if is_aid else wood)
    elif k in ('gate','door'):
        box(0,6,32,58,night)
        rect(3,52,26,12,blue if is_aid else bronze)
        rect(3,56,26,3,cool if is_aid else honey)
        for x in (0,28):
            box(x,5,4,56,teal if is_aid else wood)
        for x in (3,16):
            box(x,7,13,19,river if is_aid else red,teal if is_aid else plum)
            rect(x+2,22,9,1,warm)
    else:
        for x in (0,28):
            box(x,4,4,59,teal if is_aid else wood)
    rect(0,0,32,6,teal if is_aid else dark)
    rect(0,4,32,1,mint if is_aid else honey)

canvas('divider')
rect(0,0,32,32,teal)
rect(3,0,26,32,mint)
rect(7,0,17,32,'#b0c3b1')
rect(6,0,1,32,'#d3dfc5')
rect(3,0,26,1,river)
canvas('aidcross')
box(2,1,28,30,white,teal,mint)
rect(12,5,8,20,river)
rect(6,11,20,8,river)
canvas('lantern',1,2)
rect(15,6,2,24,ink)
rect(15,47,2,11,plum)
rect(13,56,6,7,red)
rect(15,57,1,6,fire)
oval(4,22,24,29,ink)
oval(5,23,22,27,plum)
oval(7,23,18,24,red)
oval(10,23,12,24,fire)
rect(11,28,2,11,honey)
for y in (21,46):
    box(9,y,14,5,bronze,dark,warm)
    rect(11,y+2,10,1,honey)
canvas('sign')
box(1,4,30,28,dim,night,honey)
box(4,7,24,22,jade[1],bronze)
line([(8,24),(18,20),(12,16),(23,11)],warm,2)
oval(20,10,5,5,fire)
canvas('brass')
for y in (8,16):
    line([(6,y),(16,y+7),(26,y)],dark,5)
    line([(6,y-1),(16,y+6),(26,y-1)],warm,3)

def boulder(x, y, w, h):
    # Folded granite spalls. Bottom midpoint is the root, not image centre.
    left, right, top = x-w//2, x+w//2, y-h
    outline = [(left,y-4),(left+1,top+h//3),(x-w//5,top+1),
               (x+w//5,top),(right-1,top+h//3),(right,y-2),(x+3,y)]
    poly(outline,night)
    poly([(left+2,y-5),(left+3,top+h//3),(x-w//5,top+3),
          (x+w//5,top+1),(right-2,top+h//3),(right-1,y-3),(x,y-1)],lead)
    poly([(left+2,y-7),(left+3,top+h//3),(x-w//5,top+3),
          (x+w//5,top+1),(x+2,top+h//3),(x-w//6,y-5)],blue)
    poly([(left+3,top+h//3),(x-w//5,top+2),(x+w//5,top+1),
          (x+2,top+h//3),(x-w//5,top+h//4)],cool)
    line([(x-w//5,top+2),(x+w//5,top+1)],linen)
    for _ in range(w//5):
        u,v=x+rng.randint(-w//3,w//3),y-rng.randint(2,h//2)
        line([(u,v),(u+2,v-rng.randint(2,h//3))],rng.choice([lead,shale,blue]))
    if w>23:
        sprig(x-w//3,y-5,jade,15,5,3)

def crown(x,y,w,h,palette):
    # Layered fans. Flat bottoms and small needles contrast with the crags.
    for k in range(3):
        oval(x-w+k*2, y-h-k*3, w*2-k*4, h*2, palette[k])
    for _ in range(w*3):
        dx = rng.randint(-w,w)
        half = int(h*math.sqrt(max(0,1-(dx/w)**2)))
        v = rng.randint(-half,half)
        level = min(4,max(0, int(2.3-2*v/h-dx/w+rng.uniform(-1,1))))
        u = x+dx
        z = y+v-5
        rect(u-2,z,6,2,palette[level])
        rect(u,z-1,3,2,palette[min(level+1,5)])
        if level>2:
            line([(u,z),(u-2,z-3)],palette[level])
            rect(u+2,z-2,1,3,palette[level+1])

def tree(key,cols,rows,trunk,arms,fans,p=jade):
    canvas(key,cols,rows)
    x,y = trunk[0]
    boulder(x,y+5, min(65,cols*16),22)
    for pts,thick in [(trunk,8 if cols<5 else 13)]+[(a,4 if cols<5 else 6) for a in arms]:
        for off,t,c in [(0,thick+3,night),(0,thick,dark),(-1,max(1,thick//2),bronze),(-2,1,honey)]:
            line([(u+off,v) for u,v in pts],c,t)
        for u,v in pts[:-1]:
            rect(u-1,v,2,2,wood)
    for off in (-18,-9,13,24):
        line([(x,y-12),(x+off//2,y-6),(x+off,y+1)],night,4)
        line([(x-1,y-12),(x+off//2,y-7),(x+off,y)],wood,2)
    for fan in fans:
        crown(*fan,p)
    sprig(x-13,y-1,p,18,6,3)

tree('crooked',4,4,[(66,118),(52,98),(63,77),(45,53),(60,32)],
     [[(58,88),(78,72),(105,71)],[(60,76),(40,71),(23,58)],
      [(46,54),(70,50),(93,39)],[(47,53),(39,38),(28,36)]],
     [(96,66,24,9),(27,60,23,10),(88,42,25,10),(33,33,21,9),(62,24,29,11)])
tree('slant',4,4,[(75,119),(66,96),(69,80),(37,60),(39,38)],
     [[(66,83),(96,74),(101,60)],[(56,73),(28,78),(21,68)],
      [(38,54),(61,48),(73,33)],[(37,57),(13,51)]],
     [(93,62,27,10),(25,70,18,8),(69,37,22,9),(25,50,18,8),(39,22,28,9)],dry)
tree('bent_pine',7,5,[(143,145),(122,124),(131,105),(112,83),(121,65),(104,32)],
     [[(131,112),(149,101),(169,104),(178,88)],[(129,110),(95,93),(54,104),(28,91)],
      [(116,80),(145,59),(185,56)],[(114,82),(90,70),(75,77),(52,64)],
      [(106,44),(80,36),(54,49)],[(119,67),(133,31),(156,23)]],
     [(174,88,34,12),(23,89,18,8),(54,95,31,10),(88,86,18,7),(178,53,35,10),
      (145,57,18,7),(58,65,28,9),(49,44,21,8),(146,28,32,11),(100,26,32,12)])
for k in range(3):
    canvas('outcrop'+str(k),3,3)
    boulder(45,90,53,82-15*k)
    boulder(70,92,40,45+10*k)
    boulder(23,94,36,37)
    sprig(20,74,jade,30,13,6)
    sprig(41,85,dry,36,13,6)
    sprig(63,84,jade,27,14,7)
    canvas('bed'+str(k))
    for x in (8,16,24):
        boulder(x,30,14,18)
    sprig(15,19,jade,36,11,7)
    sprig(10,22,jade if not k else sunset,13,7,4)
    if k==2:
        for x,y in [(6,20),(18,13),(22,18),(14,18),(9,12)]:
            rect(x,y,4,4,fire)
            rect(x+1,y+1,2,2,warm)
    canvas('ledge'+str(k),2,2)
    boulder(24,62,39,52)
    boulder(46,61,28,28+11*k)
    sprig(25,47,jade,50,19,9)
    sprig(50,52,dry,22,9,5)
    if k==1:
        sprig(14,33,sunset,25,9,5)
    canvas('border'+str(k))
    for x in [3,11,21,29]:
        sprig(x,28,jade,12,7,4)

def bottle(x,y,c):
    box(x,y-10,6,11,c,night,linen)
    rect(x+1,y-13,4,3,shale)
    rect(x+1,y-5,4,3,white)

for key in ('bench','rack','pot','table','supply','aidbed','meds'):
    is_aid = key in ('supply','aidbed','meds')
    canvas(key,1,2)
    outline, darkwood, mid, top = (night,teal,river,mint) if is_aid else (ink,dim,wood,honey)
    for x in (3,25):
        box(x,47,5,16,darkwood,outline,mid)
    if key=='bench':
        box(0,31,32,15,wood,ink,honey)
        rect(1,36,30,2,darkwood)
        rect(1,42,30,2,darkwood)
        for x in (3,25):
            box(x,30,4,24,lead,night,blue)
        box(0,47,32,10,wood,ink,honey)
        rect(0,52,32,1,darkwood)
        continue
    if key=='aidbed':
        box(0,30,32,27,blue,shale,cool)
        box(0,28,32,23,white,shale,white)
        rect(0,34,32,16,'#aecfbe')
        rect(0,43,32,5,mint)
        rect(0,42,32,1,'#e6e7c9')
        continue
    if key in ('meds','rack'):
        box(0,6,32,55,darkwood,outline,mid)
        for y in (11,34):
            box(3,y,26,23,shale if is_aid else ink,outline,top)
            for j in range(3):
                x = 5+8*j
                if is_aid:
                    bottle(x,y+18,rng.choice([mint,wood,river]))
                else:
                    box(x,y+5,7,15,rng.choice([red,river,honey]),night,top)
                    rect(x+1,y+9,5,2,white)
            rect(2,y+20,28,3,mid)
        continue
    box(0,34,32,24,darkwood,outline,mid)
    box(2,39,28,15,mid,outline,top)
    rect(14,40,3,12,darkwood)
    box(0,26,32,13,top,outline,white if is_aid else warm)
    if key=='pot':
        oval(2,15,27,19,night)
        oval(3,16,25,15,lead)
        rect(2,19,27,3,night)
        rect(5,20,20,1,cool)
        rect(12,13,8,4,shale)
        rect(2,12,2,5,white)
        rect(4,10,2,3,white)
    if key=='table':
        for x,y in ((2,21),(16,25)):
            oval(x,y,14,10,night)
            oval(x+1,y,12,8,white)
            oval(x+2,y+1,10,4,honey)
            rect(x+3,y+3,5,1,sunset[2])
            line([(x+8,y+4),(x+13,y-6)],dark)
    if key=='supply':
        bottle(4,29,wood)
        bottle(12,32,teal)
        box(21,20,9,11,white,shale,cool)
        rect(23,23,5,3,mint)

canvas('pillow')
box(4,2,24,17,linen,blue,white)
rect(6,5,19,11,white)
canvas('tea_flask',1,2)
box(3,8,26,54,teal,night,white)
box(4,3,24,11,cool,shale,white)
rect(6,13,20,24,blue)
rect(9,13,3,22,cool)
box(7,37,18,18,shale,night)
rect(13,37,6,4,red)
rect(15,41,2,3,white)
rect(12,47,8,6,white)
canvas('poster')
box(0,0,32,32,linen,teal,white)
for x,y,c in [(5,5,river),(15,5,red),(5,16,lead)]:
    oval(x,y,8,8,c)
    rect(x+3,y+1,2,6,linen)
for y in (17,21,25):
    rect(15,y,12,2,blue)

# Ground-contact props for the lodge, outdoor weather kiosks and aid room.
canvas('rucksack',1,2)
box(0,45,32,18,bronze,night,honey)
rect(0,51,32,4,dim)
box(13,23,8,9,dark)
box(4,26,23,25,teal,night,mint)
box(3,34,26,15,river,night,mint)
box(7,38,18,12,teal,night,mint)
for x in (10,21):
    rect(x,28,3,12,dark)
    rect(x,37,3,3,honey)
box(4,24,24,7,wood,night,honey)
rect(7,24,2,6,dim)
rect(21,24,2,6,dim)

canvas('boots',1,2)
box(0,45,32,18,bronze,night,honey)
rect(0,51,32,4,dim)
for x in (2,16):
    box(x+4,30,8,15,wood,night,honey)
    box(x,40,12,8,bronze,night,honey)
    rect(x,45,12,3,night)
    for y in (33,36,39):
        rect(x+5,y,4,1,linen)

canvas('steamer',1,2)
box(0,34,32,26,bronze,night,honey)
box(2,39,28,16,wood,dim,honey)
box(0,29,32,10,honey,night,pale)
for y in (24,17):
    box(3,y,26,10,wood,dark,warm)
    rect(6,y+5,20,2,honey)
    rect(5,y+1,3,8,honey)
oval(3,11,26,12,dim)
oval(4,12,24,10,honey)
oval(6,14,20,6,wood)
for x,y in ((9,13),(16,13),(12,17)):
    oval(x,y,6,4,white)
    rect(x+1,y+3,4,1,linen)

canvas('guard')
for y in range(32):
    rect(11,y,8,1,night)
    rect(12,y,5,1,bronze)
    rect(13,y,2,1,honey)
box(8,3,14,14,lead,night,cool)
box(8,1,14,11,blue,night,linen)
rect(10,3,8,6,cool)
canvas('ridgefoot')
for x in (6,19,27):
    boulder(x,30,rng.choice((9,12)),rng.randint(17,27))
sprig(7,24,dry,12,5,4)
sprig(25,19,jade,14,5,4)
canvas('trim')
rect(0,9,32,17,shale)
rect(0,10,32,4,honey)
rect(0,16,32,6,bronze)
rect(0,17,32,1,wood)
rect(0,23,32,1,honey)
canvas('furniture_shade')
rect(1,27,31,5,'#241d305a')
canvas('firstaid',2,2)
box(2,5,60,57,teal,shale,mint)
box(5,8,54,47,river,shale,mint)
for x in (6,33):
    box(x,11,24,42,mint,teal,'#b7cfb2')
    box(x+2,14,20,24,teal,shale,'#bad5b9')
    for i in (0,1):
        bottle(x+4+i*9,35,honey if i else white)
    box(x+6,40,12,4,lead)
rect(29,12,6,22,plum)
rect(22,20,20,6,plum)


# Pack on whole cells. Every large piece is one editable region in the atlas.
cols, x, y, row = 16,0,0,0
regions = {}
for key, im in sorted(CELLS.items(),key=lambda p:-p[1].height):
    w,h = im.width//32, im.height//32
    if x+w > cols:
        x, y, row = 0, y+row, 0
    regions[key] = [x,y,w,h]
    x, row = x+w, max(row,h)
sheet = Image.new('RGBA',(cols*32,(y+row)*32))
for key, (x,y,w,h) in regions.items():
    piece = CELLS[key]
    assert piece.getbbox() and piece.width==32*w and piece.height==32*h
    sheet.paste(piece,(x*32,y*32))
save(PREFIX.with_suffix('.png'),sheet)
save(PREFIX.with_suffix('.json'),json.dumps(regions,indent=2)+'\n')
tres = ['[gd_resource type="TileSet" format=3]','',
        '[ext_resource type="Texture2D" path="res://assets/art/tilesets/huangshan_ascent.png" id="1"]','',
        '[sub_resource type="TileSetAtlasSource" id="Tiles"]',
        'texture = ExtResource("1")','texture_region_size = Vector2i(32, 32)']
for x,y,w,h in regions.values():
    if w>1 or h>1:
        tres.append(f'{x}:{y}/size_in_atlas = Vector2i({w}, {h})')
    tres.append(f'{x}:{y}/0 = 0')
save(ROOT/'assets/tilesets/huangshan_ascent.tres','\n'.join(tres+['','[resource]','tile_size = Vector2i(32, 32)','sources/0 = SubResource("Tiles")','']))

# A single, nonrepeating strip at sunrise. Rounded granite spurs give way to cloud shelves.
def cloud(x,y,w,h,c,base):
    for j in range(12):
        u = x+rng.randint(-w,w)
        v = y+rng.randint(-h//2,h//2)
        a,b = rng.randint(w//3,w),rng.randint(3,h)
        oval(u-a,v-b,a*2,b*2,c)
        rect(u-a,v,a*2,b,base)
    rect(x-w,y,w*2,h,base)

def peak(x,y,w,colors):
    segments = [(-1,129),(-.68,63),(-.53,56),(-.35,17),(-.12,3),(.11,0),(.22,4),(.43,34),(.53,36),(.69,68),(1,128)]
    path=[]
    for (ax,ay),(bx,by) in zip(segments,segments[1:]):
        for i in range(5):
            u = round(x+w*(ax+(bx-ax)*i/5))
            v = round(y+ay+(by-ay)*i/5)+rng.randint(-2,2)
            path.append((u,v))
    poly(path,colors[0])
    poly(path[24:]+[(x+6,y+75),(x+3,y+17)],colors[1])
    poly(path[25:31]+[(x+round(w*.44),y+53),(x+round(w*.23),y+23)],colors[2])
    for u,v in path[12:39]:
        line([(u,v+1),(u+rng.randint(-3,3),v+rng.randint(2,14))],colors[0] if u<x else colors[1])
    for u,v in path[8:21:2]:
        rect(u-3,v-1,8,2,colors[0])
        rect(u,v-3,4,3,colors[0])

ridge = Image.new('RGBA',(1088,160),'#8689a0')
d = ImageDraw.Draw(ridge)
for i,c in enumerate(['#8288a0','#9490a2','#b3959c','#d7a192','#efa983','#f4bc84','#f6cd95','#ffdeaa']):
    rect(0,i*8,1088,160-i*8,c)
oval(721,22,47,47,'#fff3bd')
speckle(0,6,1088,40,['#f4bc84','#ffd99d','#eeb089'],68,50)
for x,y,w in [(38,20,90),(115,43,30),(242,12,62),(286,28,64),(394,51,50),(475,33,42),(609,27,96),(821,42,37),(912,34,49),(1032,13,78)]:
    peak(x,y,w,['#978095','#b78990','#f7b784'])
for x in range(0,1150,80):
    cloud(x,82,64,14,'#ffdb9f','#dfb09f')
for x,y,w in [(21,48,83),(145,30,46),(192,67,54),(335,54,68),(395,34,39),(528,58,81),(598,67,59),(840,51,68),(911,24,50),(995,49,42)]:
    peak(x,y,w,['#675f7c','#9f7b80','#e3a074'])
for x in range(0,1150,62):
    cloud(x,100,61,14,'#fac596','#c29795')
for x,y,w in [(19,48,92),(82,86,61),(249,67,72),(297,83,50),(454,50,66),(532,82,83),(871,85,46),(963,64,79),(1089,33,82)]:
    peak(x,y,w,['#353d55','#71596c','#ce8867'])
for x in range(0,1150,80):
    cloud(x,125,70,11,'#daaca1','#8a7e90')
save(ART/'backgrounds/huangshan_sunrise.png',ridge)

# The void tiles on the clifftop use a continuous bank of mist instead of
# repeating water marks. Separate colour ramps distinguish fog from sunrise.
for scene,palette in [('summit',['#756f86','#8e8497','#bc9d9a','#ebbb97','#ffdfac']),
                      ('shelter',['#536578','#72889a','#8b9faa','#acc0bd','#cddbd0'])]:
    bank=Image.new('RGBA',(1088 if scene=='summit' else 896,736 if scene=='summit' else 704),palette[0])
    d=ImageDraw.Draw(bank)
    for y in range(-8,bank.height+48,58):
        for x in range(-12,bank.width+68,54):
            cloud(x,y+rng.randrange(13),rng.randrange(32,62),rng.randrange(9,20),palette[1],palette[1])
        for x in range(0,bank.width+56,48):
            cloud(x,y+14+rng.randrange(13),rng.randrange(25,52),rng.randrange(8,14),palette[2],palette[2])
        for x in range(25,bank.width,108):
            cloud(x,y+21+rng.randrange(13),rng.randrange(28,42),rng.randrange(7,10),palette[3],palette[2])
        speckle(0,y+9,bank.width,32,palette[2:],29,45)
    save(ART/f'backgrounds/huangshan_{scene}_mist.png',bank)
