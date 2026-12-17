"""Original pixel set pieces for Wuhan's interdistrict rides. Run explicitly from any cwd.
The city street, station and Snake Hill are geographically motivated vignettes, not traced photos."""
from pathlib import Path
from PIL import Image, ImageDraw
from random import Random
import math
R=Path(__file__).resolve().parents[1]
out=R/'assets/art/cinematics/wuhan'
prop=R/'assets/art/props/wuhan'
ink='#2a344d'
def vehicle(train):
    im=Image.new('RGBA',(315,94) if train else (103,45)); d=ImageDraw.Draw(im)
    if train:
        d.ellipse((0,85,313,93),fill='#493f52')
        d.polygon([(0,76),(0,19),(5,9),(17,5),(303,5),(313,11),(314,76),(309,83),(6,83)], fill='#39435a')
        d.polygon([(2,19),(7,10),(16,8),(302,8),(311,13),(312,73),(3,73)],fill='#e5e2cb')
        d.rectangle((3,20,312,51),fill='#52677a')
        for x in range(11,300,48):
            d.rectangle((x,23,x+32,46),fill='#2d4559');d.rectangle((x+2,25,x+30,43),fill='#97b6b6')
            d.line((x+4,39,x+14,27),fill='#c1d2c7',width=2);d.line((x+10,42,x+24,26),fill='#a9c2bc',width=2)
            d.rectangle((x+29,26,x+30,44),fill='#5f878d')
        for x in (57,152,247):
            d.rectangle((x,18,x+29,70),fill='#586d76');d.rectangle((x+2,20,x+27,68),fill='#d4d9c9')
            for a in (x+4,x+16):
                d.rectangle((a,24,a+9,47),fill='#354958');d.rectangle((a+1,26,a+8,44),fill='#90afb0')
            d.line((x+14,21,x+14,69),fill='#75858a'); d.line((x+2,50,x+27,50),fill='#b13f74',width=3)
        d.rectangle((2,52,312,56),fill='#af3f76');d.line((3,58,312,58),fill='#e7a3b2')
        d.line((4,74,310,74),fill='#9ea6a5',width=3)
        for x in (22,39,270,287): d.ellipse((x,77,x+10,87),fill=ink)
        for x in range(18,300,24): d.line((x,9,x+14,9),fill='#f4edd5')
    else:
        d.ellipse((2,36,101,43),fill='#46495a');d.polygon([(2,28),(10,23),(25,21),(39,7),(65,6),(81,21),(96,24),(100,30),(99,35),(3,35)],fill=ink)
        d.polygon([(4,27),(26,23),(39,10),(64,9),(79,23),(94,26),(97,31),(4,32)],fill='#e9e4c8')
        d.polygon([(29,21),(40,11),(51,11),(51,21)],fill='#476676');d.polygon([(55,11),(64,11),(75,21),(55,21)],fill='#718f99')
        d.polygon([(8,27),(26,24),(80,24),(97,28),(96,32),(5,32)],fill='#477c79')
        d.line((14,25,25,25),fill='#c8c9ad');d.rectangle((89,26,97,28),fill='#ffe1a3')
        d.rectangle((5,27,9,29),fill='#b55b51');d.line((52,24,52,32),fill='#3a5b60')
        d.rectangle((45,4,58,7),fill=ink);d.rectangle((46,4,57,5),fill='#f3d593')
        d.rectangle((60,26,64,26),fill='#abc1af')
        for x in (18,76):
            d.ellipse((x-7,28,x+7,41),fill=ink);d.ellipse((x-3,31,x+4,38),fill='#809096');d.rectangle((x,33,x+2,35),fill='#c0c8bd')
    im.save(out/'line2_car.png' if train else R/'assets/art/vehicles/wuchang_cab.png')
def tree(d,x,y,k,seed):
    rng=Random(seed);pal=['#39595b','#48716c','#567e70','#739377','#93a17a']
    d.polygon([(x-2*k,y),(x+2*k,y),(x+k,y-13*k),(x+7*k,y-20*k),(x,y-16*k)],fill='#574e50')
    d.line((x,y-13*k,x-5*k,y-18*k),fill='#574e50',width=max(1,k))
    for j in range(29):
        a=rng.uniform(-7,6)*k;b=rng.uniform(-25,-14)*k;s=rng.uniform(3,6)*k
        d.ellipse((int(x+a-s),int(y+b-s),int(x+a+s),int(y+b+s)),fill=pal[0 if j<8 else 1 if j<16 else rng.choice([1,2,3])])
    for j in range(8):
        a=rng.randint(-5,5)*k;b=rng.randint(-27,-23)*k;d.line((x+a,y+b,x+a+2*k,y+b-k),fill=pal[4],width=k)
