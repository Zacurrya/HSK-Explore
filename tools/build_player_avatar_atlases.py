#!/usr/bin/env python3
"""Original HSK Explore traveller sprites. Only rebuilds dedicated player PNGs.

Pillow required. All contours and highlights are hand-authored pixel clusters.
Use --write to explicitly export the runtime atlases; --proof PATH saves a
nearest-neighbour contact sheet for visual review. The NPC art is untouched.
"""
from argparse import ArgumentParser
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "assets/art/characters/traveller"
W, H = 64, 96
HEAD = 42  # biggest face/hair detail row; compact banks store only these rows
SOUTH, WEST, NORTH, EAST = range(4)
# shadow, midtone, lit plane, highlight; indexed exactly as in legacy saves
SKIN = (
    ("a56e62", "daa88c", "f4c6a5", "ffe3c5"),
    ("936251", "c28a6e", "e9ad82", "f7c49a"),
    ("774638", "a96a4e", "cb8963", "e4aa78"),
    ("573634", "834e3c", "a46346", "c88760"),
    ("382831", "5f3b37", "7d4d42", "a26750"),
)
# deepest crease plus shadow, base, lit plane, highlight, hue-shift sparkle
HAIR = (
    ("212432","2b2a37","363241","464251","5d5661","726775"),
    ("31232b","4d302c","694238","835344","9f6a50","bd825e"),
    ("39262e","65322f","933f33","aa5540","c5754d","e29562"),
    ("47312c","775337","b0824d","d6ac68","eac587","ffe0a5"),
    ("323241","525363","737582","9095a6","adb8c4","d5dce1"),
    ("292438","3c3059","554575","6c578e","8673a4","a68ab0"),
)
EYE = ("49332e", "397378", "527345", "495f94", "855437")
# neutral outline, shadow, body, lit, trim, lining/pin
TOP = (
    ("242b40","313950","4b5671","667485","b7b28c","a79d80"),  # slate jacket
    ("353343","636677","a49e8c","c5baa5","526e71","dbc8a6"),  # sailor stripes
    ("2b273d","46445e","625c80","7d729a","c3af8f","e2cb9e"),  # varsity
    ("26333c","384d55","536b72","708588","b0baae","8ba997"),  # sea-green hoodie
    ("342d38","5c4145","815953","966953","b79172","ccb292"),  # rust plaid
    ("252b43","323b59","44587e","607699","b6bbbf","c3a471"),  # Indigo
    ("3f2c37","6b3f46","9c5757","bf756b","dfaa92","f2c59c"),  # Coral
    ("423833","725339","b1854c","ca9e59","debc81","edce91"),  # Sunflower
)


def canvas(w=W, h=H):
    return Image.new("RGBA", (w,h))


class Pixels:
    def __init__(self, direction, dy=0, dx=0, h=H):
        self.im = canvas(h=h)
        self.d = ImageDraw.Draw(self.im)
        self.left = direction == WEST
        self.dx, self.dy = dx, dy

    def xy(self, pt):
        x, y = pt
        x += self.dx
        return (W-1-x if self.left else x, y+self.dy)

    def poly(self, c, points):
        self.d.polygon([self.xy(p) for p in points], fill="#"+c)

    def line(self, c, points, w=1):
        self.d.line([self.xy(p) for p in points], fill="#"+c, width=w)

    def rect(self, c, x0, y0, x1, y1):
        a,b = self.xy((x0,y0)),self.xy((x1,y1))
        self.d.rectangle((min(a[0],b[0]), a[1], max(a[0],b[0]), b[1]), fill="#"+c)


def motion(direction, phase):
    # Stable screen-ground position. Lift alternate steps and counter-swing arms.
    return 0 if phase in (0,2) else -1, (0,-6,0,6)[phase]


