"""Draw the native Yuzhong prop sheet from scratch, one editor-sized 3x3 cell per item.

Bottom-centre is the foot of each item. The scenes use regions, not a baked
street illustration. Preserves exact pixel edges at the native 640x360 camera.
"""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

DEST = Path(__file__).resolve().parents[2] / 'assets/art/props/chongqing_streets/yuzhong.png'
CELL = 96
sheet = Image.new("RGBA", (CELL*6, CELL*5))
INK = "#252b37"
SHADOW = (26, 24, 40, 96)


def cell(index, painter, *args):
    tile = Image.new('RGBA', (CELL,CELL))
    painter(ImageDraw.Draw(tile), Random(27844+index), *args)
    sheet.paste(tile, (index%6*CELL,index//6*CELL))


def leaves(d,r,x,y,c,radius):
    # Dark underside, broad folded sprays and separate small pixels of light.
    for i in range(radius*2):
        dx = r.randint(-radius, radius)
        dy = r.randint(-radius//2, radius//2)
        a, b = x+dx, y+dy
        sz = r.randint(2,5)
        j = min(3,max(0,1 + (a<x) - (dy*4//radius)))
        d.polygon([(a-sz,b+1),(a,b-2),(a+sz,b-1),(a+sz-2,b+2),(a,b+3)],c[j])
        d.line((a-sz+1,b,a+1,b-2),c[j+1])
        d.point((a+sz-1,b+2),c[r.choice([1,2,4])])


def fig(d,r,night=False,spread=0):
    c = (["#182b40","#203c51","#295561","#427068","#739376"] if night else
         ["#1d423f","#265549","#397353","#669354","#9db963"])
    bark = ["#232338","#453344","#785239"] if night else ["#302939","#634d42","#aa8050"]
    d.ellipse((23,89,78,95),SHADOW)
    for i in range(13):
        x,y=r.randint(20,74),r.randint(23,50)
        d.ellipse((x-14,y-13,x+13,y+12),c[0])
    for branch in [[(47,90),(50,64),(42,42)],[(51,69),(70,49),(69,38)],[(48,73),(31,56),(21,49)],[(52,90),(45,73),(58,45)]]:
        for i,w in enumerate([7,4,1]):
            d.line([(x-i+1,y) for x,y in branch],bark[i],width=w)
    for x,y,k in [(19,47,11),(66,31,13),(72,51,12),(37,44,15),(27,24,11),
                  (51,14,13),(69,21,9),(18,34,8),(48,29,16),(56,50,12),(34,33,12)]:
        xx=x+r.randint(-spread,spread)
        yy=y+r.randint(-spread,spread)
        leaves(d,r,xx,yy,c,k)
    d.rectangle((32,86,65,92),INK)
    d.rectangle((34,87,63,90),"#6b676e" if night else "#847b68")
    d.line((33,86,64,86),"#caba91" if not night else "#9393a0")
    d.line((34,89,51,89),"#b4a88c" if not night else "#777686")


def trough(d,r,night=False):
    d.ellipse((7,89,89,95),SHADOW)
    d.rectangle((11,82,85,92),INK)
    d.rectangle((13,83,83,90),"#674448" if night else "#7b5a45")
    d.line((13,84,83,84),"#b57c54")
    for x in range(18,83,17):
        d.line((x,83,x,90),"#493a38")
    for x in range(18,85,14):
        leaves(d,r,x,78,["#223b43","#2d5547","#34755c","#5e8a56","#9ca762"],9)
        for _ in range(5):
            a,b = x+r.randint(-7,5),76+r.randint(-7,2)
            d.rectangle((a,b,a+2,b+1),r.choice(["#e8896c","#e3b94e","#d25549"]))
            d.point((a,b-1),"#ffe497")


def lamp(d,r,night=False):
    d.ellipse((37,91,63,95),SHADOW)
    d.rectangle((44,88,52,92),INK)
    d.rectangle((46,21,50,89),INK)
    d.line((47,24,47,88),"#80726c")
    for y in [21,32,73,83]:
        d.rectangle((45,y,51,y+1),"#aa7b44")
    d.rectangle((36,10,60,11),INK)
    d.polygon([(35,9),(43,6),(48,1),(53,6),(61,9)],INK)
    d.line([(35,8),(48,5),(60,8)],"#927157")
    d.rectangle((39,11,57,27),INK)
    d.rectangle((41,12,55,25),"#ffa356" if night else "#bea77b")
    d.rectangle((42,13,54,23),"#ffe294" if night else "#ecd1a3")
    d.line((43,14,43,23),"#fff7bf")
    for x in (45,51):
        d.line((x,11,x,26),"#935443")
    d.rectangle((37,27,59,28),INK)


def lantern(d,x,y,scale=1):
    w=6*scale
    d.line((x,y-12*scale,x,y+13*scale),INK,width=2)
    d.ellipse((x-w-1,y-w-2,x+w+1,y+w+3),INK)
    d.ellipse((x-w,y-w-1,x+w,y+w+2),"#a23a34")
    d.ellipse((x-w+1,y-w,x+w-3,y+w),"#ec7041")
    d.ellipse((x-w+3,y-w+2,x,y+w-2),"#ffc660")
    for dy in (-w-1,w+2):
        d.line((x-3,y+dy,x+3,y+dy),"#f6af5e")
    d.line((x,y+w+3,x,y+w+8),"#ef7d40",width=2)


def festoon(d,r):
    d.line([(0,62),(20,67),(48,70),(76,67),(95,62)],INK,width=2)
    for x,y in [(12,76),(48,81),(83,76)]:
        lantern(d,x,y)


def cart(d,r,style=0):
    canvas, stripe = [("#b24232","#ef7d3d"),("#256459","#659075"),("#986441","#eda849")][style]
    d.ellipse((7,89,94,95),SHADOW)
    d.rectangle((10,42,84,89),INK)
    d.rectangle((13,48,81,86),"#624033")
    d.rectangle((16,48,78,69),"#372e32")
    for x in (13,79):
        d.rectangle((x,43,x+2,80),"#b7794d")
    for x in range(16,77,11):
        d.rectangle((x,75,x+8,85),"#825038")
        d.line((x,76,x,84),"#aa7042")
    d.rectangle((7,69,88,73),INK)
    d.line((8,70,87,70),"#e9b26f")
    for x in (22,74):
        d.ellipse((x-5,84,x+5,94),INK)
        d.ellipse((x-2,87,x+2,91),"#b18e65")
    d.polygon([(4,46),(13,30),(82,30),(91,46),(91,52),(4,52)],INK)
    d.polygon([(6,45),(14,31),(81,31),(89,45)],canvas)
    for x in range(6,88,7):
        d.line((x,45,round(48+(x-48)*.80),32),stripe,width=2)
        d.rectangle((x,46,x+5,50),stripe if x%2 else canvas)
        d.line((x,47,x+5,47),"#f1b871")
    d.line((13,31,82,31),"#edb35c")
    lantern(d,12,61)
    for x in (32,50,68):
        d.rectangle((x-8,64,x+7,69),"#a1693e")
        d.line((x-8,65,x+7,65),"#e2a456")
        for j in range(12):
            px,py=x+r.randint(-6,5),r.randint(59,64)
            d.ellipse((px,py,px+2,py+2),r.choice([["#ffab5b","#d72826"],["#72964e","#c3bc51"],["#eab474","#ffe2a6"]][(x//18+style)%3]))


def sedan(d,r,night=False,white=False):
    paint,top,under=(("#9eafba","#e6e3d8","#676774") if white else
                     ("#d87932","#ffc145","#a13e2a") if night else ("#eda934","#ffdb5a","#ac5532"))
    d.ellipse((1,86,95,95),SHADOW)
    body=[(2,72),(18,68),(31,55),(59,55),(76,67),(90,70),(94,75),(92,86),(3,86)]
    d.polygon(body,paint,outline=INK,width=2)
    d.polygon([(22,68),(32,57),(57,57),(71,68)],"#243347")
    d.polygon([(25,66),(33,58),(43,58),(43,66)],"#537589")
    d.polygon([(48,66),(48,58),(57,58),(66,66)],"#69858d")
    d.line((17,68,87,69),top)
    d.line((4,75,92,75),top)
    d.line((4,80,92,80),under,width=2)
    d.line((45,68,45,81),under)
    d.line((39,71,42,71),INK)
    d.line((65,71,68,71),INK)
    for x in (19,75):
        d.ellipse((x-7,77,x+7,91),INK)
        d.ellipse((x-3,81,x+3,87),"#87929b")
        d.line((x-2,82,x+2,82),"#d3d1bc")
    d.rectangle((3,71,9,74),"#d4433d")
    d.rectangle((86,72,91,74),"#fff2a2")
    if not white:
        d.rectangle((37,51,51,55),INK)
        d.rectangle((38,52,50,54),"#9adcd0")
        for x in range(40,50,3): d.point((x,53),INK)
    if night:
        d.line((86,79,93,79),"#ffc275")


def station(d,r):
    for x in (18,76):
        d.rectangle((x,84,x+3,92),INK)
    d.rectangle((11,70,85,85),INK)
    d.rectangle((12,71,84,79),"#468081")
    d.rectangle((11,81,85,85),"#6f9b98")
    for x in range(13,85,18):
        d.line((x,71,x,84),INK)
    d.line((12,71,84,71),"#b5cec1")
    d.line((12,81,84,81),"#bdd4c0")
    d.line((11,85,85,85),INK)


def stall(d,r):
    d.rectangle((6,66,89,91),INK)
    d.rectangle((8,68,87,89),"#784638")
    for x in range(8,84,10):
        d.line((x,71,x,88),"#a76c42")
        d.line((x+8,71,x+8,87),"#412e2f")
    d.rectangle((3,65,92,70),INK)
    d.line((4,66,91,66),"#edb874",width=2)
    for x in [18,38,58,78]:
        d.rectangle((x-8,55,x+8,64),"#97653c")
        d.line((x-8,56,x+8,56),"#f1be66")
        for j in range(7):
            dx,dy=x+r.randrange(-7,5),r.randint(49,55)
            d.ellipse((dx,dy,dx+4,dy+4),r.choice([["#b54035","#dc7042"],["#86a247","#b9b154"],["#ffdc9d","#dea669"]][x%3]))


def bowls(d,r):
    for x,y in [(24,81),(42,89),(63,82),(79,89)]:
        for i in range(r.randint(1,3)):
            v=y-i*5
            d.ellipse((x-9,v-5,x+9,v+4),INK)
            d.ellipse((x-8,v-5,x+8,v+2),"#c5ced6")
            d.line((x-6,v+1,x+6,v+1),"#4f769a")
            d.ellipse((x-7,v-5,x+7,v-1),"#f2e3ba")
            d.line((x-4,v-2,x+3,v-5),"#cd663f")


def pendent(d,r):
    d.line((47,5,47,58),"#38262c",2)
    lantern(d,47,64,2)


def reflection(d,r,tone):
    for i in range(65):
        dy = r.randrange(32)
        x=48+r.randrange(-18,18)+r.randrange(-dy//2,dy//2+1)
        width = r.randint(1,14)
        d.line((x,63+dy,x+width,63+dy),r.choice(tone)+(r.randint(68,196),))


for i in range(4): cell(i,fig,i>=2,2+i%2*3)
cell(4,trough,False)
cell(5,trough,True)
cell(6,lamp,False)
cell(7,lamp,True)
cell(8,festoon)
for n in range(3): cell(9+n,cart,n)
for n in range(4): cell(12+n,sedan,n>=2,n%2==1)
cell(16,station)
cell(17,stall)
cell(18,bowls)
cell(19,pendent)
cell(20,reflection,[(249,167,90),(246,125,68),(255,223,138)])
cell(21,reflection,[(94,143,179),(124,219,229),(198,219,231)])



def hotpot(d,r):
    # A nine-cell pot for the table interaction. All pieces drawn at 1x.
    d.ellipse((5,40,90,87),SHADOW)
    for x in (1,80):
        d.rounded_rectangle((x,45,x+14,56),radius=3,outline="#d79958",width=3)
    d.ellipse((8,31,87,82),INK)
    d.ellipse((9,28,86,79),"#7f4936")
    d.rectangle((9,43,86,58),"#804232")
    for x in (14,16,22,59,75,82): d.line((x,49,x,68),"#db8e41" if x<60 else "#663227")
    d.ellipse((7,18,88,70),INK)
    d.ellipse((9,20,86,68),"#d68d53")
    d.ellipse((11,21,84,65),"#ffe1a0")
    d.ellipse((13,22,82,64),"#79202b")
    d.ellipse((14,25,81,63),"#d14324")
    for _ in range(230):
        x,y=r.randint(14,81),r.randint(24,63)
        if ((x-48)/32)**2 + ((y-44)/18)**2 < 1:
            d.line((x-1,y,x+1,y-1),r.choice(["#ff9431","#f36632","#982e25","#661e28","#728433"]))
    for x in (35,59):
        d.line((x,23,x,62),INK,width=3)
        d.line((x,23,x,62),"#f1ba6f",width=2)
    for y in (35,50):
        d.line((15,y,80,y),"#51262d",width=3)
        d.line((15,y-1,80,y-1),"#ffcf7e",width=2)
    d.line((20,65,38,69),"#ffdb8a")


def chopsticks(d,r):
    for x in (4,14):
        d.line((x,60,49,3),"#321e25",width=4)
        d.line((x,59,49,3),"#faba6c",width=2)
    d.polygon([(3,58),(13,55),(20,60),(18,70),(8,73),(1,69)],INK)
    d.polygon([(3,59),(12,56),(19,60),(17,69),(8,72),(2,68)],"#ffc267")
    d.line([(4,64),(12,60),(10,67),(18,64)],"#fff5bf",width=2)


def rice_bowl(d,r):
    d.ellipse((26,53,70,59),SHADOW)
    d.rectangle((40,53,55,58),INK)
    d.rectangle((42,53,53,56),"#92a2b2")
    d.polygon([(28,43),(68,43),(63,53),(57,56),(39,56),(32,52)],"#9eb2cc",outline=INK)
    d.polygon([(31,43),(60,43),(57,53),(42,54),(36,51)],"#dee4e5")
    d.line([(34,49),(42,52),(54,52),(63,49)],"#364977",width=2)
    d.ellipse((27,35,69,48),INK)
    d.ellipse((28,36,68,47),"#fbf2d7")
    d.ellipse((30,38,66,46),"#b47142")
    d.line((35,42,60,42),"#e3a154",width=2)
    for x,y in [(36,42),(44,41),(57,43),(53,40)]: d.rectangle((x,y,x+2,y+1),"#86a641")


def restaurant(d,r):
    # One uninterrupted 64 × 64 pocket, folded screens and a glowing view
    # of the kitchen, instead of four copies of the same tiny door.
    d.rectangle((16,32,79,95),INK)
    d.rectangle((18,34,77,93),"#9b5e40")
    d.rectangle((20,35,75,93),"#472935")
    d.rectangle((25,40,70,91),"#b66b48")
    d.rectangle((26,44,69,65),"#784439")
    for x in [27,32,37,42,47,52,57,62,67]:
        d.line((x,45,x,63),"#e79959",3)
    d.rectangle((26,53,69,54),"#76382d")
    d.rectangle((24,64,70,77),"#45272c")
    for x in [29,36,43,50,57,64]:
        d.rectangle((x,66,x+4,76),"#774337")
    d.line((24,64,70,64),"#ffbb6e",2)
    for i,x in enumerate([28,33,43,58,63]):
        d.ellipse((x-2,60,x+2,63),"#eee1b7")
    for x in [35,59]:
        lantern(d,x,44,1)
    for x in [19,23,69,73]:
        d.rectangle((x,37,x+3,91),"#361f29")
        d.line((x+1,38,x+1,89),"#d18c4c")
        for y in range(40,88,6): d.line((x,y,x+3,y),"#925237")
    for y in [79,85,91]: d.line((27,y,68,y),"#905039")
    d.line((16,93,79,93),"#ddb880",2)
    d.rectangle((16,32,79,35),"#5a3027")
    d.line((17,34,78,34),"#e6a356")


def vapour(d,r):
    for x,y in [(40,91),(49,94),(56,93)]:
        for j in range(4):
            q=x+(j%2*2)
            d.line((q,y-3*j,q+1,y-3*j-2),(255,234,198,146-j*24),width=2)


def place_setting(d,r):
    d.ellipse((25,83,71,95),SHADOW)
    d.rectangle((32,78,36,92),INK)
    d.rectangle((61,78,65,92),INK)
    d.ellipse((26,70,70,84),INK)
    d.ellipse((27,71,69,81),"#d39456")
    d.ellipse((30,72,66,80),"#934d34")
    d.line((32,76,64,76),"#75382f")
    d.line((34,79,60,79),"#e1a469")


cell(25,restaurant)
cell(26,vapour)
cell(27,place_setting)
cell(24,rice_bowl)
cell(22,hotpot)
cell(23,chopsticks)
sheet.save(DEST,optimize=True)


def monument():
    # Shortened vertical perspective for a 360px camera; clock faces, eight
    # sides and stepped base are kept separate from the skyline.
    from PIL import ImageFont
    from math import cos,sin,pi
    im=Image.new("RGBA",(152,244))
    d=ImageDraw.Draw(im)
    d.ellipse((0,209,151,243),SHADOW)

    def course(y,base,wt,wb,palette):
        def edge(h,w): return [(76-w,h-4),(76-w//2,h),(76+w//2,h),(76+w,h-4)]
        a,b=edge(y,wt),edge(base,wb)
        for i,tone in enumerate(palette):
            d.polygon([a[i],a[i+1],b[i+1],b[i]],fill=tone,outline="#644e49")
            d.line([a[i],a[i+1]],"#fff1bd")

    cream=["#f5d49c","#eac189","#a37159"]
    pale=["#fff2c1","#ffe4ac","#c28b64"]
    shadow=["#ad6e47","#87563e","#593649"]
    for i in range(4):
        course(230-i*6,237-i*6,64-i*7,68-i*7,cream)
    course(177,213,32,41,pale)
    course(189,206,35,38,cream)
    course(174,180,36,35,shadow)
    course(173,177,36,37,pale)
    course(63,174,23,29,pale)
    for x in (57,93):
        d.line((x,64,x-3 if x<76 else x+3,170),"#c6905e",3)
    font=ImageFont.truetype(str(DEST.parents[2]/"ui/fonts/noto_sc.otf"),13)
    for i,hanzi in enumerate("人民解放纪念碑"):
        d.text((76,76+i*14),hanzi,fill="#88382d",anchor="mm",font=font)
    course(57,66,29,28,shadow)
    course(54,62,34,32,pale)
    course(24,55,28,28,cream)
    for x,w in ((55,5),(98,5),(76,11)):
        d.ellipse((x-w-1,26,x+w+1,51),fill="#704738",outline=INK)
        d.ellipse((x-w+1,28,x+w-1,49),fill="#fffbd1")
        for j in range(12):
            a=pi*j/6
            d.point((x+round(cos(a)*(w-2)),38+round(sin(a)*9)),INK)
        d.line([(x,45),(x,38),(x-(w//2),32)],INK,1)
    course(22,26,29,30,shadow)
    course(18,23,30,31,pale)
    d.polygon([(46,15),(64,11),(69,6),(82,6),(87,11),(106,15),(106,18),(46,18)],fill="#796058",outline=INK)
    d.rectangle((73,1,79,7),"#ffc06a",outline=INK)
    for x in range(49,104,9):
        d.rectangle((x,13,x+4,18),"#ffe1ab",outline="#a46b43")
    im.save(DEST.with_name("jiefangbei_clock.png"),optimize=True)


monument()
