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

# The four footway surfaces share a tolerance for worn edges, but not the
# proportions of wall brick. Keep the lighter stair noses easy to pick out.
def planks(tag, variant, colors):
    canvas(tag+str(variant))
    seam,shadow,light,board,*tones = colors
    for i in range(3):
        y = (0,11,21)[i]
        rect(0,y,32,11,board)
        rect(0,y,32,1,seam)
        rect(0,y+1,32,1,light)
        rect(0,y+2,32,1,shadow)
        speckle(0,y+3,32,6,tones,7,13)
        # Stagger joints and nail pairs instead of breaking every plank.
        if i==variant:
            x = (7,20,13)[i]
            rect(x,y+1,1,10,seam)
            for j in (x-3,x+3):
                rect(j,y+4,1,1,seam)
                rect(j,y+5,1,1,light)

def paving(tag, variant, palette):
    canvas(tag+str(variant))
    seam, shade, light, *stone = palette
    rect(0,0,32,32,seam)
    for i in range(2):
        y = i*16
        cut = ((9,18,27,18) if i else (21,4,11,30))[variant]
        for x,end in [(0,cut),(cut+1,32)]:
            rect(x,y,end-x,15,rng.choice(stone))
            rect(x,y,end-x,1,light)
            rect(x,y+14,end-x,1,shade)
            if end-x>=7:
                speckle(x,y+2,end-x-3,10,[light,shade,*stone],5)
        rect(cut-1,y,1,1,seam)
        rect(cut+1,y+14,1,1,seam)
        rect(cut+1,y+2,1,8,light)

