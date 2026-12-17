"""Author the modular Snake Hill kit and western court fixtures. Run explicitly
with --art from the project root; the saved Godot world remains the source of truth.
The visitor's route is an original compression, not a survey. See WUHAN_GEOGRAPHY.md.
"""
from pathlib import Path
from random import Random
from math import sin, cos, pi
from PIL import Image, ImageDraw, ImageFont
import argparse
R=Path(__file__).resolve().parents[1]
PROP=R/'assets/art/props/wuhan'
INK='#393d40'; SH='#66675e'; MID='#999684'; FACE='#b7af98'; LIT='#d1c6a7'; HL='#e4d9bb'
DARK='#39534a'; LEAF='#597051'; TIP='#90a26b'; BR='#736451'
def micro(draw,x,y,w,h,seed,colors,n):
    r=Random(seed)
    for _ in range(n):
        a,b=r.randrange(x,x+w),r.randrange(y,y+h)
        draw.line((a,b,min(x+w-1,a+r.randrange(1,4)),b),fill=r.choice(colors))
def stone(d,box,front=FACE,light=LIT,dark=SH):
    x,y,x2,y2=box
    d.rectangle(box,fill=dark);d.rectangle((x+1,y+1,x2-1,max(y+1,y2-2)),fill=front)
    d.line((x+1,y,x2-1,y),fill=light);d.line((x+1,y+1,x+1,y2-3),fill=light)
def ellipse(d,box,color,ed=None):
    d.ellipse(box,fill=color,outline=ed)
def tiles():
    bank=Image.new('RGBA',(256,224))
    for row in range(7):
        for k in range(8):
            im=Image.new('RGBA',(32,32));d=ImageDraw.Draw(im);r=Random(1607+k)
            if row in (0,1,2):
                palettes=[('#a39f92','#b2ad9b','#a8a493','#bbb5a2','#c3bcaa','#b7b09c'),
                          ('#ada48e','#c1b69c','#bcb29a','#c9bea3','#d1c5aa','#bbb09b'),
                          ('#8a8c7e','#a2a290','#9c9f8f','#adae99','#b8b8a3','#a1a491')]
                seam,a,b,c,hi,gr=palettes[row];d.rectangle((0,0,31,31),fill=r.choice((a,a,b)))
                for y,gap in ((0,0),(16,16)):
                    d.line((0,y,31,y),fill=seam); d.line((gap,y,gap,y+15),fill=seam)
                    if k%3!=1:d.line((gap+2,y+1,min(gap+10,31),y+1),fill=c)
                micro(d,1,2,30,29,177*k+row,(c,gr,hi),6)
                if k in (3,7):d.line((8,25,12,26,14,24),fill=gr)
            elif row==3:
                # Retaining face and joint, stair treads & raised stone parapets.
                if k<3:
                    d.rectangle((0,0,31,31),fill='#918674')
                    for y in (1,12,24):
                        xoff=10 if y==12 else 0
                        for x in range(xoff-32,32,32):
                            d.rectangle((x+1,y+1,x+32,y+11),fill=r.choice(('#ad9f86','#b5a992','#a99f89')))
                            d.line((x+2,y+2,x+20,y+2),fill='#c3b79c')
                    d.rectangle((0,0,31,4),fill='#d0c4a9');d.line((0,5,31,5),fill='#796f62')
                    micro(d,0,7,32,25,k,('#bbb095','#a3967d'),13)
                    if k==1:d.line((7,11,9,14,8,20,13,22),fill='#827b6b')
                elif k<6:
                    for y in range(0,32,8):
                        d.rectangle((0,y,31,y+7),fill='#b1ac98')
                        d.line((0,y,31,y),fill='#d6ceb5');d.rectangle((0,y+5,31,y+6),fill='#a39c86')
                        d.line((0,y+7,31,y+7),fill='#8a8477')
                        d.line(((y*2+k*9)%32,y+1,(y*2+k*9)%32,y+4),fill='#a39d8c')
                    if k!=4:
                        q=0 if k==3 else 27
                        d.rectangle((q,0,q+4,31),fill='#c4bda7');d.line((q,0,q,31),fill=SH)
                else:
                    d.rectangle((0,21,31,31),fill='#a29981');d.rectangle((0,19,31,22),fill=LIT)
                    for x in (3,18):
                        stone(d,(x,5,x+5,19)); d.rectangle((x+2,6,x+3,16),fill=HL)
                    stone(d,(0,2,31,6))
            elif row==4:
                # A single matching tile can border any material without a hard rectangular fringe.
                d.rectangle((0,0,31,31),fill=('#65735b','#606e55','#6a775c','#617059')[k%4])
                for n in range(36):
                    x,y=r.randrange(32),r.randrange(32)
                    d.line((x,y,min(x+2,31),y),fill=r.choice(('#708062','#536450','#788267','#87906c')))
                if k>=4:
                    for n in range(23):
                        x,y=r.randrange(32),r.randrange(32)
                        d.line((x,y,min(x+2,31),y),fill=r.choice(('#b4b19b','#55594f','#d0cbb2','#7a7969')))
            elif row==6:
                # Indoor honed stone, fine brass edging at the perpendicular B-zone crossings.
                base=('#bebbb1','#c4c0b8','#c0beb5','#bdbab2')[k%4]
                d.rectangle((0,0,31,31),fill=base);d.line((0,0,31,0),fill='#afada5')
                d.line((0,0,0,31),fill='#aeaba4')
                if k%3==1:d.line([(8,27),(15,23),(22,22),(28,18)],fill='#c7c5bc')
                if k>=4:
                    for y,c in ((12,'#aaa592'),(13,'#bdac88'),(14,'#e0d6b8'),(17,'#99988e')):d.line((0,y,31,y),fill=c)
            else:
                # Slim matching bands continue around corner tiles; foreground not whole-screen overlays.
                mode=k
                if k<4: # paving with black/white gravel border on its indicated edge
                    d.rectangle((0,0,31,31),fill='#aaa695')
                    d.line((0,16,31,16),fill='#a09c8f')
                    band=(0,0,31,7) if k==0 else (0,24,31,31) if k==1 else (0,0,7,31) if k==2 else (24,0,31,31)
                    x,y,x2,y2=band;d.rectangle(band,fill='#827e70')
                    micro(d,x,y,x2-x+1,y2-y+1,692+k,('#d7d1bc','#a09f8b','#55594f'),49)
                else:
                    d.rectangle((0,0,31,31),fill='#a5aa9a')
                    d.line((0,3,31,3),fill='#c6c5af');d.line((0,5,31,5),fill='#898d7f')
                    micro(d,0,7,32,24,k,('#aeb3a0','#929a8a'),9)
            bank.paste(im,(k*32,row*32))
    bank.save(R/'assets/art/tilesets/snake_hill_terraces.png')
    ts='[gd_resource type="TileSet" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/art/tilesets/snake_hill_terraces.png" id="Paving"]\n\n[sub_resource type="TileSetAtlasSource" id="WestPark"]\ntexture = ExtResource("Paving")\ntexture_region_size = Vector2i(32, 32)\n'
    ts+=''.join(f'{x}:{y}/0 = 0\n' for y in range(7) for x in range(8))
    ts+='\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("WestPark")\n'
    (R/'assets/tilesets/snake_hill_terraces.tres').write_text(ts)
