"""Bake the original CR400AF cutaway kit, in final-resolution pixels.

Set design: steel + warm ABS throughout; woven plum-grey cloth in Car 04, walnut in
the Car 05 buffet. Native editable room nodes supply layout, depth and actors.
No photographs or external textures are embedded. See docs/EXPRESS_ART.md.
"""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets/art/props/express_coach"
INK="#292e40"; DEEP="#3b414f"; SHADE="#667079"; CHROME="#adb5ae"
GLOW="#fcf0cf"; IVORY="#e1ded0"; WARM="#c9c4b5"
FLOOR="#9b9790"; AISLE="#687987"
class Pixel:
    def __init__(self, size):
        self.im=Image.new("RGBA",size)
        self.d=ImageDraw.Draw(self.im)
    def box(self, box, c): self.d.rectangle(box,fill=c)
    def p(self, pts,c): self.d.polygon(pts,fill=c)
    def l(self,pts,c,w=1): self.d.line(pts,fill=c,width=w)
    def r(self,box,r,c,edge=None): self.d.rounded_rectangle(box,r,fill=c,outline=edge)
    def dot(self,xy,c): self.d.point(xy,fill=c)
    def e(self,box,c): self.d.ellipse(box,fill=c)
    def save(self,name): self.im.save(OUT/(name+".png"), optimize=True)

