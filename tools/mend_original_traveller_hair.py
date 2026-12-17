#!/usr/bin/env python3
"""Patch the original traveller's extra hair (player only) and append six styles.

All art stays on the original 64×96 head rig. The legacy hair and body PNGs
are read-only source layers; nothing here rewrites NPCs, faces or uniforms.
Requires Pillow. Run with --write to replace only the two player hair banks.
"""
from argparse import ArgumentParser
from collections import Counter, deque
from pathlib import Path

from PIL import Image, ImageDraw

ART = Path(__file__).resolve().parents[1] / "assets/art/characters"
W,H = 64,96
SOUTH,WEST,NORTH,EAST = range(4)


def transparency_holes(layer, height):
    px=layer.load()
    seen=set()
    for y in range(height):
        for x in range(W):
            if (x,y) in seen or px[x,y][3]>=96:
                continue
            queue=deque([(x,y)])
            seen.add((x,y))
            hole=[]
            while queue:
                x0,y0=queue.popleft()
                hole.append((x0,y0))
                for u,v in ((x0-1,y0),(x0+1,y0),(x0,y0-1),(x0,y0+1)):
                    if 0<=u<W and 0<=v<height and (u,v) not in seen and px[u,v][3]<96:
                        seen.add((u,v))
                        queue.append((u,v))
            if all(0<u<W-1 and 0<v<height-1 for u,v in hole):
                yield hole