def granite(width,height):
    # Broad planes of vertically jointed granite, with a few ledges of
    # lichen. The same planes run all the way through the tall cliff sprites.
    rect(0,0,width,height,shale)
    x = -8
    while x<width+10:
        w = rng.randint(13,33)
        top = rng.randint(-6,6)
        bend = rng.randint(height//4,height*3//4)
        v = rng.randint(3,10)
        face = [(x+v,top),(x+w-6,top-4),(x+w,bend//2),(x+w-4,bend),
                (x+w-11,height),(x-6,height),(x+2,bend)]
        poly(face,rng.choice([lead,'#566476','#4f5b6e']))
        poly([face[0],face[1],(x+w-5,bend//2),(x+3,bend),face[5]],rng.choice([blue,'#5c6d7b']))
        line([face[0],(x+4,bend//2),(x+2,bend),(x-5,height)],'#829196')
        line([face[2],face[3],(x+w-8,height-3)],shale,2)
        top += 7
        for j in range(6):
            u, y = x+rng.randrange(w),rng.randint(top,height-4)
            line([(u,y),(u-1,y+5),(u-4,y+height//4)],rng.choice([shale,lead,blue,'#819196']))
        if height>32:
            sprig(x+3,bend,jade,17,7,3)
            line([(x+9,bend),(x+18,bend-2)],shale)
        x += w
    speckle(0,0,width,height,[blue,lead,shale],width*height//50,3)

for i in range(4):
    paving('flag',i, ['#82796e','#998a75','#b6a58b','#a69580','#a3937d','#a69a88'])
    paving('summit',i, ['#7c7176','#938487','#c2ac98','#a0938e','#9d9089','#a99b92'])
    planks('deck',i,['#673d35','#975837','#bb7a52','#9f603e','#905137','#ae6c45'])
    planks('board',i,['#563539','#764938','#a26847','#88513f','#754236','#9a6046'])
    masonry('clinic'+str(i), ['#99b1ad','#cbd9c8','#b5c9c1','#b5c6bd','#b8c9bf'],16,16)
    masonry('hall'+str(i), ['#627d7c','#94aba4','#7f9592','#7d9691','#7e9a96'],32,16)
    canvas('earth'+str(i))
    rect(0,0,32,32,'#ad906b')
    speckle(0,0,32,32,['#a38865','#c2a371','#b99b6d'],21,5)
    for _ in range(4):
        x,y = rng.randint(0,28),rng.randint(0,29)
        rect(x,y+1,4,2,'#957858')
        rect(x+1,y,3,2,'#cfb281')
    canvas('scrub'+str(i))
    rect(0,0,32,32,jade[0])
    for _ in range(14):
        sprig(rng.randint(-1,32),rng.randint(0,33),[jade[0],jade[0],jade[1],jade[1],jade[2],jade[3]],14,7,5)
    canvas('crag'+str(i))
    granite(32,32)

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
            x = 0 if i == 0 else 24
            rect(x,0,8,32,shale)
            rect(x+1,0,6,32,blue)
            rect(x+1,0,2,32,cool)
            rect(x+2,0,4,32,night)
            rect(x+3,0,2,32,bronze)
            rect(x+3,0,1,32,honey)
            for y in (1,17):
                rect(x,y,8,1,lead)
            y = (0,11,21)[j]
            box(x,y,8,11,lead,shale,cool)
            box(x,y,8,7,blue,night,linen)
            rect(x+1,y+2,5,3,cool)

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
                if not is_aid:
                    rect(x+1,y+5,5,1,honey)
                    rect(x+2,y+1,1,3,pale)
        rect(0,47,32,3,blue if is_aid else wood)
        rect(0,47,32,1,mint if is_aid else honey)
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
for y in (3,11,19,27):
    rect(9,y,13,1,mint)
    rect(10,y+1,12,1,'#c2d1ba')
for x in (3,24):
    box(x,0,5,5,river,teal,mint)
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
for x,y in [(6,22),(19,30),(27,26)]:
    sprig(x,y,jade,15,7,5)
    line([(x,y-3),(x+1,31)],jade[1])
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
rect(29,12,6,22,white)
rect(22,20,20,6,white)


# Append new regions instead of repacking earlier atlas coordinates.
main_cells = list(CELLS)
def append_order():
    for batch in (main_cells, [k for k in CELLS if k not in main_cells]):
        yield from sorted(batch,key=lambda k:-CELLS[k].height)

for n in range(3):
    canvas(f'buttress{n}',2,4)
    granite(64,128)
    for y in (14,97):
        sprig(rng.randrange(13,51),y,jade,22,11,5)
    # An upper shadow beneath the retaining lip connects consecutive planes.
    rect(0,0,64,5,'#20243788')
    rect(0,0,64,2,shale)

# Cut the bottom of each exposed ledge into the cloud bank. The traveller
# can never stand here; the crest aligns exactly with the last solid tile.
for n in range(4):
    canvas(f'spur{n}')
    for x in range(0,36,11):
        w = rng.randint(9,15)
        v = rng.randint(7,20)
        poly([(x-5,0),(x+w,0),(x+w-4,v-4),(x+2,v),(x-5,v-2)],shale)
        poly([(x-5,0),(x+1,0),(x-1,v-4),(x-5,v-2)],lead)
        line([(x+5,1),(x+3,v//2)],lead)
    if n<2:
        sprig(13+n*6,5,jade,17,9,4)

# Flush granite at the walking surface, stone lips and trailing rhododendron
# on the solid side. Sprites spill over neighbouring plants, not the climb.
for n in range(2):
    canvas(f'azalea{n}',2,3)
    oval(0,42,64,54,'#382f4055')
    oval(1,39,62,54,shale)
    oval(1,36,62,52,blue)
    oval(2,35,60,50,cool)
    oval(4,36,56,47,jade[0])
    boulder(23,83,34,65-n*24)
    boulder(43,87,28,36+n*13)
    for x,y in [(14,69),(26,83),(46,78),(41,66),(52,84),(12,83)]:
        sprig(x,y-6,jade,59,11,7)
    for x,y in ([(16,64),(30,77),(51,80)] if n else [(20,70),(51,60)]):
        sprig(x,y,sunset,20,7,4)
        for u,v in [(x-5,y-3),(x+2,y-6),(x+1,y+1)]:
            oval(u-1,v-2,6,6,plum)
            oval(u-2,v-3,6,5,fire)
            rect(u,v-2,2,2,pale)

canvas('herbs',1,2)
oval(2,56,28,7,'#24374966')
box(7,45,18,15,river,teal,mint)
box(4,40,24,7,white,teal,mint)
for x,y in [(12,31),(21,23),(17,35)]:
    line([(15,40),(x,y-6)],teal,2)
    sprig(x,y,jade,18,7,4)

# Where the gallery runs directly above mist, use a side-on timber post
# and iron foot at the edge, not a collision obstacle on the usable deck.
canvas('baluster')
rect(13,0,6,32,night)
rect(14,0,3,32,bronze)
rect(14,0,1,32,honey)
box(10,10,12,19,lead,night,blue)
box(12,5,8,21,wood,ink,honey)
box(9,2,14,9,blue,night,linen)
rect(11,4,9,5,cool)
rect(13,12,1,12,honey)
rect(0,0,8,32,'#21263866')

canvas('post_lamp',1,2)
box(11,50,10,12,blue,night,cool)
box(9,58,14,5,lead,night,blue)
box(13,31,6,24,wood,dark,honey)
rect(14,35,1,16,honey)
oval(5,15,22,26,plum)
oval(7,16,18,23,red)
oval(10,16,12,22,fire)
rect(12,19,4,11,warm)
for y in (14,37):
    box(8,y,16,5,wood,dark,honey)
poly([(4,14),(14,7),(17,7),(27,14)],night)
rect(6,14,20,1,blue)
rect(15,3,2,6,bronze)
rect(14,3,4,2,warm)

# A darker bevel under the eaves keeps walls from floating off their base.
canvas('eave_shadow')
for y in range(9):
    rect(0,22+y,32,1,(45,24,43,95-y*10))
canvas('pine_shade',4,1)
for x,y,w,h in [(22,19,96,8),(65,15,53,6),(8,22,43,5),(10,14,40,5),(21,12,58,6)]:
    oval(x,y,w,h,'#342d4844')

# Chain posts guard the exposed gaps on either side of a stair head.
for kind in ('left','mid','right'):
    canvas('chain'+kind,1,2)
    for y in (49,56):
        for x in range(32):
            drop=round(3*math.sin(math.pi*x/31))
            rect(x,y+drop,1,2,night)
            rect(x,y+drop,1,1,blue)
    for x in ([0,24] if kind=='right' else [0]):
        box(x,43,8,20,blue,night,cool)
        box(x,42,8,6,lead,night,linen)
        rect(x+1,48,2,12,cool)
        rect(x+1,44,5,2,cool)

# The ridge pine sprouts from a rock fissure, not a rectangular patch of wall.
canvas('root_rock',3,3)
oval(10,66,78,30,'#382f4099')
poly([(11,79),(16,53),(28,32),(62,29),(76,46),(80,81),(47,91)],shale)
boulder(36,85,46,68)
boulder(62,89,42,58)
sprig(24,80,jade,32,14,6)
sprig(65,78,dry,39,19,7)
sprig(39,66,jade,36,11,6)

canvas('dawn_glow')
for y in range(30):
    rect(0,y,32,1,(255,196,114,87-3*y))
rect(0,6,32,3,'#40284d44')
poly([(2,0),(10,0),(15,18),(10,18)],'#3b29495c')

# A recessed runner meets the actual exit, rather than a separate HUD title.
for name,palette in [('entry',(dim,bronze,honey,pale)),('wash',(teal,river,mint,linen))]:
    canvas(name,2,3)
    edge,body,welt,trim = palette
    rect(16,3,32,91,'#23172b4a')
    box(17,1,30,90,edge,shale,welt)
    rect(18,1,28,88,body)
    for y in range(3,88,3):
        rect(18,y,28,1,edge)
    for x in (19,42):
        rect(x,0,3,90,welt)
        rect(x+1,0,1,90,edge)
    for y in (6,80):
        rect(19,y,26,2,welt)
        for x in range(24,41,7):
            rect(x,y-1,3,4,edge)
            rect(x+1,y,1,2,trim)
    for x in range(18,46,3):
        rect(x,90,2,3,welt)

# Cluster the trailhead poles on the existing equipment plinth.
canvas('poles',1,3)
for u in [4,12,17]:
    line([(21,77),(u,29)],ink,4)
    line([(21,77),(u,29)],cool,2)
    line([(21,77),(u,29)],blue)
    line([(u+1,36),(u-1,22)],bronze,4)
    line([(u,36),(u-2,22)],honey)
box(6,62,25,32,wood,night,honey)
for x in (10,17,24):
    rect(x,65,1,26,dim)
    rect(x+1,65,1,26,honey)
for y in (65,84):
    box(6,y,25,5,lead,night,cool)

# Joined granite shelves separate the summit's short, offset stair flights.
for n in range(3):
    canvas(f'shelf{n}',2,2)
    granite(64,64)
    rect(0,0,64,4,'#20243777')
    sprig(12+16*n,51,jade,15,9,4)
canvas('rock_border')
oval(0,9,32,23,'#2e26455a')
oval(0,7,32,22,shale)
oval(1,6,30,20,cool)
oval(3,7,26,17,jade[0])
canvas('forecast')
box(1,4,30,28,dim,night,honey)
box(4,7,24,22,teal,bronze)
oval(14,10,9,9,warm)
oval(9,13,9,8,linen)
oval(6,16,15,5,frost)
rect(10,23,15,1,cool)
rect(7,25,11,1,mint)

# Pack on whole cells. Every large piece is one editable region in the atlas.
cols, x, y, row = 16,0,0,0
regions = {}
from huangshan_shelter_art import fittings, weather_view
original_order = list(append_order())
shelter_kit = fittings()
CELLS.update(shelter_kit)
for key in [*original_order, *shelter_kit]:
    im = CELLS[key]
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

# Across all three flights: west granite spurs, a low saddle for the keeper
# and a narrow eastern finger. Keep the sun over the two checkpoint lamps.
def distant_pine(x,y,h,c):
    sign = rng.choice([-1,1])
    line([(x,y+1),(x+2*sign,y-h//2),(x+sign,y-h)],c)
    for xoff,hgt,w in ((1,h,5),(-2,h*2//3,5),(4,h//2,4)):
        u = x+xoff*sign
        rect(u-w,y-hgt,2*w,2,c)
        rect(u-2,y-hgt-1,5,1,c)

def granite_range(profile,colors,trees=False):
    # Step along the authored silhouette, breaking its outline with a few
    # stunted pines. Cliff ribs are warm only on the side facing the sun.
    poly(profile+[(profile[-1][0],159),(profile[0][0],159)],colors[0])
    for (x,y),(right,bottom) in zip(profile,profile[1:]):
        sunny = (bottom-y)*(744-x)>0
        for u in range(x,right,3):
            v = y+round((bottom-y)*(u-x)/(right-x))
            drift = -1 if u<744 else 1
            depth = rng.randint(12,51)
            c = colors[1] if sunny else colors[0]
            if sunny:
                poly([(u,v),(u+4,v+2),(u+4+drift*5,v+depth//3),
                      (u+drift*5,v+depth),(u-1+drift*3,v+10)],c)
                if rng.randrange(3)==0:
                    line([(u,v),(u+drift,v+4),(u+drift*3,v+depth//3)],colors[2])
            else:
                rect(u-1,v,4,3,c)
                if trees and rng.randrange(5)==0:
                    distant_pine(u,v,rng.randint(5,10),c)
            if trees and rng.randrange(3)==0:
                line([(u,v+9),(u+drift*2,v+19),(u+drift*4,v+depth+17)],colors[3])

def cloud_sea(y,upper,lower):
    # Bright long cloud ribs sit across (not on top of) the jointed rock.
    for x in range(-16,1140,19):
        v = y + round(5*math.sin(x/54)+3*math.sin(x/11)) + rng.randrange(3)
        radius = rng.randint(11,29)
        oval(x-radius,v,radius*2,15,upper)
        rect(x-radius,v+9,radius*2,120,upper)
        oval(x-radius,v+4,radius*2,16,lower)
        rect(x-radius,v+14,radius*2,110,lower)
        rect(x-19,v+7,rng.randint(9,32),1,upper)
    for _ in range(53):
        u,v = rng.randrange(1088),y+rng.randrange(-6,19)
        rect(u,v,rng.randint(6,51),1,upper)

rng = Random(2907)
ridge = Image.new('RGBA',(1088,160),'#777b94')
d = ImageDraw.Draw(ridge)
for i,c in enumerate(['#7e7e99','#92869f','#a68c9e','#b88f96','#ce9191','#de9788',
                      '#e99e83','#f6ae83','#ffbf8b','#ffcc93','#ffdc9e','#ffe7ae']):
    rect(0,i*5,1088,160-i*5,c)
speckle(0,3,1088,47,['#edaa87','#edbd94','#ffc78b'],81,42)
oval(723,24,43,43,'#fff4c3')
rect(677,50,64,2,'#ffe7ae')
rect(739,55,61,1,'#ffe7ae')
granite_range([(0,36),(28,57),(83,21),(102,34),(154,51),(198,22),(212,47),
               (264,52),(311,43),(360,61),(392,32),(405,44),(444,16),(458,24),(463,42),
               (502,59),(555,36),(603,42),(625,36),(658,64),(713,70),(790,71),(829,54),
               (856,65),(883,41),(932,59),(947,23),(966,29),(989,57),(1044,20),(1087,35)],
               ['#b4828e','#d58d86','#ffb274'])
cloud_sea(65,'#ffdfa2','#fbb488')
granite_range([(0,36),(25,28),(48,72),(73,56),(84,62),(120,20),(135,26),(144,49),
               (158,38),(170,74),(233,76),(252,48),(272,47),(298,78),(312,63),(335,69),
               (353,40),(357,25),(371,18),(387,35),(400,76),(422,66),(486,82),(504,56),
               (532,61),(559,81),(571,72),(589,65),(607,43),(622,55),(630,51),
               (659,79),(733,92),(764,85),(787,89),(821,68),(856,38),(871,35),(902,86),
               (910,67),(933,54),(951,80),(1012,66),(1041,49),(1088,94)],
               ['#785d78','#ac7077','#f19774','#725773'],True)
cloud_sea(87,'#ffc88e','#e4957d')
granite_range([(0,40),(31,55),(54,101),(89,76),(104,102),(143,110),(198,54),(219,50),
               (233,72),(242,68),(268,109),(343,97),(395,110),(433,67),(451,87),
               (484,55),(498,29),(511,32),(522,53),(533,50),(557,96),(574,88),
               (616,104),(651,90),(675,99),(710,116),(772,112),(842,80),(864,82),
               (906,114),(947,51),(968,56),(985,74),(1003,64),(1034,86),(1075,20),(1088,18)],
               ['#403d58','#795361','#d78975','#37364c'],True)
cloud_sea(115,'#edac87','#947387')
save(ART/'backgrounds/huangshan_sunrise.png',ridge)

# The void tiles on the clifftop use a continuous bank of mist instead of
# repeating water marks. Separate colour ramps distinguish fog from sunrise.
for scene,palette in [('summit',['#756f86','#8e8497','#bc9d9a','#ebbb97','#ffdfac']),
                      ('shelter',['#536578','#72889a','#8b9faa','#acc0bd','#cddbd0'])]:
    bank=Image.new('RGBA',(1088 if scene=='summit' else 896,736 if scene=='summit' else 704),palette[0])
    d=ImageDraw.Draw(bank)
    for y in range(-8,bank.height+48,48):
        for x in range(-12,bank.width+68,54):
            cloud(x,y+rng.randrange(13),rng.randrange(32,62),rng.randrange(9,20),palette[1],palette[1])
        for x in range(0,bank.width+56,48):
            cloud(x,y+14+rng.randrange(13),rng.randrange(25,52),rng.randrange(8,14),palette[2],palette[2])
        for x in range(25,bank.width,108):
            cloud(x,y+21+rng.randrange(13),rng.randrange(28,42),rng.randrange(7,10),palette[3],palette[2])
        speckle(0,y+9,bank.width,32,palette[2:],29,45)
    save(ART/f'backgrounds/huangshan_{scene}_mist.png',weather_view() if scene=='shelter' else bank)
