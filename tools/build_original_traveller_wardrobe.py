#!/usr/bin/env python3
"""Draw extra player tops and accessories on the restored 64×96 traveller rig.
Requires Pillow; --write exports original four-direction walk/idle atlases.
"""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw

ART=Path(__file__).resolve().parents[1]/"assets/art/characters"
W,H=64,96
SOUTH,WEST,NORTH,EAST=range(4)
CAMP,TRACK,KNIT,RAIN=range(4)
# Trim is a distinct accent, not a global overlay on the base player's shirt.
DYES=[
 ("25272a","374239","495541","68714e","87946f","9eae7e","c4ae81"),
 ("232333","343044","4c4a68","646b8e","8094af","b3aa90","ebc998"),
 ("362e34","5c4950","9b7967","b9957c","d0b193","dec8a1","eccfaf"),
 ("312935","543b44","89524f","b86b5e","cd8171","ed9d88","f4c1a4"),
]


def dress(top,face,phase,style):
    base=top.copy()
    px=base.load()
    tones=DYES[style]
    for y in range(50,83):
        for x in range(W):
            red,g,b,a=px[x,y]
            if not a: continue
            lum=(red*30+g*59+b*11)/100
            band=sum(lum>i for i in [25,40,62,92,132])
            if band==5 and face in (SOUTH,WEST,EAST) and style in (CAMP,RAIN):
                chosen="c9bba2" if style==CAMP else "685957"
            elif band==5 and style in (TRACK,KNIT):
                chosen=tones[3]
            else:
                chosen=tones[band]
            px[x,y]=tuple(int(chosen[i:i+2],16) for i in range(0,6,2))+(a,)

    detail=Image.new("RGBA",(W,H))
    d=ImageDraw.Draw(detail)
    shadow,low,main,lit,bright,edge,accent=["#"+c for c in tones]
    lift=phase%2
    def coords(pts):
        return [(63-x if face==WEST else x,y+lift) for x,y in pts]
    def line(color,pts,w=1):
        d.line(coords(pts),color,width=w)
    def poly(color,pts):
        d.polygon(coords(pts),color)
    front=face==SOUTH
    profile=face in (WEST,EAST)
    if style==CAMP:
        if front:
            poly(lit,[(22,53),(28,52),(31,54),(27,59),(23,58)])
            poly(bright,[(34,52),(40,52),(42,56),(38,59),(33,54)])
            for x in (21,36):
                poly(low,[(x,62),(x+7,61),(x+7,68),(x+1,69)])
                line(bright,[(x,62),(x+7,62)],2)
                line(accent,[(x+4,64),(x+4,64)])
            line(low,[(31,57),(31,77)])
            line(accent,[(32,67),(32,67)])
        elif profile:
            poly(bright,[(29,53),(38,53),(39,55),(33,57),(30,56)])
            poly(low,[(28,62),(35,63),(35,69),(28,69)])
            line(lit,[(28,62),(34,62)])
            line(accent,[(30,63),(30,64)])
        else:
            line(lit,[(21,55),(26,54),(38,54),(42,55)],2)
            line(low,[(20,61),(28,61),(37,60),(43,59)])
            line(bright,[(27,74),(40,74)])
    elif style==TRACK:
        # Athletic piping follows the sleeve in each quarter.
        if profile:
            line(bright,[(33,54),(34,60),(33,67),(33,70)],3)
            line(accent,[(32,54),(33,60),(32,67),(32,70)])
            line(shadow,[(42,57),(44,68),(44,75)])
        else:
            line(bright,[(22,54),(18,61),(16,67),(16,71)],3)
            line(bright,[(41,55),(45,61),(47,67),(47,71)],3)
            line(accent,[(21,54),(17,62),(16,69)])
            line(accent,[(42,55),(46,62),(47,69)])
            if front:
                line(lit,[(23,53),(28,55),(37,55),(41,53)],2)
                line(low,[(31,56),(31,76)])
                line(accent,[(31,58),(31,59)],2)
            else:
                line(low,[(21,59),(42,59)])
    elif style==KNIT:
        # Continuous jersey body, unlike the open layer of the original jacket.
        inner = [(24,54),(40,54),(42,62),(43,73),(38,77),(23,77),(21,72),(22,61)]
        if profile:
            inner=[(29,54),(39,53),(42,60),(44,69),(43,76),(25,76),(23,71),(25,58)]
        poly(lit,inner)
        if front:
            line(low,[(24,53),(28,57),(35,57),(39,53)],2)
            line(bright,[(29,58),(35,58)])
        else:
            line(low,[(24 if not profile else 30,54),(37 if not profile else 40,54)],2)
        for y in (63,65,69,73):
            line(main,[(25,y),(26 if not profile else 39,y)])
            line(bright,[(30,y),(38,y)])
        line(main,[(24,75),(40,75)],2)
        line(edge,[(26,76),(38,76)])
    else:
        # Weather shell: stand collar, storm flap and a welded shoulder yoke.
        if profile:
            line(lit,[(28,55),(35,53),(41,54)],3)
            line(bright,[(27,59),(38,60),(41,61)],2)
            line(low,[(29,66),(32,66),(35,69)],2)
            line(accent,[(30,67),(34,67)])
        else:
            poly(low,[(20,57),(25,53),(38,53),(44,57),(42,61),(21,61)])
            line(accent,[(20,58),(25,56),(38,56),(43,58)])
            if front:
                poly(lit,[(27,53),(35,53),(35,76),(28,76)])
                line(low,[(30,53),(30,76)],2)
                line(accent,[(31,57),(31,60)])
                line(low,[(20,69),(23,66),(26,66)],2)
                line(low,[(37,66),(40,66),(43,69)],2)
            else:
                line(bright,[(21,61),(27,61),(38,61),(43,60)],2)
    # A pocket or stripe can never create a square outside an animated sleeve.
    alpha=top.getchannel("A")
    dpx=detail.load()
    for y in range(49,83):
        for x in range(W):
            if dpx[x,y][3] > alpha.getpixel((x,y)):
                dpx[x,y]=(*dpx[x,y][:3],alpha.getpixel((x,y)))
    base.alpha_composite(detail)
    return base


