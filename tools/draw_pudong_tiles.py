"""Author the PVG kit on the native grid. No resampling, reference images or runtime drawing."""
from pathlib import Path
from random import Random
import json
from PIL import Image, ImageDraw

BASE = Path(__file__).resolve().parents[1] / 'assets'
ART = BASE / 'art/tilesets'
ART.mkdir(exist_ok=True)
atlas = Image.new('RGBA', (1024, 768))
rng = Random(2026)
pieces = {}
ink, dark, blue, steel, metal, light, frost = ('#111b33','#20304e','#354d70','#526d91','#819db8','#b1cbd9','#e4f3eb')
glass, ocean, teal, mint = '#244761','#246878','#449ea7','#84ece0'
copper, gold, cream, orange, red = '#b56a42','#f8b45a','#fff0b1','#ff8955','#dc4851'
violet, plum, mauve = '#413961','#655585','#9f7295'

def part(name,x,y,w=1,h=1):
    global pen, im
    assert name not in pieces
    im = Image.new('RGBA',(w*32,h*32))
    pen = ImageDraw.Draw(im)
    pieces[name] = (x,y,w,h,im)

def r(x,y,w,h,c,b=None):
    assert w>0 and h>0
    pen.rectangle((x,y,x+w-1,y+h-1),c,b)

def line(coords,color,width=1):
    pen.line(coords,color,width)

def poly(coords,color):
    pen.polygon(coords,color)

def dot(x,y,c):
    pen.point((x,y),c)

def oval(x,y,w,h,c):
    pen.ellipse((x,y,x+w-1,y+h-1),c)

# Bits N E S W. Every network includes isolated tiles, four end stops, bends,
# straights, T junctions and a crossing. The corner overlays also work on turns.
for mask in range(16):
    suffix = ''.join(s for i,s in enumerate("nesw") if mask & (1<<i)) or 'cap'
    part('tactile_'+suffix,mask,0)
    for i,(x,y,w,h) in enumerate(((10,0,12,16),(16,10,16,12),(10,16,12,16),(0,10,16,12))):
        if mask & (1<<i):
            r(x,y,w,h,copper)
            r(x,y,w-(1 if not i%2 else 0),h-(1 if i%2 else 0),gold)
            for a in range(12,21,3):
                if i%2:
                    r(x,a,w,1,cream)
                else:
                    r(a,y,1,h,cream)
    r(10,10,12,12,gold)
    for u in [11,15,19]:
        for v in [11,15,19]:
            r(u,v,2,2,copper);r(u,v,2,1,cream)
    part('inlay_'+suffix,mask+16,0)
    for i,(x,y,w,h) in enumerate(((12,0,8,16),(16,12,16,8),(12,16,8,16),(0,12,16,8))):
        if mask & (1<<i):
            r(x,y,w,h,ocean)
            if i%2: r(x,14,w,2,teal)
            else: r(14,y,2,h,teal)
    r(12,12,8,8,ocean);r(14,14,4,4,mint)
    part('bridge_'+suffix,mask,1)
    r(0,0,32,32,'#3a5275')
    for k in range(2,32,4):
        r(0,k,32,1,blue)
        for j in range((k*2)%16,32,16): r(j,k+1,5,1,'#425d7a')
    for i,(x,y,w,h) in enumerate(((0,0,32,4),(28,0,4,32),(0,28,32,4),(0,0,4,32))):
        if mask & (1<<i):
            r(x,y,w,h,dark); r(x+int(i%2==1),y+int(i%2==0),w if i%2==0 else 2,h if i%2 else 2,metal)
    part('stone_'+suffix,mask+16,1)
    r(0,0,32,32,'#697e99');r(0,0,32,1,metal);r(0,0,1,32,metal)
    for x,y in [(8,20),(13,8),(26,22),(4,3)]: dot(x,y,'#768ca3')
    for i,(x,y,w,h) in enumerate(((0,0,32,6),(26,0,6,32),(0,26,32,6),(0,0,6,32))):
        if mask & (1<<i):
            r(x,y,w,h,blue)
            if i%2: r(x+1,y,2,h,steel)
            else: r(x,y+1,w,2,steel)
    part('barrier_'+suffix,mask,2)
    for i,(x,y,w,h) in enumerate(((14,0,4,13),(16,8,16,4),(14,10,4,22),(0,8,16,4))):
        if mask & (1<<i):
            r(x,y,w,h,red)
            r(x,y,1 if i%2==0 else w,1 if i%2 else h,orange)
    oval(9,25,14,5,ink);r(13,6,6,21,dark);r(14,7,2,19,light);r(16,7,2,18,steel)
    r(12,4,8,5,ink);r(12,4,8,2,light)
    part('conveyor_'+suffix,mask+16,2)
    r(3,3,26,26,ink)
    for i,(x,y,w,h) in enumerate(((3,0,26,16),(16,3,16,26),(3,16,26,16),(0,3,16,26))):
        if mask & (1<<i):
            r(x,y,w,h,metal)
            if i%2: r(x,6,w,20,dark)
            else: r(6,y,20,h,dark)
    r(5,5,22,22,dark)
    for k in range(2,32,4):
        if mask & 1: r(7,k,18,1,blue) if k<16 else None
        if mask & 4: r(7,k,18,1,blue) if k>=16 else None
        if mask & 8: r(k,7,1,18,blue) if k<16 else None
        if mask & 2: r(k,7,1,18,blue) if k>=16 else None

