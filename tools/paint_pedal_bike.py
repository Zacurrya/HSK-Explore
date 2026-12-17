"""Pixel-authored shared bicycle rig. Only run with --replace to export atlases."""
import argparse
from pathlib import Path
from math import cos, pi, sin
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
W, H = 72, 76
# Same restrained ink and turquoise as the original shared pedal bike.
INK = '#1f1a26'
TREAD = '#343841'
RIM = '#9dafa9'
SPOKE = '#5d7078'
STEEL = '#adbec0'
TEAL = '#367a82'
TEAL_LIGHT = '#67a8a1'
TEAL_DARK = '#21454e'
SADDLE = '#473130'
WICKER = '#9c6c45'
WICKER_LIT = '#c5a671'
SHADOW = (32, 27, 37, 58)
SLEEVE = '#356299'
SLEEVE_SHADE = '#213759'
SLEEVE_LIGHT = '#4e81b0'
SKIN = '#ebbd87'
SKIN_SHADE = '#a97658'
DENIM = '#3e384d'
DENIM_LIGHT = '#595466'
DENIM_DARK = '#292638'
SHOE = '#8b8396'
SOLE = '#ded6d0'

# Short-throw crank fits the 40px traveller rather than the bike silhouette.
# Indexed right, up, left, down; far foot is two phases out of step.
PEDALS = [(37,59),(34,54),(28,59),(33,64),(38,59)]
FRONT_PEDALS = [(61,54),(57,50),(56,50),(62,54)]
HIP = (25,50)
PROFILE_ARM = [(32,41),(39,45),(47,42)]
SHOULDERS = {0: [(28,42),(44,42)], 2: [(28,44),(44,44)]}
GRIPS = {0: [(25,47),(47,47)],1: [(25,40),(22,42)],2: [(25,42),(47,42)],3: [(46,40),(49,42)]}


def cel():
    im = Image.new('RGBA',(W,H))
    return im, ImageDraw.Draw(im)


def line(d, points, ink, width=1):
    d.line(points,ink,width,joint='curve')


def tube(d, points, colour=TEAL, shine=None, width=4):
    line(d,points,INK,width+2)
    line(d,points,colour,width)
    if shine:
        line(d,[(x,y-1) for x,y in points],shine)


def wheel(d,x,y,phase,profile=True):
    if profile:
        d.ellipse((x-10,y-10,x+10,y+10),INK)
        d.ellipse((x-9,y-9,x+9,y+9),TREAD)
        d.ellipse((x-7,y-7,x+7,y+7),RIM)
        # The lane stays visible through the wheels.
        d.ellipse((x-6,y-6,x+6,y+6),(0,0,0,0))
        for k in range(5):
            angle = (k*2*pi/5+phase*pi/10)
            d.line((x,y,x+round(6*cos(angle)),y+round(6*sin(angle))),SPOKE)
        d.rectangle((x-1,y-1,x+1,y+1),INK)
        d.point((x,y),STEEL)
        for j in range(3):
            angle = phase*pi*.5+j*pi*.66
            d.point((x+round(9*cos(angle)),y+round(9*sin(angle))),STEEL)
    else:
        d.rounded_rectangle((x-4,y-15,x+4,y),3,INK)
        d.rounded_rectangle((x-2,y-14,x+2,y-1),2,TREAD)
        for j in range(0,11,3):
            d.line((x-2,y-13+j+phase%3,x+2,y-13+j+phase%3),SPOKE)


