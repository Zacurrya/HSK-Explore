#!/usr/bin/env python3
"""Paint independent, transparent Chongqing distance-building sprites.

The profiles are original pixel artwork. No pixels are sampled from reference
photographs, and no skyline strip is emitted by this utility.
"""
from dataclasses import dataclass
from pathlib import Path
from random import Random
from PIL import Image, ImageChops, ImageDraw
from paint_chongqing_streets import blend, rgb, shade

OUT = Path(__file__).resolve().parents[1] / "assets/art/props/chongqing_skyline"


@dataclass(frozen=True)
class Tower:
    width: int
    height: int
    profile: str
    frontage: str
    color: str
    bays: int
    step: int


TOWERS = {
    "wfc_crystal": Tower(51,143,"crystal","curtain","738f98",7,8),
    "yingli_crown": Tower(46,132,"spire","curtain","79949c",5,7),
    "yuzhong_office_terraces": Tower(73,122,"setbacks","curtain","7b9396",9,7),
    "yuzhong_banded_hotel": Tower(47,117,"raised","stone","909593",6,8),
    "minquan_housing": Tower(53,100,"duplex","housing","8b978d",6,7),
    "yuzhong_warehouse_block": Tower(61,76,"podium","stone","88948e",9,7),
    "ridge_pencil_residence": Tower(38,109,"raised","housing","7d9290",4,8),
    "northbank_finance": Tower(46,132,"prism","curtain","758c9b",6,8),
    "jiangbei_waterfront_office": Tower(61,120,"broad","curtain","778e98",7,7),
    "jiangbei_cluster_residence": Tower(53,90,"duplex","housing","8a9b9b",6,7),
    "jiangbei_low_riverfront": Tower(66,57,"podium","stone","8f9f9e",8,7),
}


def design(w,h,kind):
    """Hand-placed facade profile front, shaded return, and special roof."""
    r=w-5
    if kind=="crystal":
        front=[(3,h-3),(3,26),(9,23),(14,14),(20,17),(23,11),(27,15),(r-6,18),(r-5,h-3)]
        side=[(r-6,18),(r+1,23),(r+2,h-5),(r-5,h-3)]
        crown=[(9,24),(14,14),(20,17),(23,11),(27,15),(r-6,18),(r-10,26),(25,22),(17,27)]
        return front,side,crown,(4,29,r-6)
    if kind=="spire":
        front=[(5,h-3),(6,39),(11,34),(12,29),(18,27),(21,16),(25,21),(29,17),(33,30),(r-3,34),(r-5,h-3)]
        side=[(33,30),(r,33),(r+1,h-5),(r-5,h-3)]
        crown=[(10,36),(13,29),(18,27),(21,16),(25,21),(29,17),(33,30),(r-4,35),(23,31)]
        return front,side,crown,(6,42,r-6)
    if kind=="setbacks":
        front=[(3,h-3),(3,43),(11,43),(11,20),(25,20),(25,11),(r-13,11),(r-13,29),(r-6,29),(r-6,h-3)]
        side=[(r-13,11),(r-6,15),(r-6,27),(r+2,32),(r+2,h-5),(r-6,h-3),(r-6,29),(r-13,29)]
        crown=[(25,11),(r-13,11),(r-17,15),(25,15)]
        return front,side,crown,(4,23,r-7)
    if kind=="raised":
        front=[(4,h-3),(4,21),(11,21),(11,14),(17,14),(17,9),(r-10,9),(r-9,14),(r-7,14),(r-7,21),(r-4,21),(r-4,h-3)]
        side=[(r-10,9),(r,15),(r+1,h-5),(r-4,h-3),(r-4,21),(r-7,21),(r-7,14),(r-9,14)]
        crown=[(11,14),(17,14),(17,9),(r-10,9),(r-9,14),(r-18,17),(11,17)]
        return front,side,crown,(5,22,r-5)
    if kind=="duplex":
        front=[(3,h-3),(3,16),(13,16),(13,11),(r-17,11),(r-14,19),(r-6,19),(r-6,27),(r-3,27),(r-3,h-3)]
        side=[(r-17,11),(r-9,14),(r-6,19),(r+1,23),(r+1,h-6),(r-3,h-3),(r-3,27),(r-6,27),(r-6,19),(r-14,19)]
        crown=[(4,17),(13,16),(13,11),(r-17,11),(r-19,14),(r-27,14),(r-27,18),(4,19)]
        return front,side,crown,(4,24,r-4)
    if kind=="podium":
        front=[(3,h-3),(3,25),(7,25),(7,15),(19,15),(19,11),(r-13,11),(r-12,20),(r-5,20),(r-4,h-3)]
        side=[(r-13,11),(r-7,15),(r-5,19),(r+1,22),(r+1,h-5),(r-4,h-3),(r-5,20),(r-12,20)]
        crown=[(7,15),(19,15),(19,11),(r-13,11),(r-17,15),(26,15),(26,17),(7,18)]
        return front,side,crown,(4,25,r-5)
    if kind=="prism":
        front=[(5,h-3),(4,23),(7,18),(17,16),(23,17),(29,10),(r-8,14),(r-4,22),(r-5,h-3)]
        side=[(r-8,14),(r+1,19),(r+1,h-5),(r-5,h-3),(r-4,22)]
        crown=[(7,19),(17,16),(23,17),(29,10),(r-8,14),(r-5,22),(29,16),(21,22),(7,23)]
        return front,side,crown,(5,25,r-6)
    x=r-13
    front=[(3,h-3),(3,22),(8,17),(18,16),(x,16),(r-5,20),(r-4,h-3)]
    side=[(x,16),(r+2,22),(r+2,h-6),(r-4,h-3),(r-5,20)]
    crown=[(8,17),(18,16),(x,16),(r-5,20),(r-10,23),(3,22)]
    return front,side,crown,(4,24,r-5)