for i in range(4):
    x,y = [(0,0),(26,0),(26,26),(0,26)][i]
    for j,name in enumerate(['stone','bridge']):
        part(name+'_inner_'+['nw','ne','se','sw'][i],4*j+i,3)
        r(x,y,6,6,blue if not j else dark)
        r(x+1,y+1,3,3,steel if not j else metal)
    part('arrow_'+['n','e','s','w'][i],8+i,3)
    for k in [0,1]:
        shape = [(6,14),(16,4),(26,14),(22,17),(19,14),(19,27),(13,27),(13,14),(10,17)]
        for turn in range(i): shape = [(31-b,a) for a,b in shape]
        poly([(a,b+1-k) for a,b in shape],dark if not k else cream)
    part('polished_'+str(i),12+i,3)
    r(0,0,32,32,['#607694','#657997','#6b829f','#627994'][i])
    r(0,0,32,1,steel);r(0,0,1,32,steel)
    for _ in range(5): r(rng.randint(2,27),rng.randint(1,30),2,1,'#7187a2')
    part('case_'+str(i),16+i,3)
    c = [red,teal,gold,plum][i]
    r(11,3,10,6,metal,ink);r(7,8,18,21,c,ink);r(9,9,2,16,'#fffeef66')
    r(22,9,2,19,'#2433507a')
    for x in [9,20]:r(x,29,3,2,ink)
    r(15,12,7,4,frost);r(15,15,7,1,ocean)
    part('apron_'+str(i),20+i,3)
    r(0,0,32,32,blue);r(0,0,32,1,dark);r(0,0,1,32,dark)
    for x in range(i,32,7): r(x,2,2,1,steel)
    if i==1:r(0,12,32,3,gold)
    if i==2:r(12,0,3,32,gold)
    if i==3:r(0,18,18,3,frost)
    part('ramp_'+str(i),24+i,3)
    r(0,0,32,32,steel)
    for j in range(1,32,4):
        if i%2:r(j,0,2,32,blue)
        else:r(0,j,32,2,blue)
    for j in range(4):
        if i%2:r(31-j if i==1 else j,0,1,32,[ink,light,gold,copper][j])
        else:r(0,j if i==0 else 31-j,32,1,[ink,light,gold,copper][j])
    part('cornice_'+str(i),28+i,3)
    for y,h,c in [(0,6,ink),(6,1,metal),(7,11,blue),(18,2,steel),(20,5,dark),(25,2,ink),(27,5,glass)]:r(0,y,32,h,c)
    if i:r(0 if i>1 else 4,12,32 if i==2 else 28,3,cream)
    if i==0:
        for x in range(4,30,3): r(x,10,1,6,ink)

# PVG glazed concourse: light truss, panel, rail, roof ends, two wall returns.
for i,name in enumerate(['head','middle','tail','solid','left','right','joint','pier']):
    part('wall_'+name,i,4,1,5)
    r(0,0,32,160,dark);r(0,0,32,6,metal)
    if i<3:
        for y,h,c in [(6,28,blue),(34,20,glass),(54,23,ocean),(77,35,glass),(112,22,blue)]:r(0,y,32,h,c)
        for k in [4,9,25]:
            line((k,58,k+22,36),steel,2 if k==9 else 1)
        for y,h,c in [(34,2,light),(36,2,dark),(77,3,metal),(80,2,dark),(128,2,light),(130,3,steel)]:
            r(0,y,32,h,c)
        for x in [0,29]: r(x,6,2,126,metal)
        for y in range(13,27,4):r(0,y,32,2,steel)
        for k in range(3,27,9): r(k,96,5,2,mint)
    else:
        r(0,6,32,132,steel)
        for y in range(6,130,22):
            r(0,y,32,1,metal); r(0,y+21,32,1,blue)
        if i==6:
            for y in [17,29,41,53,65,77,89,101,113]: r(4,y,24,6,dark)
        if i==7:r(5,0,22,151,metal,dark);r(7,1,5,148,light);r(24,1,3,149,steel)
    r(0,138,32,21,blue);r(0,140,32,1,teal);r(0,155,32,4,ink)
    if i in (0,4):r(0,0,6,160,metal,ink)
    if i in (2,5):r(26,0,6,160,metal,ink)