def skyline(d,rng,base,shade,win):
    x=-12
    while x<750:
        w=rng.randrange(12,30); h=rng.randrange(12,63); d.rectangle((x,base-h,x+w,base),fill=shade)
        if h>42:d.rectangle((x+3,base-h-3,x+w-4,base-h),fill=shade)
        for v in range(base-h+5,base-6,7):
            for u in range(x+3,x+w-2,5):
                if rng.randrange(5):d.rectangle((u,v,u+1,v+2),fill=win)
        x+=w+rng.randrange(1,8)
def road_scene(kind):
    w,h=736,228; im=Image.new('RGB',(w,h),'#829293' if kind==0 else '#a09692');d=ImageDraw.Draw(im);r=Random(154 if kind==0 else 164)
    pal=(['#82aeb3','#92b8ba','#a5c3bf','#bdd0c2','#d2d6bc'] if kind==0 else ['#9a9fbb','#b3a8b7','#ceb5b1','#ddc1ad','#ead3b1'])
    for i,col in enumerate(pal): d.rectangle((0,i*16,w,(i+1)*16),fill=col)
    for _ in range(35):
        x=r.randrange(w);y=r.randrange(9,52);ell=r.randrange(9,33);d.line((x,y,x+ell,y),fill='#d8d8c8',width=2)
    skyline(d,r,103,'#93a5a6','#b6beb0'); skyline(d,r,124,'#748c94','#a6b3af')
    if kind==0:
        # Luoyu Road: glazed street-fronts and a cluster of apartment blocks; away from the river.
        for x,width,hh in [(-8,72,61),(73,57,82),(143,76,57),(218,78,80),(304,84,45),(394,93,66),(512,73,79),(611,82,61),(703,54,69)]:
            y=141-hh
            d.rectangle((x,y,x+width,142),fill='#656f79'); d.rectangle((x+2,y+2,x+width-3,132),fill=r.choice(['#ab9d91','#b8b09a','#94a4a0']))
            for row in range(y+6,121,12):
                d.rectangle((x+3,row+6,x+width-4,row+7), fill='#627680')
                for col in range(x+6,x+width-7,12):
                    d.rectangle((col,row,col+6,row+5), fill=r.choice(['#536b75','#728b91','#a7b9b2']));d.point((col+1,row), fill='#cfccb9')
            for a in range(x+2,x+width-14,19):
                d.rectangle((a,125,a+17,140),fill='#3d585f');d.rectangle((a,122,a+17,125),fill=r.choice(['#925d56','#b4a175','#466c73']))
    else:
        d.polygon([(0,95),(72,85),(135,60),(205,57),(280,48),(360,63),(420,75),(510,62),(590,79),(736,95),(736,151),(0,151)], fill='#707f75')
        for i in range(30): tree(d,r.randrange(w),r.randrange(103,139),1,r.randrange(10000))
        # Upright Wuchang silhouette: five overlapping glazed roofs on the ridge.
        tx=255; ground=87
        for n in range(5):
            y=ground-n*9; a=17-n*2
            d.rectangle((tx-a//2,y-8,tx+a//2,y),fill='#84594b')
            d.polygon([(tx-a-2,y-7),(tx-a+2,y-6),(tx-4,y-10),(tx,y-13),(tx+4,y-10),(tx+a-2,y-6),(tx+a+2,y-7),(tx+a-2,y-4),(tx-a+2,y-4)],fill='#5b5854')
            d.line((tx-a,y-6,tx-2,y-11,tx+a,y-6),fill='#c69b65')
        for x in range(-15,w+1,41):
            d.rectangle((x,120,x+42,145),fill='#a96354'); d.line((x,120,x+42,120),fill='#475c61',width=4)
            for yy in (129,139):d.line((x+3,yy,x+37,yy),fill='#966352')
    if kind==0:
        for x in (32,190,323,487,659):
            d.rectangle((x,137,x+44,151),fill='#876d64');d.rectangle((x+1,136,x+44,138),fill='#c0a372')
            for a in (x+4,x+17,x+30):
                d.rectangle((a,140,a+9,151),fill='#4b6669')
        for x in (39,210,534):
            d.line((x,59,x+4,59,x+4,111),fill='#515965',width=2)
            d.rectangle((x+4,70,x+10,103),fill='#8b5754')
            for yy in range(74,101,7):d.line((x+5,yy,x+8,yy),fill='#e3bd92')
    for x in range(8,w,56):
        tree(d,x,154,1,x);d.line((x+25,152,x+25,97,x+34,94),fill='#586870',width=2);d.line((x+32,94,x+39,94),fill='#c9bd94',width=2)
    d.rectangle((0,156,w,162),fill='#b4a899');d.line((0,162,w,162),fill='#e0d6b8',width=2)
    d.rectangle((0,164,w,219),fill='#545b68');d.line((0,179,w,179),fill='#76767b')
    for x in range(-14,w,74):
        d.line((x,182,x+33,182),fill='#c9b997',width=2);d.line((x+10,211,x+47,211),fill='#d6c59e',width=2)
    d.rectangle((0,221,w,h),fill='#847a75');d.line((0,220,w,220),fill='#dbceb3',width=2)
    im.save(out/('luoyu_street.png' if kind==0 else 'snake_hill_street.png'))
def station():
    im=Image.new('RGB',(736,228),'#657680');d=ImageDraw.Draw(im)
    for x in range(-30,736,42):
        d.polygon([(x,0),(x+31,0),(x+90,37),(x+58,37)],fill='#485764');d.line((x+9,7,x+42,26),fill='#e7e3c9',width=2)
    d.rectangle((0,34,736,47),fill='#3c4c59');d.line((0,47,736,47),fill='#aebfb9',width=2)
    for x in range(-3,736,52):
        d.rectangle((x,49,x+50,139),fill='#bbc7c4')
        for y in range(60,140,18):d.line((x,y,x+50,y),fill='#a4b1b1')
    d.rectangle((0,78,736,84),fill='#a6507b');d.line((0,85,736,85),fill='#dff0d5')
    for x in (12,151,315,468,643):
        d.rectangle((x,32,x+13,162),fill='#85989a');d.rectangle((x,33,x+4,158),fill='#cfcebb');d.rectangle((x-2,29,x+15,34),fill='#6b8087')
    d.rectangle((0,151,736,200),fill='#39414d');d.line((0,163,736,163),fill='#a29b96',width=2)
    d.rectangle((0,190,736,227),fill='#aaaca5');d.rectangle((0,190,736,195),fill='#ddbb71')
    for x in range(0,736,6):d.rectangle((x,191,x+2,193),fill='#a38754')
    for x in range(-80,736,46):d.line((x,227,x+21,196),fill='#808e91')
    im.save(out/'baotong_platform.png')
def kerb():
    im=Image.new('RGBA',(94,49));d=ImageDraw.Draw(im)
    d.polygon([(0,39),(65,39),(91,46),(24,46)],fill='#61626c')
    d.rectangle((8,6,11,40),fill='#4a5960');d.rectangle((5,1,27,20),fill=ink);d.rectangle((7,3,25,18),fill='#4c7981')
    d.line((12,16,12,6,18,6,20,8,20,11,13,11),fill='#f1e6b9',width=2)
    for x in (42,57,72):
        d.line((x,40,x,25,x+3,22,x+8,22,x+11,25,x+11,42),fill='#4a5359',width=3)
        d.line((x,38,x,26,x+3,23,x+7,23),fill='#a8b9af',width=1)
    im.save(prop/'curb_cycle_bay.png')
vehicle(True);vehicle(False); road_scene(0);road_scene(1);station();kerb()
def thresholds():
    im=Image.new('RGBA',(112,86));d=ImageDraw.Draw(im)
    # Stair cut into the plaza; dark sealed walls at the sides and diminishing treads underneath a magenta portal.
    d.polygon([(6,49),(100,49),(109,64),(100,76),(14,76),(2,64)],fill='#354758')
    for n in range(6):
        y=51+n*4; inset=7-n
        d.rectangle((9+inset,y,102-inset,y+2),fill=['#556877','#657784','#7e8e92','#95a298','#adb4a5','#c2cab3'][n])
        d.line((9+inset,y+3,102-inset,y+3),fill='#4a606a')
    for a in (4,100):
        d.polygon([(a,22),(a+6,22),(a+6,72),(a,69)],fill='#374e63');d.line((a+2,23,a+2,68),fill='#90afaf',width=2)
    d.polygon([(0,19),(8,6),(102,6),(111,18),(109,25),(1,25)],fill='#473a51')
    d.polygon([(2,17),(10,8),(101,8),(109,17)],fill='#a54c73')
    d.line((5,19,106,19),fill='#e1a5ad',width=2);d.line((4,24,108,24),fill='#6d7d87')
    d.rectangle((44,5,67,22),fill='#5f3554');d.rectangle((47,6,64,20),fill='#ad4b77')
    d.line([(50,10),(53,8),(59,8),(61,10),(60,12),(52,16),(60,16)],fill='#fff0cf',width=2)
    im.save(prop/'line2_stairwell.png')
    im=Image.new('RGBA',(112,79)); d=ImageDraw.Draw(im)
    d.ellipse((4,66,110,78),fill='#655a5e'); d.rectangle((8,25,12,70),fill='#3d5261');d.line((10,28,10,68),fill='#8fa4a1')
    d.rectangle((100,25,104,70),fill='#3d5261');d.line((102,28,102,69),fill='#8fa4a1')
    d.polygon([(0,21),(15,13),(99,13),(111,20),(111,27),(1,27)],fill='#455961');d.line((2,21,108,21),fill='#cfd3b7',width=3)
    d.rectangle((16,29,32,49),fill='#455c68');d.rectangle((18,31,30,42),fill='#d9cc9c');d.line((21,45,29,45),fill='#92b4ab')
    cab=Image.open(R/'assets/art/vehicles/wuchang_cab.png');cab=cab.resize((81,35),Image.Resampling.NEAREST);im.alpha_composite(cab,(24,39))
    im.save(prop/'taxi_shelter.png')
thresholds()
