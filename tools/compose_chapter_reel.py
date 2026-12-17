"""Build seven still chapter plates from the game's own art and painted scenery.

First render the two game landmarks with tools/render_menu_landmarks.gd
into an empty directory. Pass that directory to this script (Pillow).
No UI, captions, titles, or interaction text are baked into the bitmap.
"""
from pathlib import Path
from random import Random
from math import pi, sin, cos, exp
import argparse

from PIL import Image, ImageDraw, ImageOps, ImageColor

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("rendered_models",type=Path)
args=parser.parse_args()
ART=Path(__file__).resolve().parents[1]/"assets/art"
OUT=ART/"backgrounds/chapter_menus"
OUT.mkdir(exist_ok=True)
W,H=640,360
rng=Random(2026128)
N=Image.Resampling.NEAREST


def art(name):
    return Image.open(ART/name).convert("RGBA")


def between(a,b,t):
    return tuple(round(a[k]+(b[k]-a[k])*t) for k in range(3))


def rgb(hex):
    return ImageColor.getrgb(hex)


def gradient(stops):
    """Quantised, dithered two-pixel sky value plane."""
    canvas=Image.new("RGBA",(W,H))
    p=canvas.load()
    for y in range(H):
        lo,hi=next((a,b) for a,b in zip(stops,stops[1:]) if a[0]<=y<=b[0])
        t=(y-lo[0])/(hi[0]-lo[0])
        c=between(rgb(lo[1]),rgb(hi[1]),t)
        for x in range(W):
            dd=2 if (x%2+y%2)%2 else 0
            p[x,y]=tuple(max(0,min(255,(v+dd)//3*3)) for v in c)+(255,)
    return canvas


def crop(name, centre=(.5,.5), shift=0):
    im=ImageOps.fit(art(name),(W,H),method=N,centering=centre)
    if not shift:
        return im
    canvas=Image.new("RGBA",(W,H))
    # Continue the dark left side of the cabin behind the menu column.
    canvas.alpha_composite(ImageOps.mirror(im.crop((0,0,shift,H))),(0,0))
    canvas.alpha_composite(im,(shift,0))
    return canvas


def save(img,name):
    img.convert("RGB").save(OUT/(name+"_menu.png"),optimize=True)


def ridge(im, points, color, y_bottom=220, grain=0, ripple=0):
    d=ImageDraw.Draw(im)
    pts=[]
    for a,b in zip(points,points[1:]):
        for x in range(a[0],b[0],3):
            y=round(a[1]+(b[1]-a[1])*(x-a[0])/(b[0]-a[0]))+rng.randint(-ripple,ripple)
            pts.append((x,y))
    pts.append(points[-1])
    d.polygon(pts+[(pts[-1][0],y_bottom),(pts[0][0],y_bottom)],fill=color)
    if grain:
        for x,y in pts[::2]:
            c=between(rgb(color),rgb("#b6c1a1"),.14)
            d.line((x,y+2,x+4,y+2),fill=c,width=1)


def cloud(im,x,y,w,c,lines=8):
    d=ImageDraw.Draw(im)
    for i in range(lines):
        height=i*2
        length=round(w*(.31+.69*sin(pi*(i+1)/(lines+1))))
        u=x+rng.randrange(-w//5,w//5+1)-length//2
        d.rectangle((u,y+height,u+length,y+height+1),fill=c)


def ripples(im,y,base,hues,count,focus=None):
    d=ImageDraw.Draw(im)
    d.rectangle((0,y,W,H),fill=base)
    for _ in range(count):
        h=rng.randrange(y,min(H-1,y+125))
        scale=(h-y)/140.0
        x=rng.randrange(0,W)
        span=rng.randint(2,max(3,round(22*scale)))
        color=rng.choice(hues)
        d.line((x,h,x+span,h),fill=color,width=1 if scale<.64 else 2)
    if focus:
        for j in range(85):
            h=rng.randrange(y+2,min(H-2,y+111))
            w=int(6+(h-y)/3)
            x=focus+rng.randrange(-w,w)
            d.line((x,h,x+rng.randrange(2,12),h),fill=rng.choice(["#a49e82","#848e79","#9e9990"]))


def foliage(d,x,y,w,h,colors,count):
    for i in range(count):
        a=rng.random()*2*pi
        r=rng.random()**.5
        u=round(x+w*cos(a)*r)
        v=round(y+h*sin(a)*r)
        level=rng.randint(0,2)+(1 if v<y-1 else 0)
        a=rng.randint(2,11)
        d.rectangle((u-a,v,u+2,v+rng.randrange(1,4)),fill=colors[min(len(colors)-1,level)])
        if i%3==0:
            d.line((u-a,v-1,u+1,v-1),fill=colors[min(len(colors)-1,level+1)])


def pine(im,x,y,f,colors):
    d=ImageDraw.Draw(im)
    def pt(u,v):return (round(x+u*f),round(y+v*f))
    d.polygon([pt(u,v) for u,v in [(-11,0),(2,-29),(15,-65),(25,-107),(31,-113),(25,-77),(19,-45),(5,0)]],colors[0])
    for u,v,a,b in [(14,-64,52,-84),(13,-57,-45,-79),(18,-77,52,-104),(23,-92,21,-120),(7,-38,-16,-63)]:
        d.line((pt(u,v),pt(a,b)),fill=colors[0],width=max(2,round(f*4)))
        d.line((pt(a,b),pt(a-15,b-8)),fill=colors[0],width=max(1,round(f*3)))
        u,v=pt(a,b)
        d.ellipse((u-round(17*f),v-round(7*f),u+round(16*f),v+round(4*f)),fill=colors[0])
        foliage(d,u,v,round(25*f),round(6*f),colors,round(45*f))


def willow(im,x,y,f):
    d=ImageDraw.Draw(im)
    def pt(u,v):return (round(x+u*f),round(y+v*f))
    colors=["#213836","#354a37","#526344","#7b8351","#9a9864"]
    d.polygon([pt(u,v) for u,v in [(-14,8),(-3,-58),(10,-100),(29,-133),(69,-151),(90,-150),(54,-135),(28,-110),(18,-51),(5,7)]],"#27322c")
    for a,b in [(-32,-119),(6,-151),(46,-157),(71,-149),(90,-134),(107,-120)]:
        d.line((pt(12,-98),pt(a,b)),fill="#343f31",width=max(2,round(5*f)))
        u,v=pt(a,b)
        foliage(d,u,v,round(37*f),round(11*f),colors,90)
        for _ in range(19):
            u,v=pt(a+rng.randint(-27,27),b+rng.randint(-7,9))
            length=rng.randint(14,45)
            for j in range(length):
                k=round(3*sin(j/18))
                if rng.random()>.22:
                    d.line((u+k,v+j,u+k+1,v+j+1),fill=rng.choice(colors[:4]))


def model(name,width):
    im=Image.open(args.rendered_models/(name+".png")).convert("RGBA")
    bounds=im.getchannel("A").getbbox()
    assert bounds, name
    im=im.crop(bounds)
    return im.resize((width,round(width*im.height/im.width)),N)


def mirror_in_water(im,element,x,y,depth,bg):
    r=ImageOps.flip(element).resize((element.width,depth),N)
    d=Image.new("RGBA",r.size)
    for iy in range(r.height):
        dx=round(sin(iy*1.75)*(2+iy//11))
        row=r.crop((0,iy,r.width,iy+1))
        row.putalpha(row.getchannel("A").point(lambda a: a*max(0.0,.43-iy*.012)))
        if iy%4!=3:
            d.alpha_composite(row,(dx,iy))
    im.alpha_composite(d,(x,y))


def hangzhou():
    im=gradient([(0,"#537a88"),(59,"#759394"),(126,"#b1b4a2"),(183,"#d2c69c"),(359,"#4f7b78")])
    d=ImageDraw.Draw(im)
    d.ellipse((434,63,505,134),fill="#e6c88d")
    for x,y,w in [(492,111,124),(551,55,99),(393,42,91),(323,127,115),(77,53,137)]:
        cloud(im,x,y,w,"#a6b2a1",5)
    ridge(im,[(-3,169),(101,137),(176,142),(249,113),(336,146),(417,147),(503,130),(578,147),(642,120)],"#849386",212,1,2)
    ridge(im,[(-3,181),(64,154),(135,171),(209,153),(277,164),(351,146),(406,179),(501,154),(579,161),(642,152)],"#627b75",205,1,2)
    ridge(im,[(-3,172),(92,168),(157,183),(246,180),(297,190),(401,188),(451,190),(542,184),(642,169)],"#4b6663",207,1,2)
    ripples(im,196,"#668c84",["#71978b","#648985","#82a18e","#91ab99","#587d7a"],650,471)
    d.rectangle((0,198,639,200),fill="#9fae96")
    for i in range(125):
        x=rng.randrange(W)
        z=rng.randint(2,33)
        d.line((x,201+i%9,x+z,201+i%9),fill=rng.choice(["#769688","#8ca695","#7d9e8c"]))
    # Pavilion reads first; the broad stone waterside approach remains behind it.
    hero=model("west_lake_pavilion",165)
    dx=401;bottom=273
    mirror_in_water(im,hero,dx,bottom-1,52,"#6b9288")
    # Jixian's stone footing reaches the shore via a low paved link; carry the
    # wall through to the bank instead of making the building float on water.
    d.polygon([(496,251),(613,231),(640,230),(640,274),(515,283),(489,276)],fill="#6e776c")
    d.polygon([(494,246),(608,225),(639,225),(639,251),(509,269),(487,264)],fill="#a3a48e")
    d.line((515,273,626,252),fill="#d7c7a3",width=2)
    for x in range(515,635,11):
        y=273-(x-515)//4
        d.rectangle((x,y,x+3,y+12),fill="#8f8e7b")
        d.line((x,y,x+1,y+10),fill="#b5ab90")
    im.alpha_composite(hero,(dx,bottom-hero.height))
    d.polygon([(603,246),(625,247),(639,239),(639,359),(542,359),(542,331),(572,316),(589,289)],fill="#354d43")
    for y,x in [(342,542),(327,551),(315,565),(299,580),(287,588),(272,604),(260,612)]:
        d.polygon([(x,y),(x+43,y-9),(x+60,y-6),(x+53,y+2),(x+7,y+6)],fill="#657066")
        d.line((x+9,y,x+43,y-7),fill="#9c9f83",width=2)
    willow(im,624,327,.92)
    for x,y,f in [(583,319,.41),(525,353,.32),(-12,375,1.5)]:
        pine(im,x,y,f,["#273b38","#334b3b","#47634a","#627c52","#879467"])
    return im


def peak(d,x,y,w,h,p):
    outline=[(x-w,y+h),(x-w+12,y+h*.54),(x-w*.7,y+h*.38),(x-w*.51,y+h*.39),
             (x-w*.34,y+h*.12),(x-w*.22,y+h*.07),(x-w*.05,y),(x+w*.09,y+h*.08),
             (x+w*.25,y+h*.11),(x+w*.43,y+h*.36),(x+w*.58,y+h*.29),(x+w*.66,y+h*.5),
             (x+w*.83,y+h*.53),(x+w,y+h)]
    d.polygon(outline,fill=p[1])
    d.polygon(outline[6:]+[(x+w*.44,y+h),(x+w*.25,y+h*.74),(x+w*.1,y+h*.59),
        (x+w*.17,y+h*.38),(x+w*.02,y+h*.30)],fill=p[0])
    d.polygon([outline[1],outline[2],(x-w*.52,y+h*.61),(x-w*.56,y+h),(x-w+6,y+h)],fill=p[0])
    for i in range(34):
        z=rng.randrange(-w+23,w-22)
        n=y+rng.randrange(round(h*.52),round(h*.91))
        color=between(rgb(p[0]),rgb(p[2]),.18+(i%4)*.1)
        xx=x+z
        d.line((xx,n,xx+rng.randint(0,6),n+rng.randint(3,12)),fill=color,width=1)
    d.line((x-w*.32,y+h*.12,x-w*.05,y),fill=p[2],width=2)


def huangshan():
    im=gradient([(0,"#394965"),(91,"#9b8187"),(154,"#dfae95"),(236,"#c4c7bf"),(359,"#a9bec1")])
    d=ImageDraw.Draw(im)
    d.ellipse((427,78,484,135),fill="#ffe2ad")
    for x,y,w in [(318,109,125),(511,140,176),(589,96,101),(43,134,173),(177,150,138)]:
        cloud(im,x,y,w,"#d4ada3",5)
    # Preserve the in-game dawn skyline as the distant ridge through the haze.
    skyline=art("backgrounds/huangshan_dawn.png").crop((0,41,980,128)).resize((W,57),N)
    mask=Image.new("L",skyline.size,0)
    md=ImageDraw.Draw(mask)
    for y in range(skyline.height):
        val=int(112*max(0,1-abs(y-28)/29))
        md.line((0,y,W-1,y),fill=val)
    skyline.putalpha(mask)
    im.alpha_composite(skyline,(0,149))
    for x,y,w,h in [(130,151,86,122),(231,160,55,105),(352,144,67,120),(501,156,92,135),(584,126,84,147)]:
        peak(d,x,y,w,h,["#7a8c96","#8b969b","#b8b6a7"])
    for _ in range(40):
        y=rng.randrange(190,274)
        x=rng.randrange(W)
        cloud(im,x,y,rng.randrange(32,152),rng.choice(["#c0c9c3","#b6c4c4","#ced1c7","#c6d1ce"]),rng.randrange(3,6))
    peak(d,514,117,112,179,["#4f6779","#6e7d84","#a4a59e"])
    peak(d,590,195,107,182,["#344958","#4a6168","#7d8a88"])
    peak(d,39,224,86,170,["#405460","#5d6f78","#94a2a1"])
    for _ in range(37):
        cloud(im,rng.randrange(62,570),rng.randrange(251,344),rng.randrange(29,122),rng.choice(["#aebfc1","#b8c8c9","#cad5d2","#c5d1cf"]),rng.randrange(3,7))
    d.polygon([(640,218),(606,249),(612,260),(563,285),(552,306),(480,322),(479,345),(434,360),(640,360)],fill="#2d434e")
    pine(im,579,334,1.17,["#243a40","#344d4e","#476460","#65786d","#8c8a73"])
    pine(im,506,343,.43,["#2b3f45","#3b564f","#4b6760","#6e8573"])
    return im


def brick(d,box,colors,wide=21,tall=8):
    x,y,u,v=box
    d.rectangle(box,fill=colors[0])
    for j in range(0,v-y,tall):
        phase=wide//2 if j//tall%2 else 0
        for i in range(-phase,u-x,wide):
            left,top=max(x,x+i),y+j
            right,low=min(u,x+i+wide-2),min(v,y+j+tall-2)
            d.rectangle((left,top,right,low),fill=rng.choice(colors[1:4]))
            d.line((left,top,right,top),fill=colors[4])
            for k in range(2):
                dx=rng.randint(left,right)
                dy=rng.randint(top,low)
                d.line((dx,dy,min(right,dx+3),dy),fill=rng.choice(colors[1:4]))


def glaze(d,x,y,w,h,tall=False):
    # Curving cobalt vines, a pale lit side, and rounded pottery mouths.
    d.ellipse((x-w-3,y-4,x+w+5,y+3),fill="#312731")
    profile=[(x-w//2,y),(x-w,y-h//3),(x-w+1,y-h//2),(x-w//2,y-h+4),(x-w//2,y-h),
             (x+w//2,y-h),(x+w//2,y-h+3),(x+w-1,y-h//2),(x+w,y-h//3),(x+w//2,y)]
    if tall:
        profile[3]=(x-w//3,y-h+9)
        profile[4]=(x-w//3,y-h)
        profile[5]=(x+w//3,y-h)
        profile[6]=(x+w//3,y-h+9)
    d.polygon(profile,fill="#b6b7ad")
    d.polygon([profile[0],profile[1],profile[2],profile[3],(x,y-h+5),(x+w//8,y-4)],fill="#e7deb8")
    d.ellipse((profile[4][0],y-h-2,profile[5][0],y-h+2),fill="#dfd8b8",outline="#8c978f")
    d.ellipse((profile[4][0]+2,y-h-1,profile[5][0]-2,y-h+1),fill="#586673")
    for dy in [4,-2]:
        d.arc((x-w+1,y-h//2+dy-7,x+w-1,y-h//2+dy+3),0,180,fill="#4c6e91",width=1)
    for i in range(-w+4,w-3,4):
        j=y-h//2+round((1-(i/w)**2)*3)
        d.line((x+i,j-5,x+i+2,j+2),fill="#4b7096")
        if i%3:
            d.ellipse((x+i-2,j-1,x+i+1,j+1),fill="#6d91a7")
    d.line((x-w//2,y-h+6,x-w+3,y-h//3-1),fill="#f3e8c4",width=1)


def jingdezhen():
    im=gradient([(0,"#352c36"),(172,"#52404a"),(250,"#4f3e40"),(359,"#423640")])
    d=ImageDraw.Draw(im)
    brick(d,(245,35,639,250),["#473939","#694e48","#614945","#60444a","#7a5c4e"],24,10)
    brick(d,(0,58,276,253),["#38303b","#5a4542","#543f41","#4f3c41","#685049"],26,11)
    for x in [41,142,265,625]:
        d.rectangle((x,4,x+7,278),fill="#30272f")
        d.rectangle((x+4,12,x+11,222),fill="#654744")
        d.line((x+4,14,x+4,224),fill="#836455",width=2)
        d.polygon([(x-6,234),(x+16,234),(x+27,258),(x-11,263)],fill="#4f4042")
    for i,p in enumerate([[(0,12),(306,56),(644,44),(640,55),(290,68),(0,27)],[(0,38),(271,78),(641,67),(643,79),(267,90),(0,52)]]):
        d.polygon(p,fill=["#372934","#49353c"][i])
        d.line((p[0][0],p[0][1]+3,p[1][0],p[1][1]+3,p[2][0],p[2][1]+3),fill="#77504a",width=2)
    for i,xx in enumerate([265,289,315]):
        d.rectangle((xx,103,xx+14,166),fill="#724e4c")
        d.rectangle((xx+2,106,xx+12,163),fill="#947e78")
        d.rectangle((xx+4,111,xx+10,151),fill="#a88e73")
        for y in range(119,163,10):
            d.line((xx+1,y,xx+14,y),fill="#604a4c")
    # Native charcoal/brick strip from the chapter's actual ceramics atlas colors.
    for j in range(7):
        y=232+j*16
        for x in range(-j*12,640,48+j*4):
            tone=rng.choice(["#66504a","#6d5550","#715650","#735850","#66504e"])
            points=[(x,y),(x+47+j*4,y),(x+57+j*4,y+15),(x+9,y+15)]
            d.polygon(points,fill=tone)
            d.line((x,y,x+46+j*4,y),fill="#826a5e")
            d.line((x+9,y+15,x+57+j*4,y+15),fill="#3c3035")
    # A tapered egg kiln, wider at the fire mouth, set back toward the flue.
    mouth=(483,222)
    profile=[(352,232),(355,179),(373,136),(398,111),(437,91),(478,90),(531,116),
        (568,151),(587,185),(601,231),(595,250),(353,250)]
    d.polygon([(x+12,y+13) for x,y in profile],fill="#463338")
    d.polygon(profile,fill="#754942")
    d.polygon([(353,225),(355,179),(373,136),(398,111),(437,91),(478,90),(520,116),
        (488,127),(453,147),(420,180),(413,225)],fill="#99684f")
    d.polygon([(406,246),(426,171),(451,141),(484,133),(519,149),(556,189),(562,240),(550,251)],fill="#92614c")
    for i in range(25):
        y=108+i*5
        span=int(120*sin((.35+i*.025)*pi))
        x=int(480+i*.13)
        d.line((x-span,y,x+span+5,y),fill="#775047")
        for u in range(x-span+rng.randint(3,13),x+span,13):
            d.line((u,y,u-1,y+4),fill="#8e5b4e")
    d.ellipse((424,145,545,249),fill="#4c2f36")
    d.rectangle((424,190,545,247),fill="#4c2f36")
    for i in range(17):
        ang=pi*i/16
        x=round(484+62*cos(ang));y=round(209-62*sin(ang))
        d.polygon([(x-4,y-2),(x+5,y-5),(x+8,y+3),(x-5,y+7)],
                  fill=["#d39a64","#a56c50","#bd8056"][i%3])
        d.line((x-4,y-3,x+5,y-6),fill="#e2a66c")
    for y in [207,220,234]:
        for x in [416,544]:
            d.rectangle((x-3,y,x+7,y+11),fill="#884f43")
            d.line((x-3,y,x+7,y),fill="#bb8053")
    d.ellipse((431,161,537,239),fill="#422d34")
    for j,col in enumerate(["#632f35","#823335","#af4937","#d9663d","#e58b4d","#f5af61","#f5d081"]):
        y=233-j*3
        d.ellipse((436+j*5,y-28+j*2,532-j*6,y+13),fill=col)
    for j in range(20):
        x=rng.randint(439,529);y=rng.randint(216,241)
        h=rng.randrange(3,20)
        d.polygon([(x-4,y),(x+4,y),(x+1,y-h*.68),(x-3,y-h)],fill=rng.choice(["#efab5b","#f8cf7b","#c96141","#f7e097"]))
    for i in range(136):
        x=rng.randrange(312,627);y=rng.randrange(180,347)
        dist=abs(x-483)+abs(y-231)
        if dist<96 and (i%3 or y>243):
            d.line((x,y,x+rng.randint(1,7),y),fill=rng.choice(["#a46850","#c78558","#946352"]))
    # Foreground shelf and throwing table. High-contrast blue and white glaze
    # makes this a porcelain room rather than a generic orange furnace.
    for y in [118,170,223]:
        d.polygon([(24,y-5),(211,y-9),(248,y-2),(248,y+7),(24,y+11)],fill="#534047")
        d.line((31,y-4,238,y),fill="#8e6452",width=2)
        for x in range(44,214,28):
            glaze(d,x,y-4,rng.randint(7,13),rng.randint(18,37),True)
    for x in [34,225]:
        d.rectangle((x,112,x+9,243),fill="#60474a")
        d.line((x+1,114,x+1,242),fill="#9c6e59")
    d.polygon([(255,279),(325,264),(461,278),(445,294),(242,303)],fill="#a2795d")
    d.polygon([(243,303),(445,294),(446,315),(243,326)],fill="#593f42")
    d.polygon([(244,316),(254,317),(251,359),(236,359)],fill="#65494a")
    d.polygon([(426,317),(439,314),(445,359),(432,359)],fill="#65494a")
    d.line((250,301,441,292),fill="#d0a175",width=2)
    for x,y,w,h in [(320,285,22,47),(361,287,16,35),(401,288,25,20),(279,293,14,28)]:
        glaze(d,x,y,w,h,h>25)
    d.polygon([(573,309),(612,285),(639,286),(640,360),(557,360)],fill="#503841")
    for x,y,w,h in [(615,324,25,54),(589,338,15,34),(638,340,22,40)]:
        glaze(d,x,y,w,h,h>30)
    for _ in range(50):
        x=rng.randint(436,529);y=rng.randrange(126,248)
        if rng.random()<exp(-(227-y)/50):
            d.line((x,y,x+1,y-1),fill=rng.choice(["#e3a66b","#ffcb78","#cc7d52"]))
    return im


def wuhan():
    im=gradient([(0,"#4d5780"),(74,"#7a7395"),(132,"#bc8890"),(191,"#e3ab89"),(225,"#c99184"),(359,"#637382")])
    d=ImageDraw.Draw(im)
    d.ellipse((356,77,432,153),fill="#ffd29a")
    for x,y,w in [(470,121,138),(509,83,96),(195,76,110),(347,141,137),(535,153,149)]:
        cloud(im,x,y,w,"#d4a2a1",6)
    ridge(im,[(-2,217),(94,155),(171,159),(217,169),(301,166),(360,189),(431,169),(514,178),(621,141),(642,141)],"#9b8896",221,1,2)
    ridge(im,[(-2,205),(112,198),(169,186),(214,198),(292,181),(398,199),(447,191),(509,184),(578,188),(642,177)],"#7e8298",223,1,2)
    ripples(im,207,"#8793a2",["#9a9cab","#998e9c","#a5a09d","#b0a1a6","#7d8c9e"],610,392)
    # Low skyline, then the steel/stone bridge silhouette left of the hero.
    for i in range(63):
        x=rng.randint(0,622);h=rng.randint(4,26);w=rng.randint(4,15)
        d.rectangle((x,208-h,x+w,207),fill=rng.choice(["#65738a","#6e7891","#798096"]))
        if i%3:
            d.line((x+2,205-h,x+2,202),fill="#8f8b93")
    d.line((18,214,323,206),fill="#596879",width=3)
    d.line((21,220,321,212),fill="#66717d",width=4)
    for x in [49,125,200,276]:
        d.rectangle((x,215,x+6,233-(x//70)),fill="#616a7d")
        for j in range(6):
            u=x+13+j*9
            d.line((u-4,213,u+4,220),fill="#697887")
    for x,y,s in [(201,247,14),(337,233,9),(63,257,18)]:
        d.line((x-s,y+2,x+s,y+2),fill="#b8a4a0",width=2)
        d.polygon([(x-s,y),(x+s,y),(x+s-4,y+4),(x-s+5,y+4)],fill="#596a7c")
        d.rectangle((x-3,y-4,x+4,y),fill="#968a81")
    d.polygon([(640,221),(580,238),(544,232),(495,244),(431,241),(409,263),(379,274),(350,314),(317,360),(640,360)],fill="#555e62")
    d.polygon([(640,238),(593,246),(571,252),(514,252),(490,263),(436,260),(418,278),(398,280),(358,313),(352,324),(640,324)],fill="#626a61")
    for i in range(27):
        x=rng.randint(397,652);y=rng.randint(250,310)
        foliage(d,x,y,rng.randrange(12,23),rng.randrange(5,13),["#424e4d","#526052","#626d59","#777c62"],40)
    hero=model("yellow_crane_tower",207)
    im.alpha_composite(hero,(410,285-hero.height))
    # Lit terraces step down the hill; keep the timber silhouette unblocked.
    for j in range(5):
        x=433-j*6;y=282+j*6
        d.polygon([(x,y),(x+150+j*9,y),(x+147+j*9,y+4),(x-3,y+4)],fill="#8c8071")
        d.line((x,y,x+149+j*9,y),fill="#b1a18a")
    for x,y,f in [(615,336,1.07),(384,357,.76),(16,360,1.19)]:
        pine(im,x,y,f,["#343e49","#46534e","#55654f","#657363","#888369"])
    return im


save(crop("cinematics/arrival/pudong_window_night.png",shift=112),"pudong")
save(crop("backgrounds/shanghai_menu.png",shift=32),"shanghai")
save(crop("cinematics/suzhou/pingjiang_entrance.png",shift=43),"suzhou")
save(hangzhou(),"hangzhou")
save(huangshan(),"huangshan")
save(jingdezhen(),"jingdezhen")
save(wuhan(),"wuhan")
