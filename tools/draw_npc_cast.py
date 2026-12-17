"""Original world NPC layers. Usage: python3 tools/draw_npc_cast.py NEW_OUTPUT_DIR

All coordinates on the 64 x 96 source grid; feet use the same registration as
the existing resident atlas. Pillow paints hard-edged clusters without AA.
Output is never loaded from this script at runtime.
"""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw

W, H = 64, 96
INK = "#251e30"
SKIN = (
    ("#ffdcbd", "#f6bb96", "#d58f78", "#a55e62"),
    ("#f3c198", "#dfa57f", "#b77963", "#884f53"),
    ("#e4ac7c", "#c88c62", "#a96d56", "#75464e"),
    ("#cb875e", "#b67753", "#91533f", "#663a47"),
    ("#9a6450", "#8b5143", "#683d3b", "#4f313a"),
)
HAIR = (
    ("#201c2b", "#332b3a", "#514251"),
    ("#33212a", "#52343b", "#785346"),
    ("#4e272c", "#814339", "#ab6752"),
    ("#57402d", "#9d764c", "#c9a575"),
    ("#3b3a4b", "#626374", "#9da0aa"),
    ("#25213c", "#403759", "#655678"),
)
CASUAL = (
    ("#688c73", "#a9bfa3", "#cfad79", "#456753"),  # olive field coat
    ("#a66363", "#d6977f", "#edc7a2", "#744c5d"),  # rust knit
    ("#4e6890", "#92aac2", "#ead5a3", "#354666"),  # commuter blazer
    ("#4b8591", "#8fb3ac", "#e7c2a7", "#345668"),  # indigo hooded coat
    ("#866082", "#b592a1", "#ddb892", "#5e4669"),  # plum shirtsleeves
)
# Compatibility order owned by Workwear.ROLES. Colors are livery, shadow,
# contrast panels, and trim. Role-specific patterns are drawn below.
WORK = (
    ("#20795e", "#16483d", "#e68944", "#f1ddac"),  # 7-Eleven
    ("#3577a9", "#233f70", "#d8e7e4", "#f6f2de"),  # Lawson
    ("#d3e4da", "#688a9c", "#4a9d7c", "#285e95"),  # FamilyMart
    ("#dfcdb7", "#8c5e4c", "#74524d", "#c58d61"),  # barista
    ("#e8dbc4", "#664457", "#3e334e", "#a95057"),  # server
    ("#f1e1c5", "#b9877d", "#99515b", "#50384d"),  # chef
    ("#527d96", "#364c67", "#95b9b5", "#f0c379"),  # janitor
    ("#697b85", "#3e4d63", "#db7c45", "#f6d388"),  # construction
    ("#d9a89e", "#997a85", "#42796d", "#dd9fba"),  # florist
    ("#d9a344", "#775634", "#304c65", "#f4d584"),  # courier
    ("#a0ac7d", "#607959", "#3e635a", "#cfa778"),  # gardener
    ("#8c7893", "#553c62", "#dbcdb5", "#f1dbc2"),  # housekeeping
    ("#925157", "#553449", "#663c51", "#d4af70"),  # hotel porter
    ("#4f6080", "#333a56", "#3a465f", "#d9ba7e"),  # station staff
    ("#ecd9ac", "#a87564", "#b36e56", "#f0c488"),  # bakery
    ("#c5cfaf", "#758687", "#386a65", "#deb77b"),  # tea shop
)


def frame():
    return Image.new("RGBA", (W, H))


def sprite(draw_frame, count=1, rows=4):
    result = Image.new("RGBA", (4*W, H*rows*count))
    for n in range(count):
        for step in range(rows):
            for direction in range(4):
                image = frame()
                draw_frame(ImageDraw.Draw(image), n, min(direction, 2) if direction!=3 else 1, step)
                if direction==3:
                    image = image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                result.paste(image,(direction*W,(n*rows+step)*H))
    return result