def base(face,phase):
    im,d = cel()
    if face in (1,3):
        d.ellipse((3,69,68,73),SHADOW)
        wheel(d,13,61,phase)
        wheel(d,59,61,phase)
        # Chain stay, step-through frame, head tube and front fork.
        tube(d,[(13,61),(33,59),(26,51),(13,61)],TEAL_DARK,width=3)
        tube(d,[(26,51),(34,57),(47,49),(48,45)],TEAL,TEAL_LIGHT)
        tube(d,[(33,59),(47,51)],TEAL,TEAL_LIGHT,width=3)
        tube(d,[(48,45),(55,51),(59,61)],TEAL,TEAL_LIGHT,width=3)
        tube(d,[(26,50),(28,54)],SPOKE,STEEL,width=2)
        d.polygon([(18,49),(29,49),(32,51),(30,53),(20,53),(17,51)],INK)
        d.line((18,50,26,50),SADDLE,2)
        d.line((19,52,24,52),'#916157')
        # Rear rack and safety reflector.
        d.line((6,50,20,50),INK,3)
        d.line((7,50,19,50),STEEL)
        d.rectangle((5,51,7,53),'#a64b4e',INK)
        d.ellipse((30,56,36,62),INK)
        d.rectangle((32,58,34,60),STEEL)
        grounded = [PEDALS[(phase+2)%4],PEDALS[phase]] if phase<4 else [PEDALS[4]]
        for x,y in grounded:
            line(d,[(33,59),(x,y+1)],SPOKE,2)
            d.line((x-3,y+1,x+3,y+1),INK,2)
        if face==1:
            im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    else:
        d.ellipse((22,69,50,73),SHADOW)
        wheel(d,36,58 if face==0 else 62,phase,False)
        wheel(d,36,71,phase,False)
        # Given the top-down camera the near tyre contacts at y71 in both views.
        tube(d,[(36,48),(35,58),(36,65)],TEAL,TEAL_LIGHT,3)
        d.rounded_rectangle((31,49,41,54),2,INK)
        d.line((33,50,39,50),SADDLE,2)
        d.point((34,51),'#a06658')
        tube(d,[(30,55),(36,56),(42,55)],TEAL_DARK,width=3)
        d.rectangle((33,55,39,59),TEAL,INK)
        d.line((35,57,37,57),STEEL)
        for idx,x in enumerate([27,45]):
            y=FRONT_PEDALS[(phase+idx*2)%4][0]+1 if phase<4 else 62
            d.line((x,y,36,y-1),SPOKE)
            d.line((x-2,y,x+2,y),INK,2)
    return im


def controls(face,_=0):
    im,d=cel()
    if face in (1,3):
        tube(d,[(48,47),(44,42),(46,39),(50,40)],SPOKE,STEEL,2)
        line(d,[(44,40),(47,40)],INK,3)
        d.line((46,41,50,41),STEEL)
        d.rectangle((48,40,51,43),INK)
        d.line((50,40,51,40),'#806a5e')
        # Only the rim, fork and tiny lamp occlude the rider in profile.
        d.rectangle((55,46,62,50),TEAL_DARK,INK)
        d.line((57,47,61,47),TEAL_LIGHT)
        d.point((62,47),'#efe3a9')
        if face==1:
            im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    elif face==0:
        tube(d,[(24,46),(27,49),(32,51),(39,51),(45,49),(48,46)],SPOKE,STEEL,2)
        d.line((24,46,26,48),INK,3)
        d.line((46,48,48,46),INK,3)
        d.polygon([(28,53),(44,53),(42,59),(30,59)],WICKER,INK)
        d.line((27,53,45,53),INK,3)
        d.line((28,53,44,53),WICKER_LIT)
        for x in (31,34,37,40,43): d.line((x,55,x,57),WICKER_LIT)
        d.rectangle((34,60,38,62),INK)
        d.line((35,61,37,61),STEEL)
    else:
        # Behind the rider's back, with both bar ends around the sleeves.
        tube(d,[(24,41),(29,43),(36,44),(43,43),(48,41)],SPOKE,STEEL,2)
        d.line((23,41,27,43),INK,3)
        d.line((45,43,49,41),INK,3)
        d.rectangle((34,56,38,60),INK)
        d.line((35,57,37,57),'#af5150')
    return im


def limb(d, points, highlight, under, width):
    line(d,points,INK,width+2)
    line(d,points,under,width)
    line(d,[(x,y-1) for x,y in points],highlight,max(1,width-2))


def heel(d,x,y,near,side):
    # Cleated profile shoe and small light sole, resting on pedal or ground.
    if side:
        xy=[(x-3,y-3),(x+1,y-3),(x+4,y-1),(x+4,y+1),(x-3,y+1)]
    else:
        xy=[(x-2,y-3),(x+2,y-3),(x+3,y),(x+2,y+2),(x-3,y+2)]
    d.polygon(xy,SHOE if near else DENIM_LIGHT,INK)
    d.line((x-2,y,x+3 if side else x+2,y),SOLE if near else '#7c7782')


