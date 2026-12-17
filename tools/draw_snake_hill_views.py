"""Original nearest-neighbour Wuhan landscape plates. Geometry is fictional/compressed."""
from pathlib import Path
from PIL import Image, ImageDraw
import random

OUT=Path(__file__).resolve().parents[1]/'assets/art/backgrounds'
OUT.mkdir(parents=True,exist_ok=True)
rng=random.Random(1985)

def gradient(draw,w,h,c0,c1):
    for y in range(h):
        k=y/max(1,h-1)
        draw.line((0,y,w-1,y),tuple(round(a+(b-a)*k) for a,b in zip(c0,c1)))

def ridge(draw, w, h, samples, color):
    draw.polygon([(x,round(y)) for x,y in samples]+[(w,h),(0,h)],fill=color)

def view(name,w,h,bridge,high):
    im=Image.new('RGB',(w,h))
    d=ImageDraw.Draw(im)
    gradient(d,w,h,(116,167,182),(235,205,155))
    # A warm, broken morning cloud bank, not a repeated strip.
    for cx,cy,rx in ((42,17,60),(167,22,44),(301,10,51),(435,28,59),(614,14,50),(762,26,59),(953,15,52)):
        cx=round(cx*w/512)%w
        for i in range(9):
            x=cx+i*max(7,rx//7)+rng.randrange(-4,4)
            y=cy+rng.randrange(-6,5)
            d.polygon(((x-10,y+1),(x-5,y-2),(x+5,y-2),(x+10,y),(x+13,y+2),(x+7,y+4),(x-9,y+3)),fill=rng.choice(['#dfd6b9','#ecdabf','#e4d8bf','#d3d0b6']))
    low=round(h*0.51)
    ridge(d,w,h,[(0,low-8),(w*.12,low-18),(w*.27,low-12),(w*.39,low-22),(w*.56,low-10),(w*.69,low-18),(w*.83,low-8),(w,low-20)],'#8fa8aa')
    ridge(d,w,h,[(0,low+4),(w*.07,low-7),(w*.22,low-1),(w*.44,low+2),(w*.63,low-4),(w*.92,low-8),(w,low-2)],'#789b9f')
    # Downriver city deliberately low-contrast against the foreground.
    x=0
    while x<w:
        b=rng.randrange(3,11)
        k=rng.randrange(3,18) if rng.random()<.8 else rng.randrange(16,23)
        y=low+5-k+round(4*x/w)
        d.rectangle((x,y,x+b,low+6),fill=rng.choice(['#8d9b9a','#799399','#91a1a0','#929e9a']))
        if k>=8:
            for xx in range(x+2,x+b,3):
                for yy in range(y+2,low+4,4):
                    d.point((xx,yy),fill='#c1b8a2')
        x+=b+rng.randrange(1,5)
    water_top=low+6
    d.polygon(((0,water_top),(w,water_top),(w,h),(0,h)),fill='#769c9d')
    for i in range(105):
        x=rng.randrange(w)
        y=rng.randrange(water_top,h)
        d.line((x,y,min(w-1,x+rng.randrange(3,18)),y),fill=rng.choice(['#719796','#87aaa5','#9db8ab','#9cb5a6']))
    x0,x1,y0,y1=bridge
    col='#776b60'
    # Wuhan Yangtze River Bridge is a multi-span steel truss, not cable stayed.
    d.line((x0,y0,x1,y1),fill='#524f49',width=3)
    for k in range(9):
        xa=round(x0+(x1-x0)*k/9); ya=round(y0+(y1-y0)*k/9)
        xb=round(x0+(x1-x0)*(k+1)/9);yb=round(y0+(y1-y0)*(k+1)/9)
        d.line((xa,ya-6,xb,yb-6),fill=col,width=2)
        d.line((xa,ya,xb,yb-6),fill='#6e6258')
        d.line((xa,ya-6,xb,yb),fill='#89786a')
        if k%2==0:
            d.line((xa,ya,xa,ya+10),fill='#847d70',width=3)
            d.line((xa-2,ya+10,xa+2,ya+10),fill='#667f7c',width=2)
    ridge(d,w,h,[(0,h-10),(w*.14,h-18),(w*.32,h-12),(w*.51,h-7),(w*.74,h-10),(w,h-26)],'#62795e')
    ridge(d,w,h,[(0,h-4),(w*.14,h-10),(w*.32,h-3),(w*.51,h-1),(w*.74,h-3),(w,h-15)],'#4f6858')
    for i in range(90):
        x=rng.randrange(w)
        y=h-rng.randrange(2,13)
        if x>w*.84:y-=rng.randrange(3,12)
        rx=rng.randrange(3,10);ry=rng.randrange(2,6)
        d.polygon(((x-rx,y),(x-rx+2,y-ry),(x,y-ry-1),(x+rx-1,y-ry+1),(x+rx,y),(x+rx-2,y+ry),(x-rx+2,y+ry)),fill=rng.choice(['#546b52','#677b5e','#728161','#5b7458','#6d7c55']))
    im.resize((w*2,h*2),Image.Resampling.NEAREST).save(OUT/name,optimize=True)

view('snake_hill_yangtze.png',512,75,(5,50,214,63),False)
view('yellow_crane_overlook.png',448,70,(20,56,264,45),True)

def landscape_props():
    im=Image.new('RGBA',(192,192))
    d=ImageDraw.Draw(im)
    for cell, shades in enumerate((
        ('#526652','#61795a','#78815e','#8b9163','#4b6252'),
        ('#717c4d','#8e8a4d','#b49b59','#c3ad60','#635d47'),
        ('#884c38','#a65e3e','#bd744b','#d08b55','#6b4b3e'),
    )):
        x0=cell*64
        d.ellipse((x0+11,78,x0+54,91),fill=(34,43,37,88))
        d.polygon([(x0+24,88),(x0+28,70),(x0+32,34),(x0+36,31),(x0+36,63),(x0+42,86),(x0+36,89)],fill='#5e5143')
        d.line((x0+29,84,x0+33,62,x0+35,45),fill='#91816a',width=2)
        for x,y in ((13,56),(18,48),(23,32),(30,22),(36,20),(46,28),(54,44),(44,57),(33,55),(23,61),(30,37)):
            x+=x0
            d.line((x0+34,72,x0+33,58,x,y),fill='#685645',width=3)
            u=rng.randrange(9,14);v=rng.randrange(5,10)
            d.polygon([(x-u,y+2),(x-u+3,y-v+2),(x-3,y-v),(x+5,y-v-1),(x+u-1,y-v+3),(x+u,y+2),(x+u-3,y+v-1),(x-5,y+v),(x-u+2,y+v-2)],fill=shades[0])
            for j in range(20):
                xx=x+rng.randrange(-u+2,u-1);yy=y+rng.randrange(-v+2,v-1)
                c=rng.choice(shades)
                if j%3==0:d.line((xx,yy,xx+3,yy),fill=c)
                else:d.polygon([(xx-1,yy),(xx,yy-1),(xx+2,yy),(xx+3,yy+2),(xx,yy+2)],fill=c)
    # Native modular summit railing and corner post, repeated along its blocked edge.
    for x0 in (0,64,128):
        d.rectangle((x0,117,x0+63,123),fill='#4e5e57')
        d.rectangle((x0,116,x0+63,119),fill='#a09f84')
        d.rectangle((x0,135,x0+63,140),fill='#746b53')
        for local in (7,18,29,40,51):
            d.polygon([(x0+local,121),(x0+local+4,122),(x0+local+9,133),(x0+local+6,136)],fill='#7b7261')
            d.polygon([(x0+local+10,121),(x0+local+12,122),(x0+local+4,134),(x0+local+1,135)],fill='#998772')
        if x0!=64:
            side=x0+(2 if x0==0 else 54)
            d.rectangle((side,105,side+7,140),fill='#7b5947')
            d.line((side+1,105,side+1,139),fill='#a37c5f',width=2)
            d.rectangle((side-1,105,side+8,109),fill='#8a755e')
    (OUT.parent/'props').mkdir(exist_ok=True)
    im.save(OUT.parent/'props'/'snake_hill_natural.png',optimize=True)

landscape_props()

def crane_medallion():
    im=Image.new('RGBA',(160,94));d=ImageDraw.Draw(im)
    d.ellipse((2,4,157,91),fill='#93856c',outline='#5d5c50',width=2)
    d.ellipse((6,7,153,87),fill='#b69f77',outline='#d3ba89',width=2)
    d.ellipse((12,13,147,81),fill='#b0a389',outline='#8d8067',width=1)
    for k in range(26):
        import math
        a=math.tau*k/26
        x=80+round(math.cos(a)*65);y=47+round(math.sin(a)*29)
        d.line((x,y,x+(1 if k%2 else 2),y),fill='#c4af83')
    # Stylized pair of flights above engraved Yangtze ribbons; no lesson answer baked into art.
    for shift,drop in ((0,2),(29,10)):
        x=45+shift;y=39+drop
        d.polygon([(x-9,y+5),(x+9,y+2),(x+17,y-6),(x+28,y-4),(x+36,y-13),(x+45,y-14),
                   (x+37,y-11),(x+30,y+1),(x+20,y+8),(x+7,y+12),(x-11,y+12),(x-20,y+16),(x-15,y+8)],fill='#d9cdae')
        d.polygon([(x+6,y+6),(x+1,y-4),(x-16,y-18),(x-13,y-19),(x+2,y-12),(x+17,y+4),(x+10,y+10)],fill='#e1d6b8')
        d.line((x-16,y-18,x+3,y-8,x+10,y+3),fill='#746f60',width=2)
        d.polygon([(x+9,y+8),(x+25,y+11),(x+20,y+16),(x+12,y+13),(x+4,y+10)],fill='#6f6858')
        d.point((x+37,y-13),fill='#775544')
    d.line([(22,65),(39,63),(61,66),(86,64),(106,66),(131,63)],fill='#777868',width=2)
    d.line([(33,72),(54,70),(79,73),(100,70),(117,71)],fill='#8b886f')
    im.save(OUT.parent/'props'/'yellow_crane_terrace_medallion.png',optimize=True)

crane_medallion()