def eyewear(face,style):
    im=Image.new("RGBA",(W,H))
    if face==NORTH:
        return im
    d=ImageDraw.Draw(im)
    frame="#493b37" if style==0 else "#283644"
    glint="#c2a47a" if style==0 else "#9ba7a4"
    centers=[24,39] if face==SOUTH else [20 if face==WEST else 43]
    for x in centers:
        a,b=x-5,x+5
        if style==0:
            pts=[(a+2,37),(b-2,37),(b,39),(b,44),(b-2,46),(a+2,46),(a,44),(a,39),(a+2,37)]
        else:
            pts=[(a,37),(b,37),(b+1,39),(b,45),(a,45),(a-1,42),(a,37)]
        d.line(pts,frame,1)
        d.line([(x-3,37),(x-1,37)],glint,1)
        if face!=SOUTH:
            direction=1 if face==WEST else -1
            d.line([(x+direction*5,39),(x+direction*10,39),(x+direction*12,41)],frame,1)
    if face==SOUTH:
        d.line([(29,40),(32,39),(34,40)],frame,1)
    return im


def carry(face,phase,style):
    im=Image.new("RGBA",(W,H))
    d=ImageDraw.Draw(im)
    dy=phase%2
    def xy(pt):
        x,y=pt
        return (63-x if face==WEST else x,y+dy)
    def poly(c,pts):
        d.polygon([xy(p) for p in pts],c)
    def line(c,pts,w=1):
        d.line([xy(p) for p in pts],c,width=w)
    ink="#202921"
    if style==0:  # stone-coloured sling, one strap
        if face in (SOUTH,NORTH):
            y0=54
            flip=face==NORTH
            cx=23 if flip else 41
            a=41 if flip else 23
            line(ink,[(a,y0),(cx,70)],4)
            line("#a19675",[(a,y0+1),(cx,71)],2)
        else:
            cx=30
            line(ink,[(37,53),(34,60),(29,70)],4)
            line("#a19675",[(37,53),(33,60),(29,70)],2)
        poly(ink,[(cx-7,67),(cx+6,67),(cx+8,70),(cx+7,78),(cx+5,80),(cx-6,79),(cx-8,75)])
        poly("#71694f",[(cx-7,69),(cx+6,68),(cx+7,71),(cx+6,77),(cx+4,79),(cx-5,78),(cx-7,75)])
        line("#ac9f7a",[(cx-6,70),(cx+5,69),(cx+6,70)],2)
        line("#d1ba83",[(cx-3,72),(cx+4,72)])
        line("#352e2d",[(cx-3,73),(cx+4,73)])
    else:  # small olive daypack with roll-top and two independent straps
        if face==SOUTH:
            for x in (23,40):
                line(ink,[(x,53),(x,57),(x-1,64),(x-1,70)],4)
                line("#688158",[(x+1,54),(x,59),(x,68)],2)
                line("#bcad7c",[(x-1,61),(x+1,61)])
        else:
            cx=31 if face==NORTH else 21
            poly(ink,[(cx-10,58),(cx-7,55),(cx+6,55),(cx+10,58),(cx+12,65),(cx+11,76),
                      (cx+7,80),(cx-10,78),(cx-13,74),(cx-12,62)])
            poly("#536848",[(cx-9,59),(cx-6,56),(cx+6,56),(cx+9,59),(cx+11,65),
                            (cx+10,75),(cx+7,78),(cx-9,77),(cx-12,73),(cx-11,62)])
            line("#8c9d69",[(cx-8,58),(cx+7,58),(cx+8,60)],2)
            line(ink,[(cx-10,63),(cx+9,63)],2)
            line("#9dac77",[(cx-9,62),(cx+8,62)])
            poly("#647c52",[(cx-7,69),(cx+7,69),(cx+7,75),(cx+5,76),(cx-7,75)])
            line("#c3a36c",[(cx-2,63),(cx+1,63),(cx+1,65),(cx-2,65)],1)
            if face!=NORTH:
                line(ink,[(28,55),(33,56),(33,62),(32,70)],3)
                line("#879367",[(28,56),(32,57),(32,66)])
    return im


def bank(count,draw):
    sheet=Image.new("RGBA",(4*W,4*H*count))
    for option in range(count):
        for phase in range(4):
            for face in range(4):
                sheet.paste(draw(option,phase,face),(face*W,(option*4+phase)*H))
    return sheet


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true")
    if parser.parse_args().write:
        original=Image.open(ART/"tops/tops.png").convert("RGBA")
        def coat(option,phase,face):
            x,y=face*W,phase*H
            return dress(original.crop((x,y,x+W,y+H)),face,phase,option)
        acc=ART/"accessories"
        acc.mkdir(exist_ok=True)
        bank(4,coat).save(ART/"tops/player_extra_tops.png",optimize=True)
        bank(2,lambda opt,phase,face:eyewear(face,opt)).save(acc/"player_eyewear.png",optimize=True)
        bank(2,lambda opt,phase,face:carry(face,phase,opt)).save(acc/"player_bags.png",optimize=True)
    else:
        parser.print_help()