def face(direction, phase, colour):
    bob,_ = motion(direction,phase)
    p = Pixels(direction,bob)
    shadow,mid,lit,glow = SKIN[colour]
    edge = "322831"
    if direction in (SOUTH,NORTH):
        p.poly(edge,[(22,16),(26,12),(38,12),(43,17),(43,21),(45,22),(45,27),
                     (41,32),(37,35),(36,40),(27,40),(27,35),(22,31),(19,26),(19,22),(21,21)])
        p.poly(shadow,[(23,17),(26,14),(37,13),(41,18),(41,22),(44,23),(43,27),
                       (40,29),(38,33),(35,35),(35,39),(28,39),(28,34),(23,30),(21,26),(20,23),(23,22)])
        if direction == SOUTH:
            p.poly(mid,[(24,17),(35,15),(40,18),(40,26),(38,27),(37,31),(34,34),(28,34),(24,30),(22,25)])
            p.poly(lit,[(24,19),(29,17),(36,18),(39,22),(38,27),(35,31),(28,32),(25,29),(23,24)])
            p.line(glow,[(24,22),(24,24),(26,25)])
            p.rect(mid,31,26,32,28)
            p.line(shadow,[(30,31),(33,31)])
            p.rect(mid,29,29,32,29)
        else:
            p.poly(mid,[(26,22),(38,23),(41,27),(37,31),(34,32),(34,37),(29,37),(29,32),(25,28)])
            p.line(lit,[(21,23),(21,25)])
            p.line(lit,[(42,23),(42,25)])
    else:
        p.poly(edge,[(21,16),(26,12),(36,12),(40,16),(42,22),(45,25),(45,28),(42,29),
                     (41,33),(37,36),(35,36),(35,40),(26,41),(26,35),(23,31),(21,29),(20,22)])
        p.poly(shadow,[(22,16),(27,13),(36,14),(39,18),(41,23),(44,26),(41,28),
                       (40,33),(37,35),(34,35),(34,39),(27,40),(27,34),(24,30),(22,29),(21,23)])
        p.poly(mid,[(28,16),(37,16),(39,20),(40,24),(43,26),(40,27),(40,32),(37,34),
                    (30,33),(28,30),(26,31),(24,28),(24,24),(27,22)])
        p.poly(lit,[(32,18),(37,18),(39,21),(39,24),(41,26),(38,27),(39,30),(35,31),(31,28)])
        p.line(shadow,[(37,30),(40,30)])
        p.line(glow,[(37,23),(38,25),(40,26)])
        p.line(lit,[(25,26),(25,28)])
    return p.im


