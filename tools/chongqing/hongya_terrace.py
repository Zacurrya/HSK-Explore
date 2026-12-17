"""Native pixel modules for the Cangbai Rd overlook, not a painted backdrop.

At Hongyadong, Cangbai Road is already the upper entrance: show projecting
timber galleries looking *down* towards the Jialing, not a second river quay.
Run this script to rebuild the atlas; build_chongqing_streets saves its instances.
"""
from pathlib import Path
from PIL import Image, ImageDraw
ROOT = Path(__file__).resolve().parents[2]
ART = "assets/art/props/chongqing_streets/hongya_terrace.png"
REF = f'[ext_resource type="Texture2D" path="res://{ART}" id="Terrace"]'
SIZE = 32
NAMES = ["slate", "paving", "rail", "newel", "left", "right", "fascia", "gallery", "braces", "etching", "eaves", "reeds", "shutter", "lantern"]
PALETTE = ["#202837", "#313a45", "#46515a", "#5f6570", "#777982", "#8e8a86",
           "#584347", "#80564d", "#a47758", "#c69b6e", "#e2bf83", "#f5d994",
           "#a4593a", "#dd894f", "#657b79", "#7c9993"]
def draw():
    atlas = Image.new("RGBA", (len(NAMES)*SIZE, SIZE))
    for i, kind in enumerate(NAMES):
        tile = Image.new("RGBA",(SIZE,SIZE))
        g = ImageDraw.Draw(tile)
        def rect(p,c):g.rectangle(p,fill=PALETTE[c])
        def line(p,c,w=1):g.line(p,fill=PALETTE[c],width=w)
        def poly(p,c):g.polygon(p,fill=PALETTE[c])
        if kind in ("slate","paving"):
            a=4 if kind=="slate" else 3
            rect((0,0,31,31),a); line([(0,0),(31,0)],3 if a==4 else 2); line([(0,16),(31,16)],3 if a==4 else 2)
            for x,y in ((7,0),(23,16)):
                line([(x,y),(x,y+15)],3 if a==4 else 2);line([(x+1,y+1),(x+7,y+1)],5 if a==4 else 4)
            for x,y,l in ((12,9,3),(24,7,2),(3,27,4),(9,20,2)):
                g.line([(x,y),(x+l,y)],fill=(125,124,132) if a==4 else (100,105,116))
        if kind=="rail":
            # Open-work balustrade: real transparency between the uprights.
            for x in (5,16,27):
                rect((x-1,7,x+1,21),1); line([(x-1,8),(x-1,18)],8)
            for x in (0,22):
                line([(x,15),(x+5,10),(x+10,15),(x+5,20),(x,15)],6)
                line([(x,14),(x+5,9),(x+9,13)],9)
            rect((0,4,31,8),1);rect((0,4,31,5),8);rect((0,4,31,4),10)
            rect((0,21,31,24),1);rect((0,21,31,21),8);rect((0,24,31,24),6)
        if kind=="newel":
            rect((12,7,19,28),1);rect((13,8,15,23),8);rect((16,8,17,25),6)
            rect((11,25,20,28),2);rect((10,28,21,30),1)
            poly([(10,4),(14,1),(18,1),(22,4),(20,8),(12,8)],1)
            line([(11,4),(15,2),(18,2),(20,4)],10);rect((12,5,20,5),8)
        if kind in ("left","right"):
            rect((6,0,10,31),1);rect((7,0,8,31),7);rect((6,0,6,31),9)
            if kind=="right":tile=tile.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if kind=="fascia":
            rect((0,0,31,31),1);rect((0,0,31,3),5);rect((0,4,31,7),2)
            rect((0,8,31,10),8);rect((0,12,31,19),6);rect((0,20,31,24),0)
            line([(0,14),(10,14),(14,17),(18,17),(21,14),(31,14)],8)
            rect((4,24,12,26),7);rect((5,27,10,30),6)
        if kind=="gallery":
            rect((0,0,31,31),0);rect((0,0,31,3),6);rect((0,4,31,5),8)
            for x in (3,9,18,24):
                rect((x,8,x+3,23),12);rect((x,8,x+2,18),13)
                rect((x,9,x+1,12),10);line([(x,14),(x+3,14)],6)
            rect((14,3,16,30),7);rect((15,4,15,25),8)
            rect((0,25,31,27),6);line([(0,25),(31,25)],8)
        if kind=="braces":
            line([(0,2),(16,20),(30,3)],0,4);line([(1,2),(16,17),(30,2)],7,2)
            rect((13,0,19,30),1);rect((14,0,16,26),7);rect((14,1,14,22),8)
            rect((9,0,22,4),6);rect((11,4,20,6),7)
        if kind=="eaves":
            # Glazed, layered pitched tiles from the storey just below. The
            # roof recedes in tone, so the rail remains the highest contrast.
            rect((0,1,31,12),1);rect((0,2,31,4),3)
            for x in range(-2,36,4):
                line([(x,3),(x-3,10)],0);line([(x+1,3),(x-2,10)],3)
            rect((0,12,31,15),0);rect((0,12,31,12),8)
            for x in range(2,31,7):line([(x,13),(x+1,14)],6)
        if kind=="shutter":
            rect((0,0,31,31),0);rect((0,1,31,4),6);rect((0,5,31,5),8)
            for x in (2,17):
                rect((x,8,x+11,27),1);rect((x+1,8,x+1,26),6)
                for y in (9,13,17,21):line([(x+2,y),(x+9,y)],6)
            line([(0,29),(31,29)],7)
        if kind=="lantern":
            line([(16,0),(16,5)],6);rect((13,5,19,6),8)
            poly([(11,7),(21,7),(23,10),(23,14),(20,18),(12,18),(9,15),(9,10)],6)
            poly([(12,7),(20,7),(21,10),(21,15),(19,17),(12,17),(10,14),(10,10)],12)
            line([(14,8),(13,11),(13,15),(14,17)],13);line([(16,8),(16,16)],10)
            rect((13,18,19,19),8);line([(16,20),(16,23)],12)
        if kind=="etching":
            # Low angled interpretive panel, not a floating objective label.
            rect((8,18,10,29),1);rect((21,18,23,29),1)
            poly([(2,14),(6,6),(29,6),(26,16),(2,16)],1)
            poly([(4,13),(7,7),(27,7),(25,13)],14)
            line([(6,12),(24,12)],1);line([(13,12),(14,8),(15,8),(17,12)],10)
            line([(10,11),(14,8),(21,11)],9);line([(3,16),(26,16)],8)
        if kind=="reeds":
            for x,y,n,c in ((2,3,9,14),(6,6,5,2),(21,9,6,14),(14,16,8,15),(3,23,4,14),(7,26,9,14)):
                line([(x,y),(x+n,y)],c)
        atlas.paste(tile,(i*SIZE,0))
    atlas.save(ROOT/ART)