for i in range(4):
    part('rail_'+['start','mid','end','post'][i],8+i,4,1,2)
    if i<3:
        r(0,20,32,40,'#609eba74')
        for k in [6,10]:
            line((k,41,k+13,28),'#c5f6fc78')
        for y,h,c in [(18,5,ink),(18,2,light),(58,4,dark),(58,1,metal)]:r(0,y,32,h,c)
    if i!=1:
        x = [0,0,26,13][i]
        r(x,15,6,49,dark,ink);r(x+1,15,2,47,light)
    part('bench_'+str(i),8+i,6,1,2)
    r(2,31,28,21,[ocean,blue,plum,copper][i],ink);r(4,32,24,2,light)
    r(1,49,30,8,dark,ink);r(3,49,26,3,metal);r(0,55,32,2,light)
    for x in [5,25]:r(x,57,3,6,dark)
    part('truss_'+str(i),8+i,8)
    r(0,0,32,32,blue)
    for x in range(4,32,7): r(x,2,4,24,dark)
    r(0,24,32,5,ink);r(0,22,32,2,metal);r(0,29,32,3,teal)
# Stair treads and escalator steps are distinct; animated tread lines move
# toward the foot of the bank. Four frames in one native AtlasSource.
for i in range(5):
    part('stairs' if not i else 'escalator'+str(i),12+3*i,4,3,5)
    r(0,0,96,157,ink);r(5,5,86,147,blue)
    for j in range(15):
        y = 7+9*j+((2*i)%9 if i else 0)
        r(8,y,80,7,steel if not i else blue)
        r(8,y,80,2,light if not i else metal)
        if i:
            for x in range(11,87,4):r(x,y+2,1,5,dark)
            for x in [7,85]:r(x,y,4,7,gold)
    for x in [0,84]:
        r(x,0,12,155,metal,ink);r(x+2,0,4,156,ocean if i else blue)
        r(x+4,0,2,156,teal if i else light);r(x,136,12,19,dark)
        r(x+3,139,6,5,mint if i else light)
    r(0,151,96,8,steel);r(0,151,96,2,gold)
    for x in range(0,96,4):r(x,156,2,2,gold)
part('lift',27,4,4,5)
r(0,0,128,160,dark,ink);r(5,6,118,151,steel);r(14,23,92,134,ink)
r(17,23,86,133,light);r(20,26,80,130,dark)
for x in [22,61]:
    r(x,28,37,124,metal);r(x,28,3,124,light);r(x+34,28,3,124,steel)
    r(x+5,40,27,40,glass,dark)
    for k in [5,10]: line((x+k,61,x+21,40+k),steel,2)
    r(x,117,37,2,light)