def panel(d, coords, colour, edge=INK):
    d.polygon(coords, fill=colour, outline=edge)


def movement(face, phase):
    crouch = [0,1,0,1][phase]
    travel = [0,-5,0,5][phase]
    return (crouch, travel if face==1 else travel//2)


def body(d, tone, face, phase):
    light, mid, dark, deep = SKIN[tone]
    s, t = movement(face, phase)
    # Two independently drawn legs. The rear shoe lifts on both stride contacts.
    for i in [0,1]:
        x = (23 if i==0 else 34) + t*(-1 if i==0 else 1)
        rise = 1 if phase % 2 and ((phase==1)==(i==0)) else 0
        bottom = 95-rise*3
        tip = x-5 if face==1 else x-1
        panel(d,[(x-2,71+s),(x+9,71+s),(x+8,bottom-4),(x,bottom-4)],"#455069" if i==0 else "#374458")
        d.line((x+1,78+s,x+2,bottom-6),fill="#626b7d",width=1)
        panel(d,[(x,bottom-8),(x+8,bottom-8),(x+10,bottom-4),(x+10,bottom-1),(tip,bottom-1),(tip,bottom-4)],"#343140")
        d.line((tip+1,bottom-2,x+8,bottom-2),fill="#ae9c8a")
        if face!=2:
            d.line((tip+2,bottom-5,x+4,bottom-5),fill="#6f6268")
    arms = [(15,70+s-t),(47,70+s+t)] if face!=1 else [(28+t,73+s)]
    for x, y in arms:
        panel(d,[(x-4,y-3),(x+4,y-3),(x+4,y+3),(x+1,y+6),(x-3,y+5)],mid)
        d.line((x-2,y,x-2,y+3),fill=light)
    panel(d,[(26,43+s),(37,43+s),(40,54+s),(35,58+s),(28,58+s),(23,53+s)],dark)
    if face==1:
        head = [(24,19),(38,17),(44,23),(46,34),(44,41),(39,47),(33,51),(23,49),(18,45),(17,39),(13,36),(13,34),(17,32),(19,25)]
    else:
        head = [(19,22),(24,18),(39,18),(45,23),(47,31),(48,40),(45,45),(39,50),(32,52),(25,51),(19,47),(16,41),(16,29)]
    panel(d,[(x,y+s) for x,y in head],mid)
    if face==0:
        d.polygon([(19,24+s),(28,20+s),(42,24+s),(43,34+s),(39,42+s),(32,45+s),(22,43+s),(18,36+s)],fill=light)
        d.polygon([(45,26+s),(47,38+s),(43,45+s),(35,50+s),(29,50+s),(32,47+s),(40,44+s),(43,40+s)],fill=dark)
        for x in [15,47]:
            d.rectangle((x-1,36+s,x+2,40+s),fill=mid,outline=dark)
        d.line((31,39+s,33,39+s,34,41+s,32,41+s),fill=dark)
        d.line((29,46+s,35,46+s),fill=deep)
        d.line((31,47+s,34,47+s),fill=light)
    elif face==1:
        d.polygon([(21,24+s),(37,20+s),(41,26+s),(39,35+s),(35,41+s),(26,46+s),(19,43+s),(18,39+s),(15,36+s),(19,33+s)],fill=light)
        d.rectangle((34,34+s,38,41+s),fill=mid,outline=dark)
        d.line((36,36+s,36,38+s),fill=light)
        d.line((18,44+s,24,44+s),fill=deep)
        d.line((41,44+s,38,47+s,31,50+s),fill=dark,width=2)
    else:
        d.line((22,44+s,27,49+s,38,49+s,43,45+s),fill=dark,width=2)
        d.line((22,48+s,27,51+s,34,53+s),fill=deep)
        d.line((29,54+s,34,55+s),fill=light)


def hair(d, n, face, phase):
    style, colour = divmod(n,len(HAIR))
    shadow, mid, high = HAIR[colour]
    s, _ = movement(face,phase)
    # Shape and hairline are distinct in silhouette, not just palette swaps.
    crowns = [
        [(14,25),(15,18),(20,14),(23,16),(26,10),(33,12),(38,8),(43,13),(48,13),(50,22)],
        [(13,31),(13,23),(18,16),(24,13),(39,13),(48,20),(51,29)],
        [(12,28),(14,19),(18,18),(17,14),(24,12),(28,13),(32,9),(39,10),(42,13),(49,14),(52,20),(52,30)],
        [(15,28),(17,22),(13,21),(12,15),(18,10),(24,11),(28,16),(35,16),(40,11),(47,10),(52,16),(51,22),(47,24),(50,30)],
        [(14,27),(16,20),(23,16),(26,16),(26,10),(31,6),(37,7),(40,11),(39,16),(45,18),(49,23),(50,29)],
        [(14,26),(14,20),(20,15),(28,13),(39,14),(46,17),(49,23),(49,29)],
        [(11,31),(10,24),(13,19),(13,14),(19,11),(23,11),(27,8),(34,9),(39,7),(45,10),(50,12),(50,17),(54,21),(54,30)],
        [(14,30),(15,22),(20,17),(22,12),(34,11),(42,12),(47,16),(51,23),(51,29)],
        [(15,28),(14,22),(18,17),(20,15),(22,11),(29,10),(34,11),(38,10),(43,12),(47,15),(48,20),(50,22),(49,29)],
    ]
    fringe = [
        [(46,36),(42,27),(38,32),(37,25),(32,29),(33,22),(25,27),(28,21),(21,29),(19,39),(15,33)],
        [(51,46),(48,53),(41,55),(42,35),(39,25),(29,30),(22,31),(20,38),(22,53),(16,51)],
        [(49,36),(45,31),(40,32),(36,28),(32,31),(26,29),(23,32),(19,29),(17,35),(12,33)],
        [(47,39),(42,31),(36,24),(32,22),(28,26),(25,31),(19,33),(17,39),(15,33)],
        [(47,39),(44,34),(44,27),(39,21),(31,23),(26,24),(19,32),(17,39),(15,32)],
        [(48,35),(44,30),(42,30),(39,29),(35,30),(28,29),(22,30),(19,35),(15,32)],
        [(51,36),(46,34),(42,31),(38,32),(35,29),(30,33),(24,31),(20,33),(16,34),(12,36)],
        [(50,44),(48,54),(44,53),(41,55),(39,53),(43,40),(43,29),(40,24),(37,26),(34,23),(27,27),(24,25),(20,33),(23,51),(20,55),(15,52),(14,39)],
        [(48,34),(44,36),(42,31),(42,26),(38,25),(35,28),(31,25),(27,29),(22,28),(19,27),(17,35),(15,31)],
    ]
    pts = crowns[style]
    if face==0:
        pts = pts + fringe[style]
    elif face==1:
        bottom = [42,54,44,41,39,40,45,55,40][style]
        tail = [[(47,36),(48,40)],[(50,42),(51,48),(47,53)],[(49,34),(52,38),(48,42)],[(48,35),(45,39)],[(48,31),(45,36)],[(48,30),(46,36)],[(53,35),(50,40),(48,42)],[(51,37),(51,52),(47,54)],[(49,31),(48,35)]][style]
        pts = pts + tail + [(43,bottom),(38,bottom),(33,max(37,bottom-5)),(31,36),(33,31),(30,26),(24,28),(17,32),(15,31)]
    else:
        bottom = [45,55,44,50,42,45,48,56,43][style]
        pts = pts+[(50,bottom-9),(45,bottom-2),(37,bottom),(28,bottom),(20,bottom-3),(16,bottom-7),(14,33)]
    panel(d,[(x,y+s) for x,y in pts],shadow)
    d.polygon([(18,22+s),(24,16+s),(30,15+s),(37,14+s),(44,16+s),(46,22+s),(38,19+s),(31,20+s),(23,25+s),(18,27+s)],fill=mid)
    if style in [2,6,8]:
        for x,y in [(18,20),(25,16),(33,17),(39,14),(43,20)]:
            d.line((x,y+s,x+2,y+s-2,x+4,y+s-1),fill=high)
    elif style==7:
        for x,y in [(18,26),(24,20),(29,16),(36,16),(42,21)]:
            d.line((x-2,y+6+s,x,y+s,x+2,y-3+s),fill=high,width=1)
        d.line((16,45+s,17,51+s),fill=high,width=2)
    else:
        d.line((20,21+s,25,17+s,32,16+s),fill=high,width=2)
        d.line((35,16+s,40,16+s,44,18+s),fill=mid)
    if style==4:
        d.line((25,16+s,31,18+s,39,17+s),fill="#987765",width=2)
    if face==2:
        d.line((22,24+s,23,32+s,30,37+s,32,43+s),fill=mid)


def shirt_shape(d, face, phase, main, dark, apron=False):
    s,t = movement(face,phase)
    if face==1:
        u=t//2
        pts=[(23,51),(36,50),(42,57),(42,71),(40,79 if apron else 75),(21,79 if apron else 75),(18,65),(18,57)]
        panel(d,[(x,y+s) for x,y in pts],main)
        panel(d,[(25+u,55+s),(32+u,55+s),(35+u,68+s),(34+u,72+s),(24+u,72+s),(22+u,67+s)],dark)
        return s
    pts=[(20,51),(25,50),(31,55),(38,50),(43,51),(49,58),
        (52,69+t),(44,72+t),(41,67),(43,77 if apron else 74),
        (20,77 if apron else 74),(22,67),(20,72-t),(12,69-t),(14,60)]
    panel(d,[(x,y+s) for x,y in pts],main)
    d.polygon([(44,54+s),(49,59+s),(51,68+s+t),(45,70+s+t),(42,64+s),(42,71+s),(40,73+s),(39,61+s)],fill=dark)
    d.line((16,59+s,17,63+s,15,67+s-t),fill=dark,width=2)
    return s


def clothes(d,n,face,phase):
    main,light,seam,dark = CASUAL[n]
    s=shirt_shape(d,face,phase,main,dark)
    if face==1:
        d.line((20,56+s,19,65+s,22,73+s),fill=light)
        d.line((35,68+s,37,69+s),fill=seam)
        _,t=movement(face,phase)
        u=t//2
        d.line((25+u,57+s,24+u,66+s,26+u,70+s),fill=light,width=2)
        if n==0:
            panel(d,[(34,56+s),(42,58+s),(45,62+s),(44,71+s),(38,73+s),(34,70+s)],seam,dark)
            d.line((38,63+s,43,63+s),fill=light)
            d.point((40,65+s),fill=dark)
        elif n==1:
            for y in [59,63,67]:
                d.line((22+u,y+s,33+u,y+s),fill=seam)
            d.line((19,54+s,22,52+s,26,54+s),fill=light,width=2)
        elif n==2:
            d.polygon([(20,55+s),(25,53+s),(25,60+s),(21,65+s)],fill=light)
            d.line((25+u,69+s,31+u,69+s),fill=seam)
        elif n==3:
            panel(d,[(29,50+s),(38,51+s),(42,55+s),(38,59+s),(34,61+s),(30,56+s)],dark,light)
            d.line((24,68+s,28,70+s),fill=seam)
        else:
            for y in [58,62,66]:
                d.line((24+u,y+s,33+u,y+s),fill=light)
            d.line((29+u,57+s,29+u,69+s),fill=seam)

    elif face==0:
        d.line((21,54+s,25,52+s,28,58+s,31,60+s,36,57+s,38,53+s,42,55+s),fill=light,width=2)
        if n==1:
            for y in [59,63,67,71]:
                d.line((22,y+s,40,y+s),fill=dark)
                d.line((24,y+s,28,y+s),fill=seam)
        else:
            d.line((31,61+s,31,72+s),fill=dark,width=2)
            d.line((32,62+s,32,72+s),fill=seam)
            for x in [22,36]:
                d.line((x,66+s,x+5,66+s,x+5,68+s),fill=light)
    else:
        d.line((21,55+s,29,58+s,42,55+s),fill=light,width=2)
        if n==3:
            panel(d,[(23,52+s),(39,52+s),(39,57+s),(34,63+s),(28,62+s),(23,57+s)],dark,light)
        else:
            d.line((31,59+s,32,72+s),fill=dark)


    if n in [0,1,3,4]:
        _,t = movement(face,phase)
        palettes = [("#776d60","#a19379"),("#564852","#957466"),
                    ("#415768","#748a8f"),("#505467","#7a7d93"),
                    ("#65545b","#987b75")]
        cloth,lit = palettes[n]
        for i in [0,1]:
            x = (23 if i==0 else 34) + t*(-1 if i==0 else 1)
            rise = 1 if phase%2 and ((phase==1)==(i==0)) else 0
            bottom = 95-rise*3
            panel(d,[(x-1,76+s),(x+8,76+s),(x+7,bottom-8),(x+1,bottom-8)],cloth,dark)
            d.line((x+1,79+s,x+2,bottom-9),fill=lit)


def uniform(d,n,face,phase):
    main,dark,contrast,accent = WORK[n]
    apron=n in [3,4,8,10,11,14,15]
    s=shirt_shape(d,face,phase,main,dark,apron)
    a,b=(21,40) if face==1 else (21,42)
    if apron:
        y=60+s
        if face==0:
            d.line((24,52+s,27,59+s),fill=contrast,width=2)
            d.line((39,52+s,36,59+s),fill=contrast,width=2)
            panel(d,[(26,y),(37,y),(38,y+7),(41,y+9),(42,y+17),(21,y+17),(22,y+9),(25,y+7)],contrast,dark)
        else:
            d.rectangle((a,68+s,b,77+s),fill=contrast)
            d.line((a,53+s,a+6,67+s),fill=contrast,width=2)
            if face==2:
                d.line((b-3,52+s,a+6,67+s),fill=contrast,width=2)
        d.line((a+1,68+s,b-1,68+s),fill=accent,width=2)
        if face==0:
            d.line((27,72+s,36,72+s),fill=accent)
            d.line((27,73+s,27,76+s,36,76+s,36,73+s),fill=dark)
            if n==8:
                d.rectangle((33,63+s,37,66+s),fill=accent)
                d.point((35,64+s),fill="#f0cb7c")
    elif n==0:
        for y,c in [(55,contrast),(57,accent),(59,"#bd5547")]:
            d.line((a,y+s,b,y+s),fill=c,width=2)
        if face==0:
            d.line((31,55+s,31,72+s),fill=dark)
            d.rectangle((35,62+s,39,64+s),fill=accent)
    elif n==1:
        for x in range(a+1,b,4):
            d.line((x,56+s,x,71+s),fill=contrast)
        d.line((a,55+s,b,55+s),fill=dark,width=2)
        d.line((a,72+s,b,72+s),fill=accent)
    elif n==2:
        d.rectangle((a,56+s,b,58+s),fill=contrast)
        d.rectangle((a,59+s,b,60+s),fill=accent)
        d.line((a,72+s,b,72+s),fill=dark)
    elif n in [7,9]:
        panel(d,[(a,55+s),(b,55+s),(b,72+s),(a,72+s)],contrast if n==7 else main,dark)
        d.line((a,64+s,b,64+s),fill=accent,width=2)
        for x in ([25,37] if face!=1 else [29]):
            d.line((x,56+s,x,71+s),fill=accent,width=2)
        if n==9:
            d.rectangle((a+2,66+s,a+8,70+s),fill=contrast)
    elif n==5:
        d.line((22,55+s,31,60+s,38,54+s),fill=contrast,width=2)
        d.line((32,61+s,32,72+s),fill=dark)
        if face==0:
            for y in [63,67,70]:
                d.point((28,y+s),fill=accent)
                d.point((36,y+s),fill=accent)
    else:
        d.line((a,54+s,b,54+s),fill=contrast,width=2)
        d.line((a,69+s,b,69+s),fill=contrast,width=2)
        if face==0:
            d.line((31,55+s,31,72+s),fill=dark,width=2)
            d.rectangle((35,61+s,39,63+s),fill=accent)
        if n in [12,13]:
            d.rectangle((a,54+s,a+3,55+s),fill=accent)
            d.rectangle((b-3,54+s,b,55+s),fill=accent)


def cap(d,kind,face,phase):
    s=phase%2
    if kind==0:
        pts=[(12,24),(14,19),(17,14),(25,10),(36,10),(45,13),(49,19),(50,24),(56 if face!=1 else 50,24),(54,28),(9,28),(7,25)]
        panel(d,[(x,y+s) for x,y in pts],"#d29b4d")
        d.line((15,19+s,21,14+s,30,12+s,38,13+s,46,18+s),fill="#ffd791",width=3)
        d.line((10,25+s,52,25+s),fill="#f5c176",width=2)
    elif kind==1:
        pts=[(12,21),(11,16),(14,11),(18,9),(23,10),(28,7),(35,7),(40,10),(45,9),(49,12),(51,18),(48,22),(47,27),(17,27),(16,22)]
        panel(d,[(x,y+s) for x,y in pts],"#e3cfb9")
        d.polygon([(14,16+s),(18,12+s),(25,13+s),(30,9+s),(36,9+s),(41,13+s),(46,12+s),(47,16+s),(41,18+s),(18,19+s)],fill="#fff1d4")
        d.line((18,23+s,46,23+s),fill="#b8958d",width=2)
    else:
        pts=[(10,22),(13,17),(19,13),(43,13),(49,16),(52,21),(49,25),(49,29),(9 if face==1 else 16,29),(13,25)]
        panel(d,[(x,y+s) for x,y in pts],"#34465f")
        d.line((14,20+s,21,15+s,42,15+s,49,20+s),fill="#65748b",width=2)
        d.line((14,23+s,48,23+s),fill="#d4ad76",width=2)
        if face!=2:
            d.rectangle((29 if face==0 else 17,19+s,33 if face==0 else 21,21+s),fill="#e4b983")


def hair_layers():
    # Style rows × colour columns, to stay below texture-size limits on mobile.
    source=sprite(hair,9*len(HAIR))
    sheet=Image.new("RGBA",(4*W*len(HAIR),H*4*9))
    for style in range(9):
        for colour in range(len(HAIR)):
            y=(style*len(HAIR)+colour)*H*4
            sheet.paste(source.crop((0,y,4*W,y+H*4)),(colour*4*W,style*H*4))
    return sheet


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output",type=Path,help="new output directory; no overwrite")
    out=parser.parse_args().output
    if out.exists() and any(out.iterdir()):
        parser.error("output directory must be empty")
    out.mkdir(parents=True,exist_ok=True)
    for name, image in [
        ("people_body",sprite(body,len(SKIN))),
        ("people_hair",hair_layers()),
        ("people_tops",sprite(clothes,len(CASUAL))),
        ("workwear",sprite(uniform,len(WORK))),
        ("work_hats",sprite(cap,3,1)),
    ]:
        image.save(out/f"{name}.png",optimize=True)


if __name__=="__main__":
    main()