def node(name,x,y,kind,z=0,flip=False):
    return f'[node name="{name}" type="Sprite2D" parent="Environment/CityBalcony"]\nposition = Vector2({x}, {y})\nz_index = {z}\ncentered = false\ntexture = ExtResource("Terrace")\nregion_enabled = true\nregion_rect = Rect2({NAMES.index(kind)*32}, 0, 32, 32)\n'+('flip_h = true\n' if flip else '')+'\n'
def nodes():
    s='[node name="CityBalcony" type="Node2D" parent="Environment"]\n\n'
    # North is open and flush with the pedestrian pavement. The cantilever
    # covers the previous straight roadside rim in the mouth of the terrace.
    for j in range(3):
        for i in range(10):
            s+=node(f"Deck{i}_{j}",340+i*32,400+j*32,"paving" if i in (0,9) else "slate")
    for i in range(10):
        x=340+i*32
        s+=node(f"Beam{i}",x,493,"fascia")
        s+=node(f"Window{i}",x,515,"shutter" if i in (0,3,4,9) else "gallery")
        s+=node(f"Eave{i}",x,508,"eaves")
        if i in (1,7):s+=node(f"HangingLantern{i}",x,517,"lantern")
        if i%2==0:s+=node(f"Strut{i}",x,543,"braces")
        s+=node(f"FrontRail{i}",x,464,"rail",3)
        if i%2==0 or i==9:s+=node(f"Post{i}",x-16 if i<9 else x+15,460,"newel",3)
    for side,x in (("left",334),("right",637)):
        for i in range(3):
            s+=node(f"{side.title()}Return{i}",x,393+i*32,side)
        for y in (386,425):s+=node(f"{side.title()}Post{y}",x-7 if side=="left" else x+9,y,"newel")
    for x in range(12,1024,32):
        if 312<x<667:continue
        s+=node(f"ApronRail{x}",x,382,"rail")
        if x%64==12:s+=node(f"StreetFinial{x}",x-16,378,"newel")
    s+=node("BridgeProfilePanel",540,444,"etching")
    # Glints interrupted by irregular runs of dark water under the eaves.
    for i,(x,y) in enumerate(((210,522),(245,519),(273,532),(704,515),(772,542),(622,563),(403,573))):
        s+=node(f"JialingGlint{i}",x,y,"reeds")
    return s
if __name__=="__main__":draw()
