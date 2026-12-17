"""Original pixel composition for the authored Suzhou noodle cutaway."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

P=Path(__file__).resolve().parents[1]/'assets/art/cinematics/suzhou/noodle_feast_atlas.png'
R=Random(58)
im=Image.new('RGBA',(640,192))
pen=ImageDraw.Draw(im)
def box(x,y,w,h,c):
    pen.rectangle((x,y,x+w-1,y+h-1),fill=c)
def line(points,c,w=1):
    pen.line(points,fill=c,width=w)
def shape(points,c):
    pen.polygon(points,fill=c)
def ellipse(x,y,w,h,c):
    pen.ellipse((x,y,x+w-1,y+h-1),fill=c)
# Warm painted side room. Localized window light and unlit timber alcoves.
box(0,0,320,180,'#443635')
box(0,6,320,91,'#aa8d6e')
for y in range(10,94,8):
    col=("#a8896c","#b19273","#ae8e71","#b29373")[y//8%4]
    box(0,y,320,7,col)
    for j in range(65):
        x=R.randrange(320)
        box(x,y+R.randrange(7),R.randrange(1,4),1,R.choice(("#9f8268","#baa080","#ad9178")))
box(0,84,320,7,"#986e53")
box(0,92,320,53,"#694f49")
for x in range(0,320,18):
    box(x,95,17,48,"#6d5146" if x%3 else "#725348")
    box(x,95,1,48,"#493d3b")
    for _ in range(8):
        box(x+R.randrange(2,16),97+R.randrange(25),1,R.randrange(1,4),"#805d4e")
box(0,4,320,6,"#695145"); box(0,9,320,2,"#573f37")
for x in (6,109,197,310):
    box(x,1,7,116,"#62463b")
    box(x+2,10,1,106,"#876049")
# Moonlit lattice at left, warm lamp in front of the shelf.
box(16,21,84,60,"#583d38")
box(20,25,76,52,"#6d574b")
box(24,28,68,45,"#507074")
shape([(25,69),(28,50),(43,51),(48,57),(61,53),(77,59),(91,54),(91,69)],"#6d897c")
shape([(24,62),(39,49),(48,56),(49,70),(25,70)],"#5f776e")
for x in (29,50,72,88):
    box(x,29,2,42,"#544a47")
for y in (39,60):
    box(24,y,68,2,"#524742")
for x in (30,52,73):
    line((x,48,x+10,38,x+19,48,x+10,57,x,48),"#5e574a",1)
box(15,77,85,4,"#836451")
# Family pantry shelves, soup pot, jars, salt packets and dish towel.
box(211,16,86,66,"#5d4740")
box(215,19,79,61,"#634d45")
for y in (44,66,80):
    box(210,y,88,3,"#4c3834");box(212,y,84,1,"#92694d")
for x,c in [(219,"#839175"),(241,"#bd7b51"),(272,"#8f9d85")]:
    ellipse(x,34,15,11,"#423b36")
    ellipse(x+1,34,13,9,c)
    box(x+3,31,8,4,c)
    box(x+4,32,8,1,"#b9a482")
    box(x+6,37,6,3,"#d1b087")
for x in (218,224,267,274):
    for y in (53,56,59,62):
        ellipse(x,y,11,4,"#c4baa0")
        box(x+1,y+1,9,1,"#dfc7a3")
box(231,69,16,13,"#b1805f")
for y in (71,74,77):
    box(231,y,16,1,"#b39a81")
box(278,79,10,22,"#8a9f92")
box(278,82,2,18,"#b0bba4")
# Pendant and soft pool of warm light, not a render filter.
line((164,8,164,23),"#4e3d32",2)
ellipse(151,20,27,18,"#704c39")
ellipse(153,21,23,16,"#af6d46")
ellipse(158,23,13,13,"#e7b25d")
for x in (157,165,173):
    line((x,23,x-1,34),"#87523c")
box(156,34,17,2,"#6b4733")
ellipse(161,34,9,3,"#dec378")
# Booth bench back, behind Tao.
box(77,91,137,29,"#63443b");box(79,92,133,3,"#cb9765")
for x in range(81,213,19):
    box(x,96,17,22,"#88574a")
    box(x,96,17,1,"#9c6950")
# Separate foreground tabletop so the character sits behind it.
shape([(321,24),(638,24),(639,57),(320,57)],"#976344")
box(320,32,320,12,"#ab7551")
box(320,49,320,8,"#5c4137")
box(320,48,320,2,"#d39b5f")
box(320,57,320,35,"#553b34")
for j in range(285):
    x=R.randrange(321,631);y=R.randrange(25,47)
    box(x,y,R.randrange(1,7),1,R.choice(("#a29b68","#905c42","#bf8757","#87583e")))
for x in (348,546,608):
    ellipse(x,34,14,3,"#7b563d")
    line((x+2,35,x+10,35),"#9f7051")

def bowl(x,y,w,meal):
    ellipse(x+1,y+8,w-2,15,"#976a55")
    shape([(x,y+8),(x+w-1,y+8),(x+w-8,y+19),(x+7,y+19)],"#dbc39b")
    shape([(x+2,y+10),(x+w-3,y+10),(x+w-9,y+18),(x+8,y+18)],"#e9dabc")
    ellipse(x,y,w,13,"#76574e")
    ellipse(x+1,y+1,w-2,11,"#e4d3ae")
    ellipse(x+3,y+2,w-6,8,"#cebd98" if not meal else "#a06c4c")
    if meal:
        for j in range(w+30):
            px,py=R.randrange(x+5,x+w-5),R.randrange(y+4,y+9)
            box(px,py,2,1,R.choice(("#eac181","#f4d9a4","#d4a669")))
        for _ in range(22):
            box(R.randrange(x+7,x+w-7),y+R.randrange(4,8),1,1,R.choice(("#72845b","#8c9d58","#a83e38")))
    line((x+7,y+16,x+w-8,y+16),"#ad6c59")
    box(x+9,y+19,w-18,2,"#967a6c")

bowl(320,103,53,True)
bowl(380,103,51,False)
bowl(440,103,51,False)
# Twist two chopsticks over the bowl; hand and noodles have their own layers.
line((504,121,551,109),"#3c3031",3)
line((504,121,551,109),"#b4875b")
line((507,123,554,115),"#473432",3)
line((507,123,554,115),"#d3a778")
ellipse(537,109,13,10,"#8a514b")
ellipse(537,107,13,10,"#dfa083")
box(541,110,2,5,"#f2baa0")
for j in range(2):
    x=571+j*22
    line((x,104,x+2,107,x,112,x+2,116,x+1,122),"#fee0a4")
    line((x+3,104,x+4,110,x+2,114,x+3,120),"#e7bf82")
for j in range(3):
    x=567+j*21
    line((x,157,x-2,152,x+1,148,x-1,143,x+1,139),"#d4c5a4",1)
im.save(P,optimize=True)