def camphor():
    # Loose masses of leaves, branching trunk and exposed roots, scene-Y-sorted at the root.
    for n in range(3):
        r=Random(1300+n); im=Image.new('RGBA',(128,135));d=ImageDraw.Draw(im)
        ellipse(d,(22,109,107,129),(46,57,48,65));ellipse(d,(41,114,93,127),(46,57,48,71))
        d.polygon([(45,125),(55,112),(60,99),(58,75),(47,64),(43,52),(50,58),(61,64),(64,40),(68,38),(69,67),(83,55),(92,35),(87,61),(73,79),(73,100),(71,112),(81,121),(90,126),(71,123),(63,126)],fill='#514b3d')
        d.line([(53,122),(63,107),(64,83),(60,70)],fill='#8a7857',width=4)
        d.line([(67,103),(68,77),(83,60)],fill='#a38a62',width=2)
        cols=[('#344c45','#436153','#577356','#74835b','#919765','#a7a772'),('#374a43','#495b4c','#5e7155','#79865c','#929c6e','#aab47a'),('#353f3d','#535948','#687254','#85865b','#aba477','#bfaf79')][n]
        for j,(x,y,rx,ry) in enumerate([(43,66,31,17),(91,64,29,17),(68,54,35,21),(23,47,21,16),(108,44,18,14),(48,40,32,23),(82,33,28,23),(58,23,25,18)]):
            x+=r.randrange(-3,4); y+=r.randrange(-3,4)
            for t in range(13):
                a=t*2*pi/13;cx=x+int(cos(a)*(rx-5));cy=y+int(sin(a)*(ry-4))
                ellipse(d,(cx-6,cy-5,cx+7,cy+5),cols[0])
            ellipse(d,(x-rx+2,y-ry,x+rx-2,y+ry-1),cols[1])
            ellipse(d,(x-rx+2,y-ry-1,x+rx-5,y+ry-5),cols[2])
            for z in range(34):
                a=r.random()*2*pi;rad=r.random()**.55
                xx=x+int(cos(a)*(rx-7)*rad)-3; yy=y+int(sin(a)*(ry-6)*rad)-4
                size=r.randrange(2,6); col=r.choice([cols[1],cols[3],cols[3],cols[4]])
                d.polygon([(xx-size,yy),(xx-2,yy-2),(xx+size-1,yy-2),(xx+size,yy),(xx+1,yy+1)],fill=col)
                if col==cols[4] and z%3==0:d.line((xx-2,yy-2,xx,yy-2),fill=cols[5])
        im.save(PROP/f'sheshen_canopy_{n}.png')