r(39,7,42,13,ink);poly([(54,10),(66,10),(60,16)],gold)
r(109,82,12,24,ink);r(111,86,8,5,mint);r(111,94,8,5,gold);r(0,156,128,3,light)
part('column',31,4,1,5)
r(2,0,28,159,steel,dark);r(4,0,6,155,light);r(10,0,5,155,metal);r(25,0,4,156,blue)
for y in [9,17,138,146,154]:r(1,y,30,4,dark);r(2,y,28,2,metal)
# Shop bays: repeat a display or join an end bay to an open doorway.
for k,shade in enumerate([ocean,plum,copper]):
    part(['tea','gifts','bakery'][k],k*5,9,5,5)
    r(0,0,160,160,ink);r(3,4,154,29,shade);r(2,4,156,2,cream)
    for x in range(0,160,10):r(x,32,8,10,gold if (x//10)%2 else cream)
    r(5,43,150,105,'#55374a')
    for y in [58,84,110]:
        for x in range(9,148,14):
            c = rng.choice([mint,orange,mauve,cream,gold,teal,red,light])
            if k==2:
                oval(x,y-1,13,9,gold);r(x+3,y,3,3,cream);r(x+8,y+1,2,2,cream)
            elif k==1:
                r(x,y-5,11,14,c,ink);r(x+2,y-1,7,6,cream);r(x+4,y,3,4,c)
            else:
                r(x,y-7,8,15,c,ink);r(x+2,y-10,4,4,cream);r(x+1,y,6,3,cream)
        r(4,y+8,152,4,copper);r(4,y+8,152,1,gold);r(4,y+13,152,4,ink)
    for x in [0,75,154]: r(x,42,6,104,steel);r(x,42,2,104,light)
    r(0,122,160,37,shade);r(0,122,160,4,cream);r(0,126,160,4,ink)
    for x in range(5,159,9):r(x,133,3,19,'#201a3570')
    r(0,154,160,5,ink)
part('portal',15,9,4,5)
r(0,0,128,158,metal,dark);r(4,4,120,151,dark);r(8,24,112,130,ink)
r(15,8,97,8,mint);r(32,23,64,129,glass);r(32,131,64,21,steel)
for x in [9,97]:
    r(x,25,22,126,ocean,light);r(x,71,22,3,mint)
    line((x+2,126,x+19,109),metal,2)
r(0,154,128,4,light)
part('water',19,9,2,3)
r(8,10,48,84,steel,ink);r(10,11,44,4,light);r(11,18,42,17,ocean)
poly([(32,20),(26,28),(28,32),(36,32),(38,28)],mint)
r(12,38,40,35,dark)
for x,c in [(18,red),(37,mint)]:r(x,43,10,5,c);r(x+3,48,4,5,light)
r(16,68,32,3,metal);r(12,76,40,16,blue);r(15,79,28,2,light)
part('info',21,9,3,2)
r(1,22,94,41,blue,ink);r(0,20,96,6,light,dark);r(1,26,94,5,ocean);r(1,30,94,1,mint)
for x in range(6,94,6):r(x,34,3,23,dark)
r(9,1,30,18,ink);r(12,4,24,11,glass);r(12,9,24,2,teal);r(19,17,9,4,dark)
r(62,15,20,5,frost);r(62,18,20,1,steel)
part('flightboard',24,9,5,3)
r(0,0,160,96,ink,metal);r(3,3,154,17,blue)
for y in range(24,89,10):
    r(4,y,152,8,dark)
    for x,c in [(8,gold),(39,frost),(89,light),(125,rng.choice([mint,orange]))]:
        for n in range(5 if x!=39 else 10):r(x+4*n,y+2,rng.choice([2,3]),4,c)
part('tree',29,9,2,3)
for x in [25,29,36]:
    r(x,20,4,64,copper)
    for _ in range(12):
        xx,yy=rng.randint(2,50),rng.randint(6,52)
        oval(xx,yy,12,20,ink)
        oval(xx+1,yy,10,16,rng.choice([teal,'#43847b','#22485a']))
        r(xx+3,yy+2,2,7,'#79b998')
r(13,66,38,29,blue,ink);r(16,66,12,27,steel);r(12,65,40,5,light,dark)
part('beacon',31,9,1,3)
r(15,16,3,80,metal);r(5,9,23,9,steel)
for x in (6,14,22):r(x,10,5,6,cream);r(x,9,3,3,frost)
for i in range(6):
    part(['signal','mint_signal','post','gate','screen','block'][i],19+i*2,12,2,2)
    if i<2:
        r(7,0,3,32,metal);r(54,0,3,32,metal);r(0,29,64,35,ink)
        r(0,31,64,29,[blue,ocean][i]);r(0,32,64,2,[gold,mint][i])
    elif i==2:
        r(26,12,12,51,metal,ink);r(15,59,34,5,dark);r(10,3,44,26,ink);r(14,6,36,4,teal)
    elif i==3:
        for x in [6,44]:
            r(x,13,13,51,light,ink);r(x+3,17,7,4,mint);r(x+1,24,10,28,steel)
        r(19,28,25,31,'#7ecfc7a0');r(19,28,25,3,mint)
    elif i==4:
        r(4,4,56,44,dark,ink);r(8,8,48,36,ocean);r(29,48,6,13,light);r(21,61,22,3,dark)
        for y in [12,17,22,27,32]:r(12,y,31-y//2,2,mint)
    else:
        r(0,0,64,64,blue,ink);r(0,0,64,12,metal);r(0,11,64,1,light)
part('bin',31,12,1,2)
r(4,31,25,32,metal,ink);r(6,32,21,9,dark);r(7,43,19,18,steel);r(12,48,9,6,mint)

# Each apron bay is a different module; contiguous horizon in both directions.
# Do not stamp skyline or aircraft shapes into the glass, floor or wall tiles.
for i in range(8):
    part('airfield_'+str(i),4*i,14,4,4)
    for y,h,c in [(0,19,ink),(19,12,dark),(31,13,blue),(44,12,violet),(56,11,plum),(67,8,mauve),(75,7,copper),(82,10,ink),(92,15,blue),(107,21,dark)]:r(0,y,128,h,c)
    for _ in range(34):
        dot(rng.randint(0,127),rng.randint(0,48),rng.choice([metal,light,steel]))
    for x in range(0,128,4):
        r(x,rng.randint(74,80),4,9,dark)
        r(x,83,3,2,rng.choice([cream,metal,orange,ink]))
    for y in (90,100,117):
        for x in range(0,128,16):r(x,y,3,1,teal if y==90 else gold)
    if i==0:
        for x in range(2,121,16):
            poly([(x,78),(x,66),(x+9,58),(x+15,67),(x+15,78)],steel)
            r(x,71,14,9,ocean);r(x+2,72,10,3,cream)
    if i in [1,6]:
        r(60,24,2,27,metal);r(59,21,4,3,red)
        poly([(50,88),(56,52),(67,52),(73,88)],dark)
        r(58,47,4,40,steel);r(56,76,11,2,light)
        poly([(49,55),(43,40),(79,40),(73,55)],ink)
        r(46,42,30,6,teal);r(48,42,25,2,mint)
        for x in range(48,75,5):r(x,42,2,6,dark)
        r(40,38,42,3,light)
    if i in [2,5,7]:
        poly([(3,84),(3,60),(30,68),(71,65),(117,56),(126,84)],blue)
        for x in range(4,125,10):
            r(x,68,8,13,glass);r(x,70,7,3,cream);r(x,75,7,3,teal)
            r(x,80,2,7,light)
        line((3,60,30,68,71,65,117,56),light,2)
    if i in [0,3,4]:
        poly([(8,93),(27,89),(87,89),(100,67),(109,67),(106,91),(114,94),(71,98),(36,98)],metal)
        poly([(78,89),(105,67),(110,67),(104,89)],teal)
        r(12,93,84,2,frost)
        for x in range(26,82,4):r(x,91,2,2,ink)
        poly([(50,95),(66,95),(86,104),(79,104)],light)
        r(33,98,3,4,ink);r(74,98,3,4,ink)
    if i in (0,2,5,7):
        x = [90,0,7,0,0,50,0,87][i]
        r(x,53,2,49,metal);r(x-7,52,17,5,cream);r(x-9,54,21,1,frost)
        r(x,106,2,13,copper)
    if i in (1,4,7):
        r(12,108,27,9,light);r(15,104,10,7,metal);r(17,106,6,4,glass)
        for x in [14,32]:oval(x,115,5,5,ink)

# Interlocking glass bridge, corrugated bellows and sloping access ramp.
for k in range(4):
    part('glazing_'+str(k),3*k,18,3,5)
    for x in [0,91]:
        r(x,0,5,160,dark);r(x+1,0,2,160,metal)
    for y,h,c in [(0,8,ink),(6,3,light),(8,6,steel),(14,2,dark),(104,3,metal),(107,2,dark),(128,4,light),(132,4,steel),(136,24,blue),(141,2,teal),(153,7,dark)]:
        r(0,y,96,h,c)
    for off in [0,7,9,50]:
        line((6+off,71,27+off,50),'#acceeb54',3 if off==0 else 1)
    if k in (0,2):
        p = (5,127,90,16) if k==0 else (5,16,90,127)
        line(p,dark,7);line(p,metal,4);line(p,light,1)
    for x in range(8,96,12):r(x,147,5,2,steel)
part('bellows',12,18,2,5)
r(0,0,64,160,blue)
for x in range(0,64,8):r(x,0,5,158,dark);r(x+1,0,1,156,steel)
r(0,0,64,4,ink);r(0,154,64,6,ink)
part('aircraft_door',14,18,4,6)
# Near side of the aircraft; the dark cut-away behind the traveller is the cabin.
r(0,0,128,192,dark)
for y,h,c in [(0,15,metal),(15,18,light),(33,76,frost),(109,17,light),(126,10,metal),(136,19,ocean),(155,5,mint),(160,32,steel)]:r(0,y,128,h,c)
for x in [4,23]:
    pen.rounded_rectangle((x,63,x+14,85),5,fill=dark,outline=metal,width=2)
    r(x+4,68,7,11,glass);r(x+5,69,6,4,teal)
pen.rounded_rectangle((40,23,118,199),12,fill=dark,outline=steel,width=4)
pen.rounded_rectangle((46,30,112,197),9,fill=blue,outline=ink,width=3)
r(53,40,54,139,ink);r(57,41,45,9,cream);r(61,50,35,15,copper)
r(60,69,40,72,plum);r(62,71,5,72,mauve);r(88,71,5,72,mauve)
r(53,122,54,62,blue);r(53,145,54,7,steel)
r(42,183,83,9,metal);r(42,183,83,2,gold)
for y in range(49,145,9):r(114,y,2,3,light)
r(13,118,19,6,red);r(15,120,9,2,cream)
for i in range(4):
    part('soffit_'+str(i),18+3*i,18,3,2)
    r(0,0,96,64,dark)
    for y in range(2,42,6):r(0,y,96,2,steel)
    for x in [1,48,94]:r(x,0,2,42,blue)
    r(0,43,96,21,blue);r(0,40,96,5,ink);r(0,45,96,2,steel)
    if i!=3:r(4,51,88,6,metal);r(6,52,84,4,cream);r(8,53,80,2,frost)
    else:
        for x in range(8,82,4):r(x,49,2,10,ink)
    part('traverse_'+str(i),18+3*i,20,3,2)
    r(0,0,96,64,steel);r(0,5,96,54,dark)
    for x in range(i*2,96,8):r(x,6,3,52,blue)
    for y in [0,62]:r(0,y,96,2,gold)
    part('lounge_'+str(i),18+3*i,22,3,2)
    for x in [1,33,65]:
        r(x,28,30,23,[ocean,blue,plum,copper][i],ink);r(x+2,29,26,3,light)
        r(x,49,30,7,dark,ink);r(x+2,49,26,3,metal);r(x-1,55,32,2,light)
        for j in [5,25]:r(x+j,57,3,6,dark)
for k in range(2):
    part('jamb_'+str(k),30+k,18,1,6)
    r(0,0,32,192,steel);r(3,0,15,192,light);r(8,0,11,192,metal);r(21,0,9,192,dark)
    for y in range(6,190,12):r(24,y,4,6,gold if k else mint)
for i in range(14):
    part('threshold_'+str(i),i,23)
    r(0,0,32,32,[blue,steel,dark,ocean][i//4])
    for x in range(2,32,4):r(x,0,2,32,ink if i%2 else metal)
    if i%4>=2:r(0,0,32,2,gold);r(0,29,32,2,light)

resources=['[gd_resource type="TileSet" format=3 uid="uid://d22pvg8tdkx11"]','',
           '[ext_resource type="Texture2D" path="res://assets/art/tilesets/pudong_t2.png" id="Kit"]','',
           '[sub_resource type="TileSetAtlasSource" id="Modules"]',
           'texture = ExtResource("Kit")','texture_region_size = Vector2i(32, 32)']
index={}
for key,(x,y,w,h,im) in pieces.items():
    assert x+w<=32 and y+h<=24 and im.getbbox()
    assert atlas.crop((x*32,y*32,(x+w)*32,(y+h)*32)).getbbox() is None
    atlas.paste(im,(x*32,y*32))
    index[key]=[x,y,w,h]
    if key in ['escalator2','escalator3','escalator4','traverse_1','traverse_2','traverse_3']:
        continue  # reserved for animation; never create overlapping records
    if w>1 or h>1:resources.append(f'{x}:{y}/size_in_atlas = Vector2i({w}, {h})')
    if key in ['escalator1','traverse_0']:
        resources += [f'{x}:{y}/animation_columns = 4',f'{x}:{y}/animation_speed = 7.0']
        resources += [f'{x}:{y}/animation_frame_{n}/duration = 1.0' for n in range(4)]
    resources.append(f'{x}:{y}/0 = 0')
resources += ['', '[resource]', 'tile_size = Vector2i(32, 32)', 'sources/0 = SubResource("Modules")']
atlas.save(ART/'pudong_t2.png')
(ART/'pudong_t2_index.json').write_text('{\n'+',\n'.join(
    f'  "{key}": {value}' for key,value in index.items())+'\n}\n')
(BASE/'tilesets/pudong_t2.tres').write_text('\n'.join(resources)+'\n')
print(len(index),'modules and frames')