def leg(face,phase,near):
    im,d=cel()
    if face in (1,3):
        if near:
            # The near hip sits directly on the saddle. Knees pivot around
            # the crank instead of reusing the walk sprites.
            knees=[(36,52),(35,49),(33,53),(33,56),(30,59)]
            p=(30,70) if phase==4 else PEDALS[phase]
            limb(d,[HIP,knees[phase],(p[0],p[1]-3)],DENIM_LIGHT,DENIM,5)
        else:
            knees=[(34,51),(33,55),(36,52),(35,49),(36,52)]
            p=PEDALS[4] if phase==4 else PEDALS[(phase+2)%4]
            limb(d,[(26,50),knees[phase],(p[0],p[1]-3)],DENIM,DENIM_DARK,4)
        heel(d,*p,near,True)
        if face==1:
            im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    else:
        for i,x in enumerate([27,45]):
            if near!=(i==(0 if face==0 else 1)): continue
            sign=1 if i else -1
            y,knee=FRONT_PEDALS[(phase+i*2)%4] if phase<4 else ((69,59) if near else (62,53))
            limb(d,[(36+sign*5,49),(x+sign,knee),(x,y-3)],
                 DENIM_LIGHT if near else DENIM,DENIM if near else DENIM_DARK,5 if near else 4)
            heel(d,x,y,near,False)
    return im


def arms(face,_=0):
    im,d=cel()
    if face in (1,3):
        # From sleeve, out to bent elbow, then around the near grip.
        start,crease,end=PROFILE_ARM if face==3 else [(W-1-x,y) for x,y in PROFILE_ARM]
        limb(d,[start,crease,end],SLEEVE_LIGHT,SLEEVE,4)
        d.line((crease[0]-1,crease[1]+1,crease[0]+1,crease[1]+1),SLEEVE_SHADE)
    else:
        for (sx,sy),(ex,ey) in zip(SHOULDERS[face],GRIPS[face]):
            dx=1 if ex>36 else -1
            via=(sx+dx*2,sy+4 if face==0 else sy+2)
            limb(d,[(sx,sy),via,(ex,ey)],SLEEVE_LIGHT,SLEEVE,4)
            d.point((via[0],via[1]),SLEEVE_SHADE)
    return im


def hands(face,_=0):
    im,d=cel()
    for i,(x,y) in enumerate(GRIPS[face]):
        if face in (1,3) and i==0:
            continue # The far grip reads just beyond the near hand.
        d.polygon([(x-2,y-1),(x+1,y-1),(x+2,y),(x+1,y+2),(x-2,y+1)],INK)
        d.line((x-1,y,x+1,y),SKIN,2)
        d.point((x,y+1),SKIN_SHADE)
    return im


def luggage(face,_=0):
    im,d=cel()
    x,y=[(28,43),(56,39),(30,49),(4,39)][face]
    if face==0: return im # Body hides the bag standing on the rear carrier.
    wide=14 if face==2 else 11
    d.rounded_rectangle((x,y,x+wide,y+12),2,'#c17a3e',INK)
    d.line((x+3,y,x+3,y+11),'#e7a751',2)
    d.line((x+wide-2,y+1,x+wide-2,y+11),'#814831')
    d.line((x+1,y+7,x+wide-1,y+7),'#443938',2)
    d.line((x+4,y-2,x+wide-3,y-2),INK,2)
    d.line((x+5,y-1,x+wide-3,y-1),'#dfc389')
    for j in [x+2,x+wide-2]:d.point((j,y+11),'#f8d294')
    return im


def atlas(rows):
    im=Image.new('RGBA',(W*4,H*len(rows)))
    for row,(fn,phase) in enumerate(rows):
        for face in range(4):
            im.paste(fn(face,phase),(face*W,row*H))
    return im


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('--replace',action='store_true',help='intentionally replace both source spritesheets')
    if not cli.parse_args().replace: cli.error('Use --replace to overwrite the checked-in atlases.')
    def parked(f,_):
        im=base(f,4)
        im.alpha_composite(controls(f))
        return im
    atlas([(base,p) for p in range(5)]+[(controls,0),(luggage,0),(parked,0)]).save(ROOT/'assets/art/vehicles/pedal_bike.png',optimize=True)
    atlas([(lambda f,p: leg(f,p,False),p) for p in range(5)] +
          [(lambda f,p: leg(f,p,True),p) for p in range(5)] +
          [(arms,0),(hands,0)]).save(ROOT/'assets/art/characters/body/pedal_pose.png',optimize=True)