def gate():
    # Open central pedestrian bay. The smaller side bays and inked cap lines
    # keep the silhouette legible in a two-dimensional, sprite-scale street.
    im=Image.new('RGBA',(220,158));d=ImageDraw.Draw(im)
    for x in (10,63,155,208):
        ellipse(d,(x-9,143,x+14,154),(48,46,42,70))
        stone(d,(x-9,138,x+9,149),MID);stone(d,(x-7,132,x+7,140));stone(d,(x-4,43 if x in (63,155) else 75,x+4,134))
        d.line((x+2,77,x+2,129),fill='#978e77')
        d.polygon([(x-7,138),(x-6,111),(x-3,110),(x-3,131),(x+3,131),(x+5,110),(x+7,113),(x+8,138)],fill=MID,outline=SH)
    def canopy(x1,x2,y,high):
        m=(x1+x2)//2
        stone(d,(x1+5,y+10,x2-5,y+20),MID)
        for x in range(x1+10,x2-6,12):
            d.polygon([(x-4,y+9),(x+4,y+9),(x+2,y+15),(x-1,y+16)],fill='#807b68',outline=SH)
        d.polygon([(x1-3,y-1),(x1+5,y+3),(x1+15,y+2),(x1+25,y-high),(x2-24,y-high),(x2-13,y+2),(x2-4,y+3),(x2+3,y-2),(x2+2,y+6),(x2-12,y+11),(x1+12,y+11),(x1-2,y+6)],fill='#868471',outline=INK)
        for x in range(x1+13,x2-9,5):
            frac=abs(x-m)/max(1,m-x1);a=max(0,1-frac**4)
            d.line((x+int((m-x)*.13),y-int(a*high)+2,x,y+6),fill='#aba58c')
        d.line([(x1,y+3),(x1+13,y+8),(x2-14,y+8),(x2,y+3)],fill=LIT,width=2)
        d.line((x1+23,y-high-1,x2-24,y-high-1),fill=SH,width=2)
    for a,b in ((2,65),(155,216)):
        stone(d,(a+4,79,b-3,94),MID);canopy(a,b,68,9)
    stone(d,(56,45,163,74),FACE)
    for x in (58,146):
        for t in range(3):stone(d,(x+t*2,53+t*4,x+11-t,56+t*4),MID)
    canopy(48,172,37,15)
    d.rectangle((78,49,142,66),fill='#5d5a4f',outline='#ccb98c')
    f=ImageFont.truetype(str(R/'assets/art/ui/fonts/noto_sc.otf'),13)
    d.text((83,47),'三楚一楼',font=f,fill='#ddd0a9',stroke_width=0)
    for x in (11,64,155,208):
        y=43 if x in (64,155) else 74
        stone(d,(x-5,y-27,x+5,y+4),MID);d.polygon([(x-7,y-28),(x,y-35),(x+7,y-28),(x+5,y-24),(x-4,y-24)],fill=LIT,outline=SH)
    im.save(PROP/'wuchang_memorial_arch.png')