def repair(hair, body, style):
    hair=hair.copy()
    # Extra Afro and twin buns were authored wider than the original temples.
    # Reduce their lateral wings without changing the height of their silhouettes.
    widths={3:52,6:51}
    if style in widths:
        left,top,right,bottom=hair.getbbox()
        width=min(right-left,widths[style])
        sliced=hair.crop((left,0,right,H)).resize((width,H),Image.Resampling.NEAREST)
        dst=Image.new("RGBA",(W,H))
        dst.paste(sliced,((right+left-width)//2,0))
        hair=dst
    combined=body.copy()
    combined.alpha_composite(hair)
    for hole in transparency_holes(combined,60):
        if len(hole)>32:
            continue
        # Pull the nearest shade from the original hair. Extend only over
        # unpainted pixels, never onto the original face, ears or neckline.
        shades=Counter(hair.getpixel((x+dx,y+dy)) for x,y in hole
                       for dx,dy in ((-2,0),(-1,0),(0,-2),(0,-1),(0,1),(0,2),(1,0),(2,0))
                       if 0<=x+dx<W and 0<=y+dy<H and hair.getpixel((x+dx,y+dy))[3]>=200)
        shade=next(iter(shades.most_common(1)),((56,56,56,255),1))[0]
        for x,y in hole:
            if body.getpixel((x,y))[3]<96 and hair.getpixel((x,y))[3]<96:
                hair.putpixel((x,y),shade)
    return hair


class Painter:
    INK=23
    SHADE=36
    MAIN=56
    LIT=74
    SHEEN=89

    def __init__(self):
        self.image=Image.new("RGBA",(W,H))
        self.d=ImageDraw.Draw(self.image)

    def line(self,c,pts,w=1):
        self.d.line(pts,(c,c,c,255),w)

    def shape(self,c,pts):
        self.d.polygon(pts,(c,c,c,255))

    def catch(self,c,pts):
        self.d.line(pts,c,2)

    def sheen(self,rows):
        for i,pts in enumerate(rows):
            self.line(self.LIT if i%2 else self.MAIN,pts,2+i%2)
            if i%2:
                self.line(self.SHEEN,pts[:-1],1)


def front(look):
    p=Painter()
    if look==0:  # swept side part, low at the temples with asymmetrical lift
        p.shape(p.INK,[(9,34),(10,23),(15,16),(21,12),(25,9),(31,9),(35,5),
                       (41,8),(45,13),(49,16),(53,23),(54,33),(50,39),(47,37),
                       (46,30),(39,30),(32,27),(26,23),(22,25),(22,32),(17,39),(13,38)])
        p.shape(p.MAIN,[(12,30),(14,24),(20,18),(28,13),(34,9),(40,11),(45,15),
                        (50,23),(50,32),(46,29),(39,28),(32,25),(27,21),(22,23),(19,30),(16,36)])
        p.line(p.SHADE,[(28,19),(34,25),(40,27),(46,27)],3)
        p.sheen([[(16,26),(22,18),(30,14),(36,13)],[(25,18),(31,13),(36,10),(42,13)],
                 [(36,17),(42,20),(46,24)]])
    elif look==1:  # tied low, clean part at the forehead
        p.shape(p.INK,[(11,33),(11,24),(15,17),(20,12),(27,10),(38,10),(46,14),
                       (51,20),(53,29),(52,38),(47,42),(46,36),(46,31),(42,31),
                       (36,28),(32,22),(30,22),(26,28),(22,31),(18,31),(18,39),(14,42)])
        p.shape(p.MAIN,[(13,27),(16,19),(23,15),(30,13),(38,13),(44,16),(49,21),
                        (50,30),(49,37),(47,33),(44,28),(37,26),(32,19),
                        (29,20),(24,26),(18,29),(16,36),(14,33)])
        p.sheen([[(19,24),(25,20),(29,16)],[(16,28),(22,20),(29,15)],
                 [(36,16),(43,20),(48,25)],[(36,15),(42,17),(46,21)]])
    elif look==2:  # hanging curtain bangs, deliberately open at eye height
        p.shape(p.INK,[(10,36),(10,24),(14,17),(19,12),(26,8),(31,9),(36,7),(43,10),
                       (49,15),(53,24),(53,37),(50,44),(46,45),(45,41),(48,35),(46,32),
                       (42,31),(37,27),(33,20),(31,20),(27,27),(24,31),(19,34),(18,42),(14,45)])
        p.shape(p.MAIN,[(12,33),(13,24),(18,17),(24,13),(29,12),(29,20),(25,26),(19,31),(16,40),
                        (13,36)])
        p.shape(p.MAIN,[(34,12),(40,11),(45,15),(50,21),(51,30),(50,37),(48,40),(49,34),
                        (46,30),(41,28),(37,23),(34,17)])
        p.sheen([[(15,28),(19,21),(24,17)],[(21,21),(24,16),(28,14)],
                 [(37,15),(42,16),(46,22)],[(43,15),(47,20),(49,26)]])
    else:  # close taper, clipped silhouette and small visible edge-up
        p.shape(p.INK,[(13,35),(13,25),(16,20),(20,17),(24,15),(40,15),(46,18),
                       (49,22),(51,28),(50,35),(47,37),(46,32),(45,29),(41,28),
                       (22,28),(19,30),(18,35),(16,37)])
        p.shape(p.SHADE,[(15,30),(16,24),(21,19),(27,17),(39,17),(45,19),(48,23),
                         (49,30),(47,32),(43,28),(39,26),(23,26),(19,28),(16,32)])
        p.shape(p.MAIN,[(16,27),(20,21),(26,19),(38,18),(45,20),(47,24),(44,26),(42,24),(23,25)])
        p.line(p.LIT,[(21,22),(25,21),(38,20),(43,21)],2)
        p.line(p.SHEEN,[(27,20),(36,19)],1)
    return p.image


def new_style(look,face):
    if look in range(4):
        return front(look) if face==SOUTH else rear(look) if face==NORTH else side(look)
    if look==5:
        # Low gathered knot: the ears and foreface stay clear. The knot reads
        # off-centre at the nape in profile and broadens the back silhouette.
        if face==SOUTH:
            base=front(1)
            d=ImageDraw.Draw(base)
            d.line([(27,33),(30,28),(31,23)],(64,64,64,255),1)
            return base
        p=Painter()
        cx=34 if face==NORTH else 13
        p.shape(p.INK,[(cx-9,49),(cx-6,44),(cx+3,43),(cx+8,46),(cx+10,51),(cx+7,56),(cx,58),(cx-6,56),(cx-9,54)])
        p.shape(p.MAIN,[(cx-7,49),(cx-4,45),(cx+3,45),(cx+7,48),(cx+7,53),(cx+2,56),(cx-4,54),(cx-7,53)])
        p.line(p.LIT,[(cx-4,51),(cx-2,48),(cx+4,48),(cx+6,50)],2)
        p.catch((117,103,83,255),[(cx-5,46),(cx+4,45)])
        p.image.alpha_composite(rear(1).crop((0,0,64,49)) if face==NORTH else side(0))
        return p.image
    # Textured crop, with a broken fringe and short tapered nape.
    p=Painter()
    if face==SOUTH:
        p.shape(p.INK,[(11,32),(12,24),(15,20),(17,17),(22,15),(24,12),(28,14),(31,11),(36,12),
                       (39,12),(42,15),(47,15),(51,19),(53,25),(53,31),(50,36),(47,37),
                       (44,33),(39,35),(37,32),(33,34),(29,31),(24,34),(21,33),(18,38),(14,37)])
        p.shape(p.MAIN,[(14,28),(17,21),(22,17),(28,16),(33,14),(40,16),(46,18),(50,23),
                        (50,30),(47,33),(42,30),(37,32),(32,29),(26,31),(22,30),(18,34)])
        p.sheen([[(18,27),(20,22),(25,19)],[(25,22),(29,17),(34,16)],[(31,25),(35,21),(40,20)],
                 [(40,25),(44,22),(48,24)],[(22,29),(27,27),(30,26)]])
    elif face==NORTH:
        p.image.alpha_composite(rear(3))
        p.shape(p.MAIN,[(15,32),(15,23),(18,19),(24,16),(28,14),(34,13),(40,14),(45,18),
                        (50,25),(50,31),(47,35),(39,33),(31,34),(24,33),(19,34)])
        p.sheen([[(21,25),(25,20),(31,18)],[(29,23),(32,19),(38,18)],[(38,27),(44,23),(47,26)]])
    else:
        p.image.alpha_composite(side(3))
        p.shape(p.INK,[(13,31),(14,23),(20,17),(25,15),(29,13),(34,13),(39,14),(43,15),
                       (47,18),(51,22),(51,29),(48,32),(44,29),(39,31),(34,29),(29,31),(25,33),(20,32)])
        p.shape(p.MAIN,[(16,26),(22,20),(28,17),(35,16),(41,18),(47,21),(49,26),(45,27),
                        (39,27),(34,25),(29,28),(24,28),(20,32),(17,31)])
        p.sheen([[(19,26),(24,22),(29,20)],[(26,24),(29,19),(36,18)],[(34,25),(39,21),(44,22)]])
    return p.image


def rear(look):
    p=Painter()
    if look==1:
        p.shape(p.INK,[(30,44),(35,45),(38,50),(39,59),(36,64),(31,64),(28,60),(29,53),(27,50)])
        p.shape(p.MAIN,[(32,45),(36,48),(36,53),(37,58),(35,61),(31,62),(30,58),(31,54),(29,50)])
        p.line(p.LIT,[(33,51),(34,55),(34,59)],2)
        p.catch((70,110,113,255),[(30,50),(36,49)])
    if look==3:
        p.shape(p.INK,[(13,40),(13,26),(17,20),(25,15),(41,15),(47,19),(51,27),
                       (51,39),(47,47),(39,51),(26,51),(18,47)])
        p.shape(p.MAIN,[(15,39),(15,26),(20,21),(25,18),(41,17),(46,21),(49,27),(49,38),
                        (45,44),(39,47),(27,47),(20,44)])
        p.line(p.SHADE,[(19,41),(25,45),(39,45),(46,42)],3)
        p.line(p.LIT,[(21,23),(29,20),(40,20),(45,22)],2)
    else:
        hull=[
            [(10,37),(11,23),(18,15),(23,11),(28,9),(36,10),(40,7),(48,14),(53,24),(53,38),
             (49,45),(43,50),(37,53),(26,53),(17,48),(12,42)],
            [(11,34),(11,24),(15,18),(21,13),(28,10),(39,10),(46,14),(51,21),(53,32),(51,39),
             (45,45),(36,49),(29,50),(23,46),(17,42),(13,39)],
            [(10,41),(10,24),(15,16),(22,11),(30,9),(37,9),(46,13),(51,19),(53,29),(53,41),
             (50,49),(43,53),(37,50),(28,52),(21,53),(14,50),(11,47)],
        ][look]
        p.shape(p.INK,hull)
        p.shape(p.SHADE,[(13,38),(14,25),(20,17),(30,13),(39,13),(46,17),(51,24),
                         (51,37),(47,44),(39,48),(27,48),(17,44)])
        p.shape(p.MAIN,[(15,31),(18,23),(27,17),(37,15),(46,19),(49,27),(45,38),(39,42),
                        (30,43),(23,41),(17,37)])
        if look==2:
            p.line(p.MAIN,[(15,37),(18,42),(19,47),(21,48)],4)
            p.line(p.MAIN,[(46,38),(45,43),(42,47)],3)
        p.sheen([[(16,32),(22,23),(28,20)],[(20,29),(29,20),(36,17)],
                 [(34,21),(41,22),(46,27)],[(33,24),(29,31),(27,40)],
                 [(44,26),(39,35),(37,42)]])
    return p.image


def side(look):
    p=Painter()
    if look==1:
        p.shape(p.INK,[(14,40),(19,44),(19,48),(16,51),(16,55),(18,59),(16,64),(11,63),(8,59),(9,54),(7,50),(10,45)])
        p.shape(p.MAIN,[(14,43),(17,46),(16,50),(14,54),(16,58),(15,61),(12,61),(10,58),(11,54),(10,51)])
        p.line(p.LIT,[(13,50),(12,55),(14,58)],2)
        p.catch((70,110,113,255),[(12,45),(17,46)])
    if look==3:
        arch=[(13,40),(13,27),(17,21),(23,17),(28,15),(42,15),(47,19),(50,24),
              (49,30),(46,31),(44,27),(36,27),(31,30),(29,34),(25,35),
              (24,43),(25,48),(19,48),(15,44)]
        solid=[(15,35),(16,26),(21,21),(28,18),(42,18),(46,20),(48,25),
               (44,25),(37,25),(31,28),(27,32),(23,35),(23,43),(20,46),(16,41)]
    else:
        arch=[
          [(9,32),(12,24),(16,17),(22,13),(27,11),(33,7),(40,8),(45,11),(49,16),(52,23),(51,30),
           (48,32),(46,27),(42,29),(37,29),(31,27),(29,32),(27,34),(25,33),(24,38),(23,45),
           (19,50),(13,46),(10,41)],
          [(10,35),(11,24),(17,17),(23,13),(30,11),(40,11),(47,16),(51,22),(51,28),(46,30),(44,27),
           (36,28),(31,30),(28,33),(25,35),(24,40),(23,47),(18,50),(13,47),(11,40)],
          [(10,36),(11,24),(16,17),(22,12),(28,10),(35,9),(43,10),(48,15),(52,21),(52,27),
           (49,30),(46,28),(42,31),(37,31),(34,33),(31,35),(27,37),(26,42),(25,48),
           (20,52),(14,52),(10,47)],
        ][look]
        solid=[(12,33),(15,23),(23,17),(33,13),(41,13),(47,18),(51,23),
               (47,25),(43,25),(37,26),(32,28),(28,31),(26,32),(22,36),(21,43),(18,47),(13,44)]
    p.shape(p.INK,arch)
    p.shape(p.SHADE,solid)
    p.shape(p.MAIN,[(15,32),(19,23),(25,18),(33,16),(40,15),(46,19),(44,23),
                    (38,22),(32,24),(24,28),(20,34),(17,38)] if look!=3 else
                   [(18,27),(23,22),(29,19),(42,19),(46,22),(43,24),(33,24),(27,26),(21,30)])
    p.sheen([[(17,30),(22,24),(30,20)],[(22,25),(29,20),(37,17),(42,17)],
             [(35,20),(42,20),(46,22)]])
    if look==2:
        p.line(p.MAIN,[(15,37),(15,43),(18,48),(22,48)],3)
        p.line(p.LIT,[(15,35),(16,41),(18,45)],2)
    return p.image


def banks():
    old=Image.open(ART/"hair/extra_hair.png").convert("RGBA")
    body=Image.open(ART/"body/custom_body.png").convert("RGBA")
    mended=Image.new("RGBA",old.size)
    fresh=Image.new("RGBA",(W*4,H*4*6))
    patches=0
    for phase in range(4):
        for face in range(4):
            x=face*W
            anchor=phase*H
            head=body.crop((x,anchor,x+W,anchor+H))
            for i in range(6):
                y=anchor+i*H*4
                source=old.crop((x,y,x+W,y+H))
                fixed=repair(source,head,i+3)
                patches+=int(source.tobytes()!=fixed.tobytes())
                mended.paste(fixed,(x,y))
            for i in range(6):
                face_cel=new_style(i,face)
                if face==WEST:
                    face_cel=face_cel.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                face_cel=repair(face_cel,head,9+i)
                fresh.paste(face_cel,(x,anchor+i*H*4))
    print("Repaired player-only legacy cels:",patches)
    return mended,fresh


if __name__=="__main__":
    parser=ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true")
    args=parser.parse_args()
    if args.write:
        legacy,new = banks()
        legacy.save(ART/"hair/player_hair_repairs.png",optimize=True)
        new.save(ART/"hair/player_hair_styles.png",optimize=True)
    else:
        parser.print_help()