def features(direction, phase, tint, shape=0, brow=-1, closed=False):
    bob,_ = motion(direction,phase)
    p = Pixels(direction,bob)
    if direction == NORTH:
        return p.im
    eyes = [24,35] if direction==SOUTH else [35]
    if brow>=0:
        for x in eyes:
            y = 21 if brow==1 else 22
            p.line("46303a",[(x,y+1),(x+1,y),(x+3,y),(x+4,y+int(brow==1))],1+brow//2)
    else:
        for x in eyes:
            y = 25
            if closed:
                p.line("392935",[(x,y),(x+1,y+1),(x+3,y+1),(x+4,y)])
            else:
                p.line("42303a",[(x,y),(x+2,y-int(shape==0)),(x+4,y)])
                p.rect("e9d6c5",x+1,y+1,x+3,y+1)
                p.rect(EYE[tint],x+2,y,x+2+(shape==0),y+1)
                if shape==1:
                    p.rect(EYE[tint],x+2,y+2,x+2,y+2)
    return p.im


def coiffure(direction, phase, style, colour):
    bob,_ = motion(direction,phase)
    p = Pixels(direction,bob)
    ink,dark,core,lit,hi,sheen = HAIR[colour]
    front,back = direction==SOUTH,direction==NORTH
    face_side = not (front or back)

    # Additional hairstyle pieces behind the crown (bob, knots, gathered locs).
    if style==1:
        for x in (21,42) if not face_side else (20,):
            p.poly(ink,[(x-5,18),(x+3,18),(x+3,32),(x+2,36),(x-4,37),(x-6,32)])
            p.poly(dark,[(x-4,19),(x+2,19),(x+2,31),(x,35),(x-4,34)])
            p.line(core,[(x-3,23),(x-2,30),(x-2,33)],2)
    if style in (3,4):
        centers = ((19,13),(44,12)) if style==3 and not face_side else ((25 if face_side else 33,10),)
        for x,y in centers:
            p.poly(ink,[(x-7,y-2),(x-4,y-7),(x+1,y-8),(x+6,y-5),(x+8,y),(x+5,y+5),(x-4,y+6),(x-7,y+2)])
            p.poly(core,[(x-6,y-2),(x-3,y-6),(x+3,y-6),(x+6,y-3),(x+6,y+1),(x+2,y+4),(x-3,y+4)])
            p.line(lit,[(x-3,y),(x-2,y-3),(x+2,y-4),(x+4,y-3)],2)
            p.line(dark,[(x-2,y+4),(x+3,y+3),(x+6,y)],2)
    if style==7:
        locs = [19,22,42,46] if front else ([16,19,22,26,30,33,38,42,46] if back else [16,19,22,26])
        for i,x in enumerate(locs):
            end = 35+(i%3)*2
            p.line(ink,[(x,18),(x-1,25),(x+1,end-3),(x,end)],4)
            p.line(core,[(x-1,21),(x,29),(x,end-2)],2)
            if i%3==0:
                p.line(hi,[(x-1,end-5),(x+1,end-5)])

    # Tapered sideburns and crown. Face-facing edges intentionally differ.
    if face_side:
        fringe = {
            0:[(39,21),(35,18),(31,21),(28,19),(28,27),(24,26),(23,32),(19,34)],
            1:[(41,22),(37,20),(31,19),(28,21),(27,27),(22,28),(22,34),(17,36)],
            2:[(42,23),(37,21),(34,21),(29,19),(28,24),(23,23),(23,32),(19,32)],
            3:[(40,21),(37,18),(32,17),(29,20),(27,23),(24,22),(22,31),(20,33)],
            4:[(41,19),(35,18),(30,19),(27,23),(23,24),(21,31),(18,31)],
            5:[(41,21),(37,20),(32,19),(28,22),(25,24),(22,29),(19,31)],
            6:[(44,24),(40,22),(36,23),(33,21),(29,24),(25,23),(23,30),(17,33)],
            7:[(42,21),(36,20),(31,19),(27,24),(24,28),(21,31),(17,33)],
            8:[(42,19),(36,20),(30,20),(27,22),(22,23),(21,28),(18,30)],
        }[style]
        sides = [(19,33),(17,26),(17,19)] if style not in (1,6,7) else [(16,33),(15,24),(16,17)]
        top = [(20,14),(23,10),(29,8),(33,9),(38,10),(41,14),(43,17)]
    else:
        front_fringe = {
            0:[(43,25),(40,23),(39,20),(35,20),(31,18),(27,22),(25,21),(23,24),(21,24),(20,29)],
            1:[(44,30),(41,29),(41,22),(34,21),(27,20),(23,24),(23,30),(19,31)],
            2:[(44,26),(42,26),(41,22),(38,21),(35,23),(32,20),(28,21),(26,23),(22,22),(21,26),(18,27)],
            3:[(44,25),(42,26),(40,21),(35,19),(31,18),(27,21),(24,22),(22,25),(20,25)],
            4:[(43,24),(41,24),(38,20),(34,18),(29,19),(25,21),(22,24),(20,25)],
            5:[(43,24),(41,22),(39,20),(34,20),(29,19),(25,21),(23,23),(21,24),(20,26)],
            6:[(46,27),(42,25),(39,23),(36,23),(33,21),(30,22),(27,24),(24,22),(20,26),(17,29)],
            7:[(44,26),(41,23),(37,22),(35,19),(31,20),(27,21),(24,24),(20,27)],
            8:[(44,25),(41,23),(38,22),(35,21),(28,20),(24,22),(22,24),(20,27)],
        }[style]
        y_end = (31,37,32,29,30,29,32,35,28)[style]
        back_fringe = [(44,y_end-3),(40,y_end-2),(37,y_end),(32,y_end-1),(28,y_end),(23,y_end-2),(20,y_end-4),(18,y_end-5)]
        fringe = front_fringe if front else back_fringe
        sides = [(18,27),(18,20),(19,15)]
        top = [(22,12),(27,9),(33,8),(39,10),(43,14),(45,19)]

    if style==0:
        top = top[:2] + [(28,7),(32,8),(34,5),(38,8)] + top[4:]
    elif style in (2,6,8):
        left = 16 if not face_side else 16
        right = 46 if not face_side else 44
        rise = {2:0,6:-2,8:0}[style]
        wide = 3 if style==6 else 0
        top = [(left-wide,16),(left+1-wide,12),(left+5,10+rise),(left+6,7+rise),
               (left+10,7+rise),(left+13,5+rise),(left+18,6+rise),(left+23,7+rise),
               (right-4,10+rise),(right-1+wide,12),(right+1+wide,17),(right+wide,21)]
    elif style in (4,5):
        top = [(x,y+2) for x,y in top]

    p.poly(ink,sides+top+fringe)
    # Brush broad planes first and reserve strongest contrast for the part/temple.
    if face_side:
        p.poly(dark,[(20,21),(23,14),(33,11),(40,15),(41,19),(34,18),(30,20),(25,21),(22,24),(22,29),(19,31)])
        p.poly(core,[(21,19),(25,13),(32,12),(37,13),(38,16),(33,17),(29,17),(25,20),(22,21)])
    else:
        p.poly(dark,[(20,20),(23,14),(29,11),(38,12),(43,17),(43,22),(39,20),(32,19),(25,21),(21,24)])
        p.poly(core,[(22,19),(25,14),(30,12),(36,13),(41,16),(40,18),(36,17),(32,16),(27,19),(23,21)])
    if style in (2,6,8):
        # Small irregular curl clusters, not noisy dithering.
        pearls = [(21,15),(24,10),(28,12),(32,8),(36,11),(40,14),(24,17),(33,16)]
        if back: pearls += [(27,23),(35,25),(39,22)]
        for i,(x,y) in enumerate(pearls):
            if style==6: y-=1
            p.poly(lit if i%3 else hi,[(x,y),(x+2,y-1),(x+3,y),(x+3,y+1),(x+1,y+1),(x,y+2)])
        if style==8:
            p.line(core,[(20,23),(22,22),(25,22)],1)
    else:
        p.line(lit,[(23,16),(27,13),(33,11),(38,12)],2)
        p.line(hi,[(26,14),(30,12),(33,12)],1)
        p.line(core,[(22,20),(26,18),(31,17),(37,16)])
        if back:
            p.line(core,[(29,21),(29,25),(30,27)],2)
            p.line(lit,[(36,19),(39,22),(39,24)])
        elif style==0:
            p.line(lit,[(34,8),(37,10),(39,13)])
        elif style==7:
            p.line(lit,[(24,17),(29,14),(36,13)],2)
    return p.im


def bottom(direction, phase, preset):
    _,stride = motion(direction,phase)
    p = Pixels(direction)
    edge,s,d,l = (
        ("242630","353d49","484c59","636675"),
        ("2c2934","534946","6c5a52","857064"),
        ("252931","374548","4b5b5c","657473"),
        ("222733","363d49","4b5566","657582"),
    )[preset]
    profile = direction in (EAST,WEST)
    centers = (29,34) if profile else (26,37)
    order = (-1,1)
    for i,side in enumerate(order):
        x = centers[i]
        swing = (stride + int(phase==2))*side
        up = (4 if swing<0 else 0) if profile else ((5 if swing<0 else 0) + (3 if phase==2 and side==1 else 0))
        tip = x+swing if profile else x+side
        knee = x+swing//2 if profile else x+side*(phase!=0)
        p.poly(edge,[(x-6,57),(x+6,57),(x+6,65),(knee+5,75-up//2),
                     (tip+4,87-up),(tip-4,88-up),(knee-5,75-up//2),(x-6,66)])
        p.poly(s if i==0 and profile else d,
               [(x-5,60),(x+4,60),(x+4,66),(knee+4,76-up//2),
                (tip+3,86-up),(tip-3,87-up),(knee-4,76-up//2),(x-5,67)])
        p.line(d if i==0 and profile else l,[(x-3,63),(knee-2,76-up//2),(tip-2,86-up)])
        p.line(s,[(knee,78-up//2),(knee+2,78-up//2)])
        shoe = ("a08d75","9e8980","879991","a49689")[preset]
        if profile:
            p.poly(edge,[(tip-4,85-up),(tip+3,85-up),(tip+5,88-up),(tip+10,89-up),
                         (tip+10,93-up),(tip+8,94-up),(tip-4,94-up),(tip-5,91-up)])
            p.poly(s,[(tip-3,86-up),(tip+2,86-up),(tip+4,89-up),(tip+8,90-up),(tip+9,92-up),(tip-4,92-up)])
            p.line(shoe,[(tip-3,93-up),(tip+7,93-up),(tip+9,92-up)])
            p.line(l,[(tip+2,88-up),(tip+5,90-up)])
        else:
            p.poly(edge,[(tip-4,85-up),(tip+4,85-up),(tip+5,90-up),
                         (tip+5,93-up),(tip+3,95-up),(tip-4,95-up),(tip-6,93-up),(tip-5,90-up)])
            p.poly(s,[(tip-4,87-up),(tip+3,87-up),(tip+4,90-up),(tip+4,93-up),
                       (tip+3,94-up),(tip-4,94-up),(tip-5,92-up)])
            if direction==SOUTH:
                p.line(l,[(tip-3,90-up),(tip,89-up),(tip+3,90-up)])
            p.line(shoe,[(tip-4,94-up),(tip+3,94-up)])
    return p.im


def mount(direction, _phase, preset):
    p = Pixels(direction)
    edge,shadow,face,light = (
        ("242630","353d49","484c59","636675"),
        ("2c2934","534946","6c5a52","857064"),
        ("252931","374548","4b5b5c","657473"),
        ("222733","363d49","4b5566","657582"),
    )[preset]
    side = direction in (EAST,WEST)
    if side:
        legs = [((32,62),(42,69),(37,85)), ((26,61),(38,68),(27,82))]
    else:
        legs = [((26,63),(21,73),(23,83)), ((38,63),(43,72),(41,86))]
    for i, ((x,y),(k,j),(a,b)) in enumerate(legs):
        p.poly(edge,[(x-5,y-6),(x+5,y-7),(k+5,j-3),(k+4,j+2),(a+3,b+1),(a-4,b+1),(k-4,j+2),(x-5,y)])
        p.poly(face if i==1 else shadow,[(x-4,y-5),(x+4,y-6),(k+4,j-2),(k+3,j+1),(a+2,b),(a-3,b),(k-3,j+1),(x-4,y)])
        p.line(light if i==1 else face,[(x-2,y),(k-2,j+1),(a-2,b-1)])
        p.poly(edge,[(a-4,b-1),(a+3,b-1),(a+5,b+1),(a+7 if side else a+5,b+2),(a+5,b+4),(a-5,b+4)])
        p.line("a49689",[(a-4,b+3),(a+5,b+3)])
    return p.im


def sleeves(direction, phase):
    bob, stride = motion(direction,phase)
    if direction in (EAST,WEST):
        # Torso partly obscures the far arm; movement leads with alternating hands.
        return [(34,38+bob,36-stride,58+bob,True), (27,37+bob,27+stride,60+bob,False)]
    spread = (0,1,0,1)[phase]
    return [(20,39+bob,16-spread,59+bob+(stride//3),False),
            (43,39+bob,47+spread,59+bob-(stride//3),False)]


def jacket(direction, phase, style):
    bob,_ = motion(direction,phase)
    p = Pixels(direction)
    pal = TOP[style]
    ink,dark,main,lit,trim,tag = pal
    profile,back = direction in (EAST,WEST),direction==NORTH
    lo,hi = (23,39) if profile else (19,44)
    right = 36 if profile else 40
    end = (60,57,59,60,60,61,58,64)[style]+bob

    def sleeve(x,y,a,b,far=False):
        c = dark if far else main
        p.poly(ink,[(x-3,y-1),(x+4,y),(a+4,b-5),(a+3,b),(a-4,b),(a-5,b-5)])
        p.poly(c,[(x-3,y),(x+3,y+1),(a+3,b-5),(a+2,b-1),(a-3,b-1),(a-4,b-5)])
        p.line(dark if far else lit,[(x-2,y+2),(a-2,b-6)])
        p.line(trim if style in (2,6) else dark,[(a-3,b-2),(a+2,b-2)])
    loc = sleeves(direction,phase)
    for arm in loc:
        if arm[-1] or not profile:
            sleeve(*arm)
    p.poly(ink,[(lo,37+bob),(lo+6,34+bob),(36,34+bob),(hi,37+bob),(hi,45+bob),
                (hi-3,end-1),(hi-5,end),(lo+3,end),(lo+1,end-2),(lo-1,43+bob)])
    p.poly(dark,[(lo,38+bob),(lo+6,35+bob),(37,35+bob),(hi-1,38+bob),(hi-1,44+bob),
                 (hi-4,end-2),(hi-5,end-1),(lo+3,end-1),(lo+2,end-3)])
    p.poly(main,[(lo+1,38+bob),(lo+7,35+bob),(36,36+bob),(hi-2,38+bob),
                 (right,end-4),(lo+4,end-2),(lo+2,end-4),(lo,42+bob)])
    p.line(lit,[(lo+2,39+bob),(lo+6,37+bob),(lo+9,37+bob)],2)
    p.line(lit,[(lo+3,44+bob),(lo+4,51+bob),(lo+4,end-4)])
    p.line(dark,[(lo+3,end-2),(hi-6,end-2)])
    seam = 37 if profile else 32
    if back:
        p.line(dark,[(lo+4,41+bob),(lo+9,42+bob),(hi-4,41+bob)])
        p.line(lit,[(lo+8,41+bob),(hi-5,41+bob)])
    else:
        p.poly("303842",[(seam-5,35+bob),(seam+4,35+bob),(seam+2,40+bob),(seam,45+bob),(seam-2,41+bob)])
        p.poly(trim,[(seam-4,35+bob),(seam+3,35+bob),(seam+1,39+bob),(seam-1,40+bob)])
        p.line(dark,[(seam,43+bob),(seam,end-2)])

    if style==1:
        for y in (45,49,54):
            p.line(trim,[(lo+4,y+bob),(hi-4,y+bob)])
        p.line(tag,[(lo+5,48+bob),(lo+9,48+bob)])
    elif style==2:
        p.line(trim,[(lo+4,end-2),(hi-5,end-2)])
        p.line(tag,[(lo+5,end-3),(hi-6,end-3)])
        if not back:
            p.rect(tag,lo+6,43+bob,lo+8,46+bob)
    elif style==3:
        if back:
            p.poly(ink,[(lo+4,35+bob),(hi-4,35+bob),(hi-5,43+bob),(seam,47+bob),(lo+5,43+bob)])
            p.poly(lit,[(lo+6,35+bob),(hi-6,35+bob),(hi-7,41+bob),(seam,45+bob),(lo+7,42+bob)])
        else:
            p.line(trim,[(seam-3,39+bob),(seam-3,46+bob)])
            p.line(tag,[(seam+2,39+bob),(seam+2,44+bob)])
            p.poly(dark,[(lo+9,53+bob),(hi-7,53+bob),(hi-6,57+bob),(lo+7,57+bob)])
    elif style==4:
        for y in (43,48,54):
            p.line(lit,[(lo+4,y+bob),(hi-4,y+bob)])
        for x in range(lo+5,hi-4,5):
            p.line(dark,[(x,42+bob),(x,end-3)])
            p.rect(trim,x,48+bob,x,48+bob)
    elif style==5:
        # Indigo: field overshirt, folded chest pocket and brass zipper pull.
        if not back:
            p.rect(dark,lo+5,44+bob,lo+11,48+bob)
            p.line(lit,[(lo+5,44+bob),(lo+11,44+bob)])
            p.rect(tag,seam+1,43+bob,seam+1,44+bob)
    elif style==6:
        # Coral: windbreaker yoke and centre storm flap.
        p.line(trim,[(lo+4,44+bob),(hi-3,44+bob)])
        p.line(tag,[(lo+5,43+bob),(hi-4,43+bob)])
        if not back:
            p.line(dark,[(lo+7,51+bob),(lo+10,54+bob)])
    elif style==7:
        # Sunflower: collar, double seams, applied patch pockets on a longer coat.
        p.line(trim,[(lo+4,40+bob),(lo+7,37+bob),(seam-4,36+bob)])
        if not back:
            for x in ([lo+4] if profile else [lo+4,hi-10]):
                p.rect(dark,x,54+bob,x+5,60+bob)
                p.rect(lit,x+1,55+bob,x+5,59+bob)
                p.rect(trim,x+1,55+bob,x+5,55+bob)
            for y in (45,49,54):
                p.rect(tag,seam+1,y+bob,seam+1,y+bob)
    for arm in loc:
        if profile and not arm[-1]:
            sleeve(*arm)
    return p.im


def hands(direction, phase, skin):
    p = Pixels(direction)
    shade,mid,lit,_ = SKIN[skin]
    for _,_,x,y,_ in sleeves(direction,phase):
        p.poly("352a34",[(x-3,y),(x+2,y),(x+3,y+3),(x+1,y+7),(x-2,y+7),(x-4,y+4)])
        p.poly(shade,[(x-2,y),(x+2,y),(x+2,y+3),(x,y+6),(x-2,y+5),(x-3,y+3)])
        p.poly(mid,[(x-2,y+1),(x+1,y+1),(x+1,y+3),(x,y+5),(x-2,y+4)])
        p.line(lit,[(x-1,y+1),(x-1,y+3)])
    return p.im


def build_bank(count, fn, height=H, phases=4):
    image = canvas(W*4,height*phases*count)
    for index in range(count):
        for phase in range(phases):
            for face in range(4):
                cell = fn(face,phase,index)
                if height!=H:
                    cell = cell.crop((0,0,W,height))
                image.paste(cell,(face*W,(index*phases+phase)*height))
    return image


def banks():
    items = {
        "skin": build_bank(5, lambda d,p,i: combine(face(d,p,i),hands(d,p,i))),
        "legs": build_bank(4, bottom),
        "mounted": build_bank(4, mount, phases=1),
        "coats": build_bank(len(TOP), jacket),
        "eyes": build_bank(15, lambda d,p,i: features(d,p,i%5,i//5), HEAD),
        "brows": build_bank(3, lambda d,p,i: features(d,p,0,brow=i), HEAD),
        "blink": build_bank(1, lambda d,p,i: features(d,p,0,closed=True), HEAD, 1),
    }
    for hue in range(len(HAIR)):
        items[f"hair_{hue}"] = build_bank(9, lambda d,p,i: coiffure(d,p,i,hue), HEAD)
    return items


def combine(*layers):
    image = canvas()
    for layer in layers:
        image.alpha_composite(layer)
    return image


def proof(path):
    image = Image.new("RGB",(4*W,len(HAIR)*H),"#b3b6a0")
    for i in range(len(HAIR)):
        for d in range(4):
            for phase in (i%4,):
                head = face(d,phase,i%5)
                head.alpha_composite(features(d,phase,i%5,i%3))
                head.alpha_composite(features(d,phase,0,brow=i%3))
                head.alpha_composite(coiffure(d,phase,i,i))
                sprite = combine(bottom(d,phase,i%4),jacket(d,phase,i+2),hands(d,phase,i%5),head)
                image.paste(sprite,(W*d,H*i),sprite)
    path.parent.mkdir(parents=True,exist_ok=True)
    image.resize((4*W*2,len(HAIR)*H*2),Image.Resampling.NEAREST).save(path)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--proof", type=Path)
    args = parser.parse_args()
    if args.write:
        ROOT.mkdir(parents=True,exist_ok=True)
        for k,v in banks().items():
            v.save(ROOT/(k+".png"), optimize=True)
    if args.proof:
        proof(args.proof)
    if not (args.write or args.proof):
        parser.print_help()