def pagoda():
    im=Image.new('RGBA',(88,126));d=ImageDraw.Draw(im)
    ellipse(d,(5,107,85,125),(48,50,42,73))
    for y,w,h,col in [(118,81,6,MID),(111,75,6,FACE),(106,66,6,HL),(100,58,5,MID),(96,51,5,LIT),(89,49,7,MID)]:
        x=(88-w)//2; d.polygon([(x,y),(x+8,y-4),(x+w-10,y-4),(x+w,y),(x+w-6,y+h),(x+7,y+h)],fill=col,outline=SH)
    d.polygon([(24,89),(29,82),(25,74),(23,61),(27,52),(33,48),(36,42),(50,42),(52,47),(61,53),(65,63),(64,74),(58,84),(63,89)],fill='#d3cebb',outline=SH)
    d.line([(28,73),(26,63),(29,55),(34,52)],fill='#eee9d6',width=3)
    d.line([(57,80),(61,71),(61,59),(57,54)],fill='#b1af9c',width=4)
    for x in range(28,63,7):d.arc((x-3,83,x+5,94),15,172,fill='#8e8d7e',width=2)
    for n in range(10):
        w=26-n*2; y=42-n*3;stone(d,(44-w//2,y,44+w//2,y+2),'#aaa996')
    d.polygon([(36,12),(44,7),(52,12),(45,14)],fill='#a8a28b',outline=SH)
    d.line((44,1,44,10),fill='#8c866d',width=2)
    # Shallow blind niches and a band of individually carved lotus leaves.
    for x,y,k in [(28,61,4),(40,56,6),(54,61,4)]:
        d.polygon([(x-1,y+10),(x-1,y+3),(x+k//2,y),(x+k,y+3),(x+k,y+11)],fill='#aeae9b')
        d.line([(x,y+9),(x,y+4),(x+k//2,y+1),(x+k-1,y+4)],fill='#dcd7c3')
        d.line((x+2,y+5,x+2,y+9),fill='#999b8b')
    for x in range(25,63,7):
        d.polygon([(x,87),(x+3,82),(x+6,87),(x+3,91)],fill='#e3dfcc',outline='#a4a18d')
    for x in range(24,68,7):
        d.line((x,98,x+2,96,x+4,98),fill='#838475')
    for x in (18,34,51,65):
        d.line((x,110,x+4,108,x+8,110),fill='#989786')
    im.save(PROP/'shengxiang_lotus_stupa.png')
def pool():
    im=Image.new('RGBA',(104,98));d=ImageDraw.Draw(im)
    ellipse(d,(1,48,101,94),MID,SH);ellipse(d,(1,45,101,87),LIT,SH);ellipse(d,(5,48,96,83),'#5b827c','#777863')
    for x,y in ((17,63),(70,72),(39,77),(73,57),(19,74),(40,54)): d.line((x,y,x+9,y),fill='#96aea0')
    for ax,ay,flip in ((41,60,1),(66,61,-1)):
        def line(xys,c,w): d.line([(ax+x*flip,ay+y) for x,y in xys],fill=c,width=w)
        def poly(xys,c):d.polygon([(ax+x*flip,ay+y) for x,y in xys],fill=c)
        for ofs in (-2,4):
            line([(ofs,3),(ofs+1,10),(ofs,15)],'#595e50',2);line([(ofs-2,15),(ofs+4,15)],'#686c54',1)
        poly([(-17,-7),(-7,-8),(0,-11),(7,-8),(6,-3),(-2,2),(-9,0)],'#776f43')
        poly([(-16,-7),(-5,-8),(3,-10),(6,-8),(0,-5),(-8,-3)],'#b49c61')
        line([(4,-7),(10,-12),(7,-21),(10,-29),(16,-31)],'#746e50',4)
        line([(5,-8),(10,-13),(8,-22),(11,-28),(15,-30)],'#d6ba70',2)
        line([(15,-31),(22,-30)],'#938057',2)
        line([(-12,-6),(-17,-8),(-21,-13)],'#686848',2)
    im.save(PROP/'bronze_crane_watercourt.png')
def beds():
    for n in range(3):
        r=Random(784+n);w=96 if n==0 else 136;h=51;im=Image.new('RGBA',(w,h));d=ImageDraw.Draw(im)
        d.polygon([(2,13),(11,6),(w-14,6),(w-2,12),(w-2,40),(w-11,47),(8,47),(2,39)],fill='#9f9781',outline=SH)
        d.polygon([(4,13),(12,7),(w-14,7),(w-5,13),(w-5,34),(w-14,40),(13,40),(4,34)],fill=HL,outline='#b8b298')
        d.polygon([(8,15),(14,11),(w-17,11),(w-9,15),(w-9,31),(w-17,36),(15,36),(8,31)],fill='#858777')
        for j in range(95):
            x,y=r.randint(13,w-17),r.randrange(14,33);d.line((x,y,x+1,y),fill=r.choice(('#535b50','#c8c7b6','#aaa99d')))
        for i in range(8+n):
            x,y=r.randint(14,w-14),r.randrange(13,34)
            for j in range(7):
                xx,yy=x+r.randrange(-5,6),y-r.randrange(3,12)
                d.line((x,y,xx,yy),fill=LEAF,width=2);d.line((xx-1,yy,xx+2,yy-2),fill=r.choice(('#b3b584','#a7ab9a','#879a78')),width=2)
                if j%4==0:ellipse(d,(xx-2,yy-3,xx+1,yy),r.choice(('#ba875f','#ad7964','#d3b080')))
        im.save(PROP/f'west_gate_pebble_bed_{n}.png')
def seating():
    # A pair of back-to-back upholstered benches with a low indoor planter.
    im=Image.new('RGBA',(126,84));d=ImageDraw.Draw(im)
    ellipse(d,(0,55,125,80),(43,47,46,60))
    for x in (12,57,104):
        d.polygon([(x,61),(x+4,60),(x+4,73),(x,75)],fill='#4e5653')
    d.polygon([(6,42),(22,35),(119,35),(122,43),(112,50),(8,50)],fill='#b58a62',outline='#67594e')
    d.polygon([(4,55),(14,46),(113,46),(122,55),(110,67),(12,67),(4,63)],fill='#947958',outline='#554e48')
    d.polygon([(7,55),(18,49),(111,49),(117,54),(108,60),(11,60)],fill='#cda378')
    d.line((13,61,109,61),fill='#edcc96',width=2)
    for x in (36,61,85):d.line((x,51,x-4,59),fill='#a18666')
    d.polygon([(15,41),(21,38),(113,38),(113,47),(108,50),(16,50)],fill='#8f735a',outline='#564f47')
    d.line((21,39,110,39),fill='#e3c090',width=2)
    d.polygon([(27,24),(35,20),(101,20),(106,23),(102,36),(31,36)],fill='#bdbbb0',outline='#626d69')
    d.line((30,26,102,26),fill='#dedbd0',width=2)
    r=Random(243)
    for i in range(60):
        x,y=r.randrange(34,100),r.randrange(18,25);xx=x+r.randrange(-9,10);yy=y-r.randrange(5,17)
        d.line((x,y,xx,yy),fill=r.choice(('#536b60','#697e6c')),width=2)
        d.polygon([(xx-3,yy+1),(xx,yy-3),(xx+4,yy-4),(xx+2,yy)],fill=r.choice(('#5a7963','#8eaa86','#a2b495')))
    im.save(PROP/'dream_plaza_atrium_seats.png')
def river_overlook():
    # Layer the First Bridge over the existing pale far skyline. Side elevation is
    # interpretive: iron trusses and two real road/rail decks, not a cable bridge.
    im=Image.new('RGBA',(384,72));d=ImageDraw.Draw(im);r=Random(1957)
    for x in range(384):
        yy=38+round(2*sin(x/48))+round(2*sin(x/21))
        d.line((x,yy,x,70),fill='#91b1ac')
        d.line((x,yy,x,yy+1),fill='#a7beb3')
    for i in range(100):
        x,y=r.randrange(384),r.randrange(42,69)
        d.line((x,y,min(383,x+r.randrange(3,18)),y),fill=r.choice(('#a5bdb0','#839f9b','#aebeb0')))
    for i in range(4):
        x=27+i*84;y=32-i
        d.polygon([(x-3,y+5),(x+4,y+5),(x+5,60),(x+2,63),(x-3,62)],fill='#788c85')
        d.line((x-2,y+6,x-2,58),fill='#a2a894')
    for i in range(24):
        x=-8+i*14;y=27-round(x/120)
        d.line([(x,y+8),(x+7,y),(x+14,y+8)],fill='#657e7b',width=2)
        d.line((x,y,x,y+9),fill='#687d78')
        d.line((x,y,x+14,y),fill='#7a9188',width=2)
        d.line((x,y+9,x+14,y+9),fill='#596e70',width=2)
        d.line((x,y-2,x+14,y-2),fill='#a3a995',width=1)
    for i in range(9):
        x=2+i*34;y=27-round(x/120)-6
        d.line((x,y+3,x,y),fill='#82968a');d.point((x-1,y),fill='#a1ae96')
    for x,y in [(75,52),(226,48)]:
        d.polygon([(x-7,y),(x+9,y),(x+6,y+3),(x-4,y+3)],fill='#6c8785')
        d.line((x-2,y-2,x+4,y-2),fill='#cfcbad')
    # Foreground foliage breaks up the far end of the screen and hides the crop.
    for i in range(100):
        x=r.randrange(327,408);y=63-int((x-325)/4)+r.randrange(-4,8)
        d.ellipse((x-7,y-4,x+7,71),fill=r.choice(('#66877a','#6e8f7b','#879b7d')))
    im.save(PROP/'snake_hill_first_bridge.png')
if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--art',action='store_true');args=parser.parse_args()
    if args.art:tiles();camphor();gate();pagoda();pool();beds();seating();river_overlook()