def paint(key,t,dusk):
    w,h=t.width,t.height
    base=blend(t.color,"535875",.63) if dusk else rgb(t.color)
    dark=shade(base,-26 if dusk else -22)
    side_tone=shade(base,-14 if dusk else -16)
    roof=shade(base,13 if dusk else 18)
    glaze=blend(base,"93a5b3" if dusk else "b4c6c3",.28)
    shadow=shade(base,-11)
    ink=blend(base,"393d58" if dusk else "40535e",.39)
    warm=rgb("d7a47b" if dusk else "b9b7a4")
    front,side,crown,(left,top,right)=design(w,h,t.profile)
    img=Image.new("RGBA",(w,h))
    d=ImageDraw.Draw(img)
    s=Random(sum(ord(c) for c in key)*27)
    clip=Image.new("L",(w,h))
    ImageDraw.Draw(clip).polygon(front,fill=255)
    d.polygon(side,fill=side_tone)
    d.line(side+[side[0]],fill=dark)
    d.polygon(front,fill=base)
    d.line(front+[front[0]],fill=ink)
    # Façade highlight and reflections are clipped to the silhouette, not
    # an overall shadow silhouette. Strip widths break up large flat expanses.
    facade=Image.new("RGBA",img.size)
    p=ImageDraw.Draw(facade)
    for x in range(left,right):
        a=10 if x<left+4 else 6 if (x-left)%9 in (2,3,4) else -6 if x>right-7 else 0
        if a:
            p.line((x,top-8,x,h-3),fill=shade(base,a))
    if t.frontage=="curtain":
        p.polygon([(left+6,top+20),(left+13,top+14),(right,top+42),(right,top+47)],
                  fill=blend(base,"a0b1b4",.24))
        p.polygon([(left+17,h-24),(left+11,h-33),(right-3,h-78),(right-1,h-72)],
                  fill=blend(base,"a9b7b6",.14))
        for x in range(left+3,right-1,max(3,(right-left)//t.bays)):
            p.line((x,top-5,x,h-5),fill=glaze)
            p.line((x+1,top-5,x+1,h-5),fill=shadow)
    for row,y in enumerate(range(top,h-9,t.step)):
        if t.frontage!="curtain" or row%4==0:
            p.line((left,y+4,right,y+4),fill=shadow)
            if t.frontage=="housing":
                p.line((left,y+3,right,y+3),fill=shade(base,13))
        for col in range(t.bays):
            x=round(left+2+col*(right-left-3)/t.bays)
            ww=max(1,min(3,(right-left)//t.bays-2))
            on = s.randrange(13) < (3 if dusk and t.frontage=="curtain" else 2)
            window=blend(base,warm,s.uniform(.52,.86)) if dusk and on else shade(base,s.choice((-18,-13,-11,-7,9,11)))
            if t.frontage=="stone" and col%3==1 and not on:
                window=shade(base,-19)
            p.rectangle((x,y,x+ww,y+(2 if t.frontage!="housing" else 3)),fill=window)
            if on and dusk:
                p.point((x+ww,y),fill=shade(window,19))
            elif col%2==1:
                p.line((x,y-1,x+ww,y-1),fill=shade(base,11))
        a=right+2+(row*3)%3
        if row%3!=1:
            d.line((a,y+1,min(w-4,a+2),y+1),fill=blend(side_tone,glaze,.32))
    img.paste(facade,(0,0),ImageChops.multiply(facade.getchannel("A"),clip))
    d=ImageDraw.Draw(img)
    d.polygon(crown,fill=roof)
    d.line(crown+[crown[0]],fill=shade(base,7))
    if t.profile=="crystal":
        d.line([(10,25),(17,17),(20,24),(23,12),(30,22),(37,16)],fill=glaze)
        d.line([(23,11),(23,3)],fill=roof)
        d.line([(22,10),(28,10)],fill=shade(base,8))
        if dusk:
            d.point((23,3),fill=warm)
            d.line([(13,24),(17,22),(24,21),(32,23)],fill=blend(roof,warm,.30))
    if t.profile=="spire":
        d.line([(21,16),(23,4)],fill=roof)
        if dusk:
            d.point((23,4),fill=shade(warm,18))
    d.line((front[0][0]+1,h-4,front[-1][0]-1,h-4),fill=shade(base,-17))
    (OUT/("dusk" if dusk else "day")).mkdir(parents=True,exist_ok=True)
    img.save(OUT/("dusk" if dusk else "day")/(key+".png"),optimize=True)


if __name__=="__main__":
    for key,tower in TOWERS.items():
        paint(key,tower,False)
        paint(key,tower,True)