def bag(a,x,y,w,h,base,lit,soft=False):
    a.r((x+w//3,y-3,x+2*w//3,y+3),2,INK)
    a.box((x+w//3+2,y-1,x+2*w//3-2,y+3),SHADE)
    a.r((x,y,x+w,y+h),3,INK)
    a.r((x+1,y+1,x+w-2,y+h-2),2,base)
    a.l([(x+3,y+2),(x+w-5,y+2),(x+w-2,y+4)],lit)
    if soft:
        a.r((x+3,y+h//2,x+w-4,y+h-2),2,base,INK)
        a.l([(x+4,y+h//2+1),(x+w-5,y+h//2+1)],lit)
        for xx in (x+5,x+w-8): a.box((xx,y+2,xx+2,y+h-2),INK)
    else:
        for xx in range(x+4,x+w-3,5):
            a.l([(xx,y+5),(xx,y+h-5)],lit)
        a.l([(x+w-3,y+3),(x+w-3,y+h-3)],DEEP)
    a.box((x+3,y+h,x+5,y+h+1),INK);a.box((x+w-5,y+h,x+w-3,y+h+1),INK)

def gangway(a,left):
    x=0 if left else 581
    # Bellows down the far and near side of the connection; flush bridge plate.
    a.box((x,175,x+58,267),DEEP)
    for y1,y2 in ((177,208),(254,266)):
        for j in range(x+3,x+57,6):
            a.p([(j,y1),(j+3,y1+2),(j+2,y2),(j-1,y2-2)],"#59626a")
            a.l([(j+3,y1+3),(j+2,y2-1)],INK)
    a.box((x,209,x+58,253),"#79848a")
    a.box((x,212,x+58,250),"#9aa3a2")
    for j in range(x+2,x+58,4): a.l([(j,214),(j,249)],"#879397")
    for y in (210,251): a.l([(x,y),(x+57,y)],"#d3c69f")
    a.l([(x,205),(x+57,205)],CHROME,2)
    a.l([(x,255),(x+57,255)],INK,2)

def shell(name,openings,exits):
    a=Pixel((640,360))
    # Framing extends through the viewport: this is a carriage, not a diorama
    # inside a rounded game card. The body has a fixed front and cutaway lip.
    a.box((0,0,639,344),DEEP);a.box((0,12,639,137),WARM)
    a.box((0,19,639,116),IVORY); a.box((0,125,639,323),FLOOR)
    for y,c,th in [(1,"#373f51",3),(6,"#a8a8a8",2),(12,"#c6c1b3",6),
      (18,"#e2d6bd",5),(24,"#bdbbad",2),(28,GLOW,3),(32,"#978f84",2),
      (36,"#bac0b5",1),(40,"#eee5d3",5),(112,"#c8b7a3",4),
      (118,"#b7aaa0",3),(122,"#848080",4),(126,"#555864",3),
      (323,"#79828a",4),(328,"#bdc0b7",2),(331,"#a24e4e",3),(335,"#533a49",2),
      (338,"#363e50",7)]: a.box((0,y,639,y+th-1),c)
    for x in (72,216,357,501):
        a.l([(x,5),(x+4,15),(x+4,23)],"#8d9193"); a.l([(x+1,5),(x+5,16)],"#cdccc2")
    # Array of overhead vents, recessed behind the cove light.
    for x in range(10,639,84):
        a.r((x,8,x+40,13),2,"#757b82")
        for xx in range(x+2,x+39,3): a.l([(xx,9),(xx+1,12)],"#515968")
    for a0,b0 in openings:
        a.r((a0-6,45,b0+6,118),10,"#a4a09a")
        a.r((a0-5,47,b0+5,116),9,"#f4e7cd")
        a.r((a0-2,51,b0+3,112),8,"#6a6c75")
        a.r((a0,54,b0+1,109),6,INK)
        a.r((a0+2,57,b0-1,106),5,(0,0,0,0))
        a.l([(a0+7,58),(b0-5,58)],(66,69,86,100))
        a.l([(a0+7,106),(b0-6,106)],"#879092")
        # Asymmetric sash and daylight reveal rather than hatch marks on glass.
        a.l([(a0+3,105),(a0+5,108),(b0-4,108)],"#a0a8a4")
    # The editor TileMap stops short of the two sides. Keep matching deck
    # and aisle beneath it so transparent daylight never exposes grey square
    # cutouts at the carriage ends, particularly in the wider phone shot.
    a.box((0,125,639,322),FLOOR)
    a.box((0,210,639,257),AISLE)
    a.l([(0,209),(639,209)],"#b5aa97")
    a.l([(0,258),(639,258)],"#b7ae9f")
    # Wall foot fillet, floor in the editor TileMap above.
    for side in exits: gangway(a,side=='L')
    a.save(name)

shell("shell",[(84,195),(206,323),(335,452),(466,591)],["R"])
shell("vest_shell",[],["L","R"])
shell("service_shell",[(340,454),(467,591)],["L"])

# All surfaces tile seamlessly. Soft woven vinyl, not grout or terrazzo.
a=Pixel((96,128))
for v in range(3):
    for b in range(4):
        x=v*32;y=b*32
        a.box((x,y,x+31,y+31),FLOOR)
        mat=(0,32) if b==1 else (25,32) if b==2 else (0,8) if b==3 else (0,0)
        if mat[1]:
            a.box((x,y+mat[0],x+31,y+mat[1]-1),AISLE)
        if b==2:
            a.l([(x,y+23),(x+31,y+23)],"#86817d");a.l([(x,y+24),(x+31,y+24)],"#b5aa97")
        if b==3:
            a.l([(x,y+8),(x+31,y+8)],"#b7ae9f");a.l([(x,y+9),(x+31,y+9)],"#85878b")
        rng=Random(200+v*7+b)
        for n in range(22):
            u,w=rng.randrange(31),rng.randrange(32)
            c=("#70838d" if n%2 else "#617382") if mat[0]<=w<mat[1] else ("#a29c94" if n%2 else "#948f89")
            a.l([(x+u,y+w),(x+u+1,y+w)],c)
a.save("deck_tiles")

a=Pixel((31,41));bag(a,2,7,26,31,"#bf7940","#ecb369");a.save("player_case")
a=Pixel((75,124))
a.box((0,0,74,123),"#bfc4bc");a.box((0,81,74,123),"#859393")
a.l([(1,79),(71,79)],"#8c9792",4)
a.r((42,7,69,36),2,"#7a909b",CHROME)
a.p([(44,20),(54,8),(63,8),(46,26)],"#b1c0be")
a.r((40,42,74,63),3,"#d4d6c9",SHADE);a.e((45,43,67,53),"#8b9d9d")
a.e((49,45,65,50),"#b1bdb4");a.l([(56,45),(56,39),(60,39)],DEEP,2)
for x in (2,30):a.l([(x,35),(x,69)],CHROME,2)
a.r((6,56,31,75),3,IVORY,SHADE);a.r((7,74,32,103),7,"#c9cec4",SHADE)
a.e((8,70,32,91),GLOW);a.e((12,73,29,85),"#7d9194");a.e((15,76,28,83),"#a4b3ad")
a.save("toilet_inset")

def light_wash(name,which):
    a=Pixel((640,337))
    # Continue the existing tile pattern beneath the input regions all the
    # way into the gangway; do not leave abrupt rectangular carpet ends.
    for x,w in ((0,32),(608,32)):
        if (x==0 and which=="seats") or (x>0 and which=="dining"):
            a.box((x,210,x+w-1,258),AISLE)
            for y,c in ((209,"#b5aa97"),(258,"#b5aa97")):a.l([(x,y),(x+w-1,y)],c)
    if which!="vest":
        ranges=[(93,187),(213,313),(342,443),(473,584)] if which=="seats" else [(346,446),(474,582)]
        for x,x2 in ranges:
            a.p([(x,127),(x2,127),(x2-43,180),(x-51,180)],(251,217,166,30))
            a.p([(x-51,181),(x2-43,181),(x2-68,215),(x-82,215)],(232,190,148,22))
            a.p([(x-83,216),(x2-69,216),(x2-94,247),(x-110,247)],(220,193,164,14))
        # Pairs and triples share an anchored transverse rail. Isolated shadows
        # under individual chairs shouldn't be the only clue to the seating row.
        if which=="seats":
            for i in range(7):
                x=66+i*73
                for y,high in ((160,43),(270,55)):
                    a.p([(x+9,y),(x+27,y-2),(x+31,y+high-6),(x+8,y+high)],(43,45,54,45))
                    a.l([(x+16,y+6),(x+16,y+high-5)],"#777579",3)
                    a.l([(x+18,y+6),(x+18,y+high-6)],"#a5a099")
    a.save(name)
light_wash("daylight_seating","seats");light_wash("daylight_buffet","dining")
# Service module: a real folding tray belongs to a seat, not a dining table
# on a gigantic freestanding base. Size relative to one traveller's hand.
a=Pixel((61,63))
# Paired cantilever struts and brushed-earth feet, for a tray that reads as
# nearby furniture rather than a skinny lever floating between seat backs.
a.p([(5,41),(22,36),(31,39),(19,43),(7,45)],(49,47,56,55))
a.p([(17,35),(23,32),(29,35),(25,40),(12,42),(10,40)],"#707175")
a.l([(14,39),(24,36)],"#b8b1a0",2)
a.p([(18,18),(24,17),(24,32),(21,37),(17,37)],"#57585e")
a.l([(20,20),(20,33)],"#b0aba4",2)
a.p([(0,12),(24,7),(36,9),(38,15),(13,22),(1,20)],"#665951")
a.p([(1,12),(24,8),(35,10),(35,13),(12,18),(2,18)],"#e4d4b6")
a.l([(2,13),(23,9),(34,10)],"#fcf0d3")
a.l([(3,19),(12,20),(37,14)],"#a99a80")
a.e((15,9,22,13),"#988b75");a.r((16,7,20,12),1,"#c1b298");a.l([(17,7),(20,7)],"#f5e8cc")
a.save("folding_table")
# Full-height glazed screen separates the buffet from Car 05's adjacent
# second-class seats but has no bars or painted arrows over the through aisle.
a=Pixel((28,139))
a.p([(0,6),(7,1),(24,3),(26,126),(20,133),(1,136)],INK)
a.p([(2,8),(8,4),(20,5),(21,123),(17,127),(4,130)],"#bdbcb1")
a.r((5,13,18,100),3,"#55656b",CHROME)
a.p([(7,17),(16,15),(16,91),(7,96)],(132,159,158,175))
a.l([(8,40),(15,24)],"#c7c9b9");a.l([(7,50),(16,31)],"#a7bcb6")
a.l([(5,104),(19,101)],IVORY);a.l([(4,126),(20,122)],"#909995")
a.save("buffet_screen")

# Final-illustration pass. These are original generated material
# studies, NOT screenshots; they are cropped, palette-limited and split into
# independently editable pieces. No NPC, menu, moving panorama, collectible
# case, or movable washroom leaf is baked into any of the rear-wall fixtures.
SRC=OUT/'source'

def grade(im,size,n=72):
    reduced=im.convert("RGB").resize(size,Image.Resampling.LANCZOS)
    return reduced.quantize(n,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert("RGBA")

def remake_carriage():
    original=Image.open(SRC/'coach-640.png')
    # Horizontal windows obey an uninterrupted train-side sightline. No
    # decorative painted landmark survives: the moving route atlas is visible.
    panel=Image.new('RGBA',(640,128))
    slices=[(0,87,0,50),(87,175,50,108),(175,214,108,128)]
    for sy,ey,dy,end in slices:
        strip=grade(original.crop((0,sy,640,ey)),(640,end-dy),84)
        panel.paste(strip,(0,dy))
    cut=ImageDraw.Draw(panel)
    for l,r in [(21,201),(230,409),(440,618)]:
        cut.rounded_rectangle((l,55,r,101),radius=9,fill=(0,0,0,0))
        # The low silver sash and moulded outer frame remain opaque.
    for filename,style in [('shell','seat'),('service_shell','buffet')]:
        im=Image.open(OUT/(filename+'.png')).convert('RGBA')
        im.paste(panel,(0,0))
        if style=='buffet':
            # The galley occupies the left end, so its opaque wall is behind
            # appliances rather than letting scenery shine through cabinetry.
            solid=grade(original.crop((203,0,227,214)),(333,128),45)
            im.paste(solid,(0,0))
        im.save(OUT/(filename+'.png'),optimize=True)
remake_carriage()
# End vestibules have a low equipment soffit, not an overhead passenger rack.
# Use the same curved lamp fascia above their flush fittings as in the coach.
im=Image.open(OUT/"vest_shell.png").convert("RGBA")
top=Image.open(SRC/"coach-640.png").convert("RGB").crop((0,0,640,34))
im.paste(grade(top,(640,36),56),(0,0))
trim=ImageDraw.Draw(im)
for y,c in [(35,"#897c76"),(36,"#d7ccbc"),(37,"#f4e1c3"),(39,"#dfd4bb")]:
    trim.line((0,y,639,y),fill=c)
for x in (78,243,436,582):
    trim.line((x,42,x,75),fill="#c8bcad")
    trim.line((x+1,42,x+1,75),fill="#e9e1d1")
im.save(OUT/"vest_shell.png",optimize=True)

# Real-shaped upholstered seat cutout: foot registration and rail ownership
# stay unchanged. An exact alpha cut from its handle is the foreground over
# each seated actor; never paste a generic arm bar across their face.
source=Image.open(SRC/'seat-raw.png').convert('RGBA')
base=grade(source,(45,53),45)
alpha=source.getchannel('A').resize((45,53),Image.Resampling.LANCZOS).point(lambda v:255 if v>=124 else 0)
base.putalpha(alpha);full=Image.new('RGBA',(49,55));full.alpha_composite(base,(1,0))
floor_shadow=Image.new('RGBA',full.size);ImageDraw.Draw(floor_shadow).polygon([(1,48),(31,44),(47,48),(43,51),(11,54),(2,52)],fill=(43,42,54,56))
floor_shadow.alpha_composite(full);floor_shadow.save(OUT/'seat.png',optimize=True)
mask=Image.new('L',(49,55));ImageDraw.Draw(mask).polygon([(9,30),(13,29),(32,26),(39,26),(40,28),(39,31),(16,34),(12,35),(9,34)],fill=255)
arm=Image.new('RGBA',full.size);arm.paste(full,(0,0),mask);arm.save(OUT/'armrest.png',optimize=True)

# The new service wall is physically proportioned to the selected traveller.
# Fixtures have independent textures at final pixel density. The lower luggage
# shelf is clear until the player's actual suitcase is instanced.
atlas=Image.open(SRC/'fixtures-source.png').convert('RGB')
back=grade(atlas.crop((12,0,560,192)),(324,115),86)
back.save(OUT/'service_back.png',optimize=True)
# Real wood cabinet faces and their grain, broken by a shallow edge return.
a=Pixel((273,65))
a.p([(1,14),(12,4),(255,3),(270,11),(271,53),(261,61),(8,62),(1,57)],INK)
wood=grade(atlas.crop((29,138,502,190)),(252,35),43);a.im.paste(wood,(9,21))
a.p([(3,16),(12,20),(12,55),(3,54)],"#856758")
a.p([(261,20),(270,14),(270,52),(261,58)],"#745746")
a.p([(2,13),(12,4),(254,4),(268,11),(259,18),(11,18)],"#d0b99c")
a.l([(9,10),(14,6),(252,6),(263,10)],"#f1dac1")
a.l([(2,15),(11,20),(259,20),(270,14)],"#e9d8bb",2)
a.l([(9,57),(259,57),(268,52)],"#b1aaa2",2)
# Tray and a wrapped roll respectively; completed galley case is behind staff.
a.r((22,6,61,14),3,"#837d74",INK);a.r((24,7,59,12),2,"#c8b6a0")
a.r((30,6,43,11),3,"#bd884e","#976c48");a.l([(32,7),(36,6)],"#e4ba77")
a.p([(216,7),(230,4),(236,11),(221,14)],INK)
a.p([(219,7),(230,6),(233,10),(223,12)],"#86a39c")
a.l([(223,15),(234,13)],DEEP,2);a.save("service_counter")
# Unfold the photographed-style native source into pieces at known physical
# anchors (foot of rack, door pockets, through-gangway). Piecewise horizontal
# mapping fits fixtures to the pre-existing playable stops, not vice versa.
bottom=atlas.crop((0,193,576,384))
v=Image.new('RGBA',(640,135))
src=[0,73,176,240,339,375,551,576];dst=[0,77,161,244,351,437,589,640]
for i in range(len(src)-1):
    part=grade(bottom.crop((src[i],0,src[i+1],191)),(dst[i+1]-dst[i],135),100)
    v.paste(part,(dst[i],0))
# Actual leaf shows the same rebated frame, handle and accessibility marking.
leaf=v.crop((82,14,157,130)).resize((75,126),Image.Resampling.NEAREST)
leaf.save(OUT/'toilet_leaf.png',optimize=True)
ImageDraw.Draw(v).rectangle((82,14,156,129),fill=(0,0,0,0))
v.save(OUT/'vestibule.png',optimize=True)
# Quiet, near-side cutaway. Build the part from the end-wall wood/chrome
# materials, rather than ungrounded bars or unmotivated floor vents.
for resource,service in [('vest_front',False),('buffet_front',True)]:
    a=Pixel((640,75))
    if service:
        cabinet=grade(atlas.crop((24,139,500,189)),(248,27),40)
        a.im.paste(cabinet,(0,31))
        a.p([(0,29),(15,21),(230,21),(249,28),(247,31),(0,31)],"#ad9180")
        a.l([(0,29),(15,23),(228,23),(243,27)],"#e1c5a2")
        a.l([(0,56),(246,56)],SHADE)
    else:
        # A continuous cutaway return hides the near wall. Copying a strip
        # of the far-side doors here duplicated the threshold conspicuously.
        a.box((0,49,639,58),"#a39684")
        a.box((0,50,639,52),"#d5c2a7")
        a.box((0,53,639,56),"#b8aa93")
        for x in range(72,640,149):
            a.l([(x,50),(x+2,57)],"#8d847a")
    a.box((0,59,639,74),DEEP);a.box((0,60,639,63),"#a8aaaa")
    a.box((0,64,639,65),IVORY);a.box((0,68,639,70),"#915357");a.save(resource)
