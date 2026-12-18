#!/usr/bin/env python3
"""Editor-time source for the four Chongqing vertical street rooms.

The saved TileMapLayers, range checks, markers and 3D nodes are the shipped
resources. Godot does not generate buildings or walking routes at runtime.
"""
from pathlib import Path
from chongqing.city_depth import compose as compose_depth
from random import Random
from math import hypot,degrees,atan2
import struct
import base64
import json
import re
from build_shanghai_metro_architecture import Set
from chongqing import yuzhong_frontage as frontage, yuzhong_tiles as streets, yuzhong_shops as shops, hongya_terrace as terrace
from build_inn_rooms import INN_TEXTURE, artwork

ROOT=Path(__file__).resolve().parents[1]
LEVEL=ROOT/"scenes/chapter_09_chongqing"
PART=LEVEL/"parts"
FONT="res://assets/art/ui/fonts/noto_sc.otf"
ATLAS="res://assets/art/tilesets/chongqing_streets.png"
GRADES={
    "jiaochangkou_upper":(1152,544,"upper_town"),
    "shibati_lower":(1152,640,"shibati_ridge"),
    "hongyadong_upper":(1024,480,"cangbai_dusk"),
    "hongyadong_river":(1152,512,"jiabin_dusk"),
    "jiefangbei":(1024,480,"cangbai_dusk"),
}
TONES={
    "slate":("737c75","brick"),"lime":("b1a98f","plaster"),"stone":("696a62","cliff"),
    "wash":("a39277","plaster"),"brick":("7b7166","brick"),"tile":("424d56","tile"),
    "aged_tile":("536064","tile"),"beam":("55433c","wood"),"sandstone":("8d7e65","cliff"),
    "stone_dark":("515750","cliff"),"bottle":("717f65","leaf"),"leaf_light":("899579","leaf"),
    "leaf_dark":("536f60","leaf"),"steel":("657877","steel"),"metro_stone":("9ca197","brick"),
    "dusk_wall":("626477","brick"),"dusk_stone":("53566a","cliff"),"dusk_rock":("444c61","cliff"),
    "dusk_plaster":("9b7673","plaster"),"dusk_wood":("624448","wood"),"dusk_tile":("46506c","tile"),
    "dusk_steel":("666a7d","steel"),"dusk_leaf":("537165","leaf"),"warm_wood":("80564e","wood"),
}
STREETS={
    "jiefangbei":{
        "pavement":[(0,209,1024,480),(355,194,685,223)],
        "roads":[],
        # Promenade below, two garden cut-throughs and pedestrian plaza.
        # Leave a sightline to the monument from both streets.
        "walks":[(22,221,449,281),(22,270,184,438),(399,272,450,336),
                 (394,308,671,437),(586,261,672,338),(584,221,1001,277),
                 (887,256,1001,437),(22,370,1001,438)],
        "spawns":{"from_food_lane":(191,407),"from_hongyadong":(941,251),"from_inn":(814,259)},
        "exits":{"to_food_lane":(147,397),"to_hongyadong":(980,250),"to_inn":(814,224)},
        "hooks":{"clock_story":(502,328),"supper_guest":(768,390)},
        "signs":[("洪崖洞 →",954,148,75,12,1),("← 火锅",139,350,73,13,1)]},
    "jiaochangkou_upper":{
        "pavement":[],
        "roads":[],
        "walks":[(20,211,1132,260),(192,246,288,402),(768,245,864,402),
                 (20,380,1132,467),(971,450,1081,511)],
        "spawns":{"from_liziba":(90,244),"from_shibati":(1026,455),"from_linjiangmen":(215,241)},
        "exits":{"to_liziba":(68,222),"to_shibati":(1026,492),"to_linjiangmen":(215,222)},
        "hooks":{"safe_crossing":(831,320),"take_list":(138,242)},
        "signs":[("1  2   较场口",140,104,125,14,0),("十八梯 ↓",924,372,98,14,0)],
    },
    "shibati_lower":{
        "pavement":[(18,216,414,283),(337,276,441,363),(332,350,827,427),
                    (712,417,816,512),(500,507,1135,618),(926,472,1090,531),(485,552,637,617)],
        "roads":[],
        "walks":[(20,213,427,292),(336,273,442,368),(330,349,827,432),(711,415,820,520),
                 (494,501,1131,607),(920,477,1092,538),(482,547,637,606)],
        "spawns":{"from_jiaochangkou":(93,245),"from_food_lane":(1074,564)},
        "exits":{"to_jiaochangkou":(65,243),"to_food_lane":(1105,560)},
        "hooks":{"confirm_levels":(524,394),"first_landing":(383,332),"second_landing":(766,476),
                 "side_alley":(973,501)},
        "signs":[("茶",646,289,24,13,1),("下半城  →",742,295,78,12,1)],
    },
    "hongyadong_upper":{
        "pavement":[(0,214,1024,261),(0,313,1024,405),(342,393,655,479)],
        "roads":[(0,261,1024,314)],
        "walks":[(20,214,1006,262),(193,248,275,326),(752,248,837,326),
                 (20,311,1004,404),(347,391,653,479)],
        "spawns":{"from_jiefangbei":(80,240),"from_riverfront":(900,235)},
        "exits":{"to_jiefangbei":(56,241),"to_riverfront":(916,236)},
        "hooks":{"BalconyView":(518,457),"safe_crossing":(794,286)},
        "signs":[("沧白路",302,158,65,12,1),("洪崖洞  11F",915,139,93,14,1),("1F  ↓",957,178,43,11,1)],
    },
    "hongyadong_river":{
        "pavement":[(0,216,1152,272),(0,335,1152,427)],
        "roads":[(0,272,1152,335)],
        "walks":[(20,214,1131,273),(590,258,682,347),(20,332,1131,418)],
        "spawns":{"from_upper":(116,245),"from_walk":(1102,398)},
        "exits":{"to_upper":(83,242),"to_walk":(1108,407)},
        "hooks":{"RevealPoint":(757,387),"safe_crossing":(635,303),"bridge_sketch":(1041,373)},
        "signs":[("洪崖洞  1F",92,145,90,13,1),("11F  ↑",136,180,47,11,1)],
    },
}
CROSSINGS={
    "jiaochangkou_upper":((204,270),(788,873)),
    "hongyadong_upper":((193,275),(752,837)),
    "hongyadong_river":((590,682),),
}


class District(Set):
    def __init__(self,key):
        self.key=key
        w,h,_=GRADES[key]
        super().__init__(height=h,width=w,transparent=True,shrink=1)
        self.texture_refs={}
        self.special=[]
        self.rng=Random(sum(map(ord,key)))
        self.night=key.startswith("hongyadong") or key=="jiefangbei"

    def box(self,name,x,y,w,h,depth,z,tone,*args,**kwargs):
        if tone in TONES:
            color,texture=TONES[tone]
            self.texture_refs[color]=texture
        else:
            color=tone
        super().box(name,x,y,w,h,depth,z,color,*args,**kwargs)

    def capsule(self,name,x,y,w,h,depth,z,tone,kind="SphereMesh",roll=0):
        self.box(name,x,y,w,h,depth,z,tone,roll=roll)
        self.special.append((name,kind,w/32,h/32,depth/32))

    def save_district(self):
        f=PART/(self.key+"_streetset.tscn")
        super().save("ChongqingStreetSet",f)
        s=f.read_text()
        # Level 2D foot coordinates and the orthographic plate agree exactly;
        # stack pitched geometry in z, not fictitious screen translations.
        s=s.replace("position = Vector3(0, 1.1, 18)","position = Vector3(0, 0, 52)")
        s=s.replace("rotation_degrees = Vector3(-3.5, 0, 0)","rotation_degrees = Vector3(0, 0, 0)")
        s=s.replace("render_target_update_mode = 2","render_target_update_mode = 1")
        s=s.replace("[gd_scene format=3]\n\n","[gd_scene format=3]\n\n"+"\n".join(
            f'[ext_resource type="Texture2D" path="res://assets/art/props/chongqing_streets/{tag}.png" id="{tag}"]'
            for tag in sorted(set(self.texture_refs.values())))+"\n\n",1)
        for c,t in self.texture_refs.items():
            start=s.index(f'[sub_resource type="StandardMaterial3D" id="Mat_{c}"]')
            end=s.index("\n\n",start)
            s=s[:end]+f'\nalbedo_texture = ExtResource("{t}")\ntexture_filter = 0\nuv1_triplanar = true\nuv1_scale = Vector3(0.9, 0.9, 0.9)'+s[end:]
        extra=[]
        for i,(name,kind,w,h,d) in enumerate(self.special):
            identifier="Form_"+str(i)
            if kind=="SphereMesh":
                extra.append(f'[sub_resource type="SphereMesh" id="{identifier}"]\nradius = 0.5\nheight = 1.0\nradial_segments = 10\nrings = 5\n\n')
                scale=f"\nscale = Vector3({w:.5f}, {h:.5f}, {d:.5f})"
            else:
                extra.append(f'[sub_resource type="PrismMesh" id="{identifier}"]\nsize = Vector3({w:.5f}, {h:.5f}, {d:.5f})\n\n')
                scale=""
            i0=s.index(f'[node name="{name}" type="MeshInstance3D"')
            i1=s.find("\n\n",i0)
            if i1<0:
                i1=len(s)
            segment=s[i0:i1]
            segment=re.sub(r'mesh = SubResource\("Box_\d+"\)',f'mesh = SubResource("{identifier}")',segment)+scale
            s=s[:i0]+segment+s[i1:]
        p=s.index("[node ")
        s=s[:p]+"".join(extra)+s[p:]
        # Remove provisional box resources superseded by the edited meshes.
        used=set(re.findall(r'SubResource\("(Box_\d+)"\)',s))
        s=re.sub(r'\[sub_resource type="BoxMesh" id="(Box_\d+)"\]\nsize = [^\n]+\n\n',lambda m:m[0] if m[1] in used else "",s)
        f.write_text(s)


def beam(s,name,x0,y0,x1,y1,thick,z,c):
    s.box(name,(x0+x1)/2,(y0+y1)/2,hypot(x1-x0,y1-y0),thick,14,z,c,roll=-degrees(atan2(y1-y0,x1-x0)))


def brick_wall(s,n,x,y,w,h,z=0,tone=None):
    b=s.box
    c=tone or ("dusk_stone" if s.night else "stone")
    b(n+"Retainer",x,y,w,h,24,z,c)
    sep="495063" if s.night else "57584c"
    cap="77758a" if s.night else "a39a7d"
    b(n+"WallCap",x,y-h/2,w+4,5,32,z+7,cap)
    b(n+"Foot",x,y+h/2-1,w,5,23,z+9,sep)
    for i in range(11,int(h)-1,10):
        b(n+"Course"+str(i),x,y-h/2+i,w,1,23,z+13,sep)
    for i in range(16,int(w)-4,37):
        for j in range(4,int(h)-4,22):
            b(n+f"Key{i}_{j}",x-w/2+i+(j%3)*7,y-h/2+j,1.5,8,23,z+13,sep)


def rail(s,n,left,right,y,z=9,night=None,wooden=False):
    night=s.night if night is None else night
    b=s.box; w=right-left; x=(left+right)/2
    b(n+"Sill",x,y+1,w,3.5,13,z,"dusk_stone" if night else "sandstone")
    b(n+"UpperRail",x,y-13,w,2.5,8,z+4,("b08266" if night else "85715d") if wooden else ("91909a" if night else "a29e84"))
    b(n+"LowerRail",x,y-6,w,1.5,8,z+4,("8e6154" if night else "6b5648") if wooden else ("6a697d" if night else "747b6b"))
    for i,p in enumerate([left]+list(range(int(left)+14,int(right)-8,18))+[right]):
        b(n+f"Post{i}",p,y-7,2.6,14.0,9,z+5,("986454" if night else "655641") if wooden else ("777b88" if night else "747d71"))
        if i%3==0 or p==right:
            b(n+f"PostFinial{i}",p,y-14.5,4.2,3,10,z+6,"bbb0a1" if night else "b1aa8b")


def stair(s,n,cx,top,bottom,width,z=22):
    b=s.box
    b(n+"StairWell",cx,(top+bottom)/2,width+10,bottom-top+4,20,z-5,"dusk_stone" if s.night else "stone_dark")
    for i,y in enumerate(range(top+4,bottom+2,6)):
        band=("898897","797b8f","878397") if s.night else ("9e9984","a9a186","a19d89")
        b(n+f"StoneTread{i}",cx,y,width,5,17,z,band[i%3])
        b(n+f"Nosing{i}",cx,y+2.4,width-2,1,14,z+2,"585b6d" if s.night else "6a685a")
        b(n+f"Highlight{i}",cx-4,y-2,width-10,1,14,z+2,"adb0b6" if s.night else "bcb393")
    for side in (-1,1):
        x=cx+side*(width/2+3)
        beam(s,n+f"RakingSteel{side}",x,top+1,x,bottom,2.8,z+8,"dusk_steel" if s.night else "steel")
        for y in range(top+8,bottom,16):
            b(n+f"Post{side}_{y}",x,y-2,4,6,11,z+6,"ac9e96" if s.night else "c6bb9a")


def window(s,n,x,y,w,h,z,live=False):
    b=s.box
    b(n+"Frame",x,y,w+3,h+3,8,z,"3f4149" if s.night else "514946")
    b(n+"Glass",x,y,w,h,4,z+4,("daab65" if live else "53566c") if s.night else ("b8a982" if live else "6b807a"))
    b(n+"Reflect",x,y-h/5,w-2,1.4,4,z+7,("ffe09a" if live else "6a7089") if s.night else "91a49b")
    b(n+"Mullion",x,y,1,h+2,6,z+8,"905c50" if s.night else "6c6155")
    b(n+"Sill",x,y+h/2+2,w+5,2,10,z+8,"977464" if s.night else "b0a17f")


def roof(s,n,x,y,w,h,z,style):
    b=s.box
    tile="dusk_tile" if s.night else "tile"
    c="677087" if s.night else "6e7878"
    s.capsule(n+"ClayRoof",x,y-h/2,w,h,33,z,tile,"PrismMesh")
    for j in range(2,int(h),4):
        wide=w*(1-j/(h+1))
        b(n+f"TileCoursing{j}",x,y-j,wide,1.4,18,z+17,c if j%3==0 else "535d70" if s.night else "4e595e")
    b(n+"DripEave",x,y,w+6,3.3,36,z+13,"323a4b" if s.night else "394449")
    b(n+"TileEndEdge",x,y-1,w+1,1.4,34,z+18,"7f7e8a" if s.night else "87918a")
    for off in (-1,1):
        beam(s,n+f"UpturnedGable{off}",x+off*w/2,y-1,x+off*(w/2+8),y-7,2.9,z+18,c)
    if style=="grand":
        b(n+"RidgeTerminal",x,y-h+2,11,4,11,z+4,c)
    else:
        # Hip-roof bib and dark rafters: shadows between the gray ceramic
        # ridge and plaster wall make the front/read asymmetry intentional.
        b(n+"RafterShadow",x+4,y+4,w,4,11,z+17,"333c4b" if s.night else "514f44")
        for i in range(5):
            xx=x+(i-2)*w/6
            b(n+f"RafterEnd{i}",xx,y+4,3,4,6,z+24,"69554e" if s.night else "6c6554")


def house(s,n,x,foot,w,floors=2,style="plain",lit=False,z=0):
    if s.key=="shibati_lower" and n in ("NorthShop","NorthHall","NorthAncillary","AlleyWorkshop","StreetEnd"): return
    if s.key=="hongyadong_upper" and n=="CangbaiLowHouse": return
    h=41 if n.startswith("StiltGallery") else (52 if style=="grand" else 48+(sum(map(ord,n))%4)*2)
    b=s.box
    t0=sum(map(ord,n))%4
    wall="dusk_plaster" if s.night else ("lime" if style=="grand" else ("wash","lime","brick","metro_stone")[t0])
    b(n+"FootShadow",x+4,foot+3,w+16,7,13,z+1,"474d5c" if s.night else "7a7d68")
    wooden="dusk_wood" if s.night else "beam"
    for j in range(floors):
        y=foot-h*(j+.5)
        b(n+f"Wall{j}",x,y,w,h,25,z,wall)
        b(n+f"FarJamb{j}",x-w/2+3,y,5,h,27,z+3,wooden)
        b(n+f"NearJamb{j}",x+w/2-4,y,5,h,30,z+3,wooden)
        for k in range(1,max(3,int(w//24))):
            xx=x-w/2+k*w/max(3,int(w//24))
            if j==0 and k==1:
                b(n+"ThresholdDoor",xx,foot-(h-5)/2,25,h-5,10,z+17,"4f4453" if s.night else "57594d")
                b(n+"DoorHandle",xx+7,foot-19,2,2.5,6,z+24,"c7a878")
                b(n+"DoorStep",xx,foot+1,24,3,16,z+17,"9a8470" if s.night else "b1a790")
                if not s.night:
                    b(n+"NumberTile",xx-9,foot-h+3,5,4,6,z+24,"bbc5b0")
            else:
                if style=="grand" and lit and j>0:
                    aperture=w/max(3,int(w//24))*0.78
                    live=(k+j)%4!=0
                else:
                    aperture=14 if j else 18
                    live=lit and (k+j)%3!=0
                window(s,f"{n}Window{j}_{k}",xx,y-1,aperture,21 if j else 25,z+19,live)
        b(n+f"FloorBeam{j}",x,y+h/2,w+5,4,33,z+11,wooden)
        if j>0 and (style=="grand" or (style=="balcony" and j==1)):
            b(n+f"BalconyWalk{j}",x,y+h/2+1,w+12,3,41,z+23,"warm_wood" if s.night else "beam")
            rail(s,n+f"BalconyRails{j}",round(x-w/2-4),round(x+w/2+4),y+h/2,z+32,wooden=True)
        if j==0 and style=="grand":
            b(n+"InnerGallery",x,foot-7,w+3,3,32,z+13,wooden)
    roof(s,n+"Roof",x,foot-h*floors+5,w+5,17 if style=="plain" else 21,z+13,style)
    if lit and s.night:
        for i,dx in enumerate((-w/2+9,w/2-8)):
            b(n+f"Pendant{i}",x+dx,foot-h+6,4,10,8,z+28,"8d494c")
            s.capsule(n+f"Lantern{i}",x+dx,foot-h+10,6,6,5,z+29,"d27750")


def shop_canopy(s,n,x,foot,w,c,z=14):
    if s.key=="shibati_lower" and n in ("NorthShopEntry","WorkshopEntry"): return
    b=s.box
    b(n+"Awning",x,foot-42,w,7,16,z+7,c)
    b(n+"AwningDarkEdge",x,foot-38,w+3,2,22,z+15,"634c47" if s.night else "5d6156")
    b(n+"Lintel",x,foot-54,w-8,9,13,z+9,"534850" if s.night else "62615a")
    for i in (-1,1):
        b(n+f"AwnPost{i}",x+i*(w/2-4),foot-21,2,33,7,z+16,"aa9e83")


def stepped_canopy(s,n,x,y,w,h):
    b=s.box
    b(n+"Inside",x,y-h/2,w,h,22,14,"263c41")
    for j in range(6):
        b(n+f"Tile{j}",x-33+j*13,y-h+25,12,21,8,29,"435f5f")
    b(n+"Fluorescent",x,y-h+14,w-14,2,7,32,"d9e1bb")
    b(n+"Light",x,y-h+18,w-14,5,7,32,"70887b")
    for sign in (-1,1):
        beam(s,n+"Rail"+str(sign),x+(w/2-9)*sign,y-2,x+23*sign,y-28,2,50,"c6cbc4")
    for side in (-1,1):
        xx=x+side*(w/2+2)
        b(n+f"SlateJamb{side}",xx,y-h/2,13,h,30,18,"metro_stone")
        b(n+f"GreenFrame{side}",xx-side*6,y-h/2,3.5,h,30,26,"54746d")
    for j in range(7):
        b(n+f"DownTread{j}",x,y-j*3,w-7,3,20,32,"829383" if j%2 else "657a70")
    b(n+"Lintel",x,y-h,w+26,19,41,19,"steel")
    b(n+"Sheen",x,y-h-6,w+23,3,37,24,"a7bab1")
    b(n+"Sign",x,y-h-4,w-3,14,11,27,"3c5658")
    b(n+"ThinCivicGreen",x,y-h+5,w+23,2,17,28,"819e6d")


def upper_town(s):
    # Keep the editable rails, retaining walls and stair flight. The station
    # and street elevations now use the same native shop bays as Linjiangmen.
    for lo,hi in ((6,188),(293,763),(869,1147)):
        rail(s,"NorthRoadGuard"+str(lo),lo,hi,257)
        rail(s,"SouthRoadGuard"+str(lo),lo,hi,389)
    for lo,hi in ((0,493),(494,969),(1083,1152)):
        brick_wall(s,"HighTownRetaining"+str(lo),(lo+hi)/2,494,hi-lo,49)
        rail(s,"LookDownTowardStairs"+str(lo),lo,hi,469)
    stair(s,"UpperGateSteps",1026,467,540,105)


def upper_street_tiles():
    streets.grounds()
    streets.lines()
    out=streets.repeat("HillsideCut","rock",36,3,0,448)
    out+=streets.repeat("StationWalk","paving",36,2,0,192)
    out+=streets.repeat("ShibatiApproach","paving",36,3,0,384)
    out+=streets.repeat("ZhongxingRoad","asphalt",36,4,0,256)
    cross=[6,7,8,24,25,26]
    out+=streets.layer("StationTactileWalk",{
        (x,y):("tactile_end" if x in cross else "tactile") for x in range(36) for y in (7,13)})
    out+=streets.layer("ZebraStripes",{(x,y):"zebra_N" for x in cross for y in range(8,12)})
    out+=streets.layer("YellowDivision",{(x,10):"double_N" for x in range(36) if x not in cross})
    out+=streets.layer("DirectionMarkings",{(x,9):"arrow_W" for x in [3,11,22,32]} |
                       {(x,10):"arrow_E" for x in [1,16,20,29]})
    out+=streets.layer("StoneKerbs",{(x,y):("grate_" if x%7==2 else "kerb_")+key
        for x in range(36) if x not in cross for y,key in [(8,'N'),(11,'S')]})
    out+=streets.layer("StopBars",{(x,y):key for x,key,ys in [(5,'stop_E',[10,11]),(9,'stop_W',[8,9]),
        (23,'stop_E',[10,11]),(27,'stop_W',[8,9])] for y in ys})
    return out


def jiabin_street_tiles():
    # This lower river road is separate from the upper Cangbai balcony:
    # match its actual opening in BOTH railings (588..684), rather than
    # painting a short stripe in the middle of every individual road tile.
    streets.grounds()
    streets.lines()
    streets.junction_kit()
    out=streets.repeat("JiabinAsphalt","asphalt",36,2,0,272)
    out+=streets.layer("JiabinCentreMark",{
        (x,0):"market_mid_N" for x in range(36) if x not in (18,19,20,21)},(0,288))
    out+=streets.layer("JiabinCrossing",{
        (x,y):"zebra_N" for x in range(3) for y in range(2)},(588,272))
    out+=streets.layer("JiabinDropKerbs",{
        (x,y):'warning_'+d for x in range(3) for y,d in [(-1,'S'),(2,'N')]},(588,272))
    out+=streets.layer("JiabinTraffic",{
        (x,y):'small_arrow_'+d for x,y,d in [(6,0,'W'),(31,0,'W'),(14,1,'E'),(24,1,'E')]},(0,272))
    return out


def upper_street_fronts():
    out=shops.sprite("MetroFromLiziba","Metro",140,208)
    for x,key in [(340,"Noodle"),(532,"Chemist"),(825,"Books"),(1017,"Tea")]:
        out+=shops.sprite("Facade"+key,key,x,208)
        out+=txt("Fascia"+key,shops.TEXT[key],x,96,80,15,0)
    for x,key in [(10,"NightTree"),(681,"PlaneTree"),(1131,"NightTree")]:
        out+=shops.sprite("UpperTree"+str(x),key,x,211)
    for x,y,key in [(406,380,"Cab"),(602,318,"Commuter"),(1033,315,"Cab")]:
        out+=shops.sprite("Traffic"+str(x),key,x,y,y<=318)
    for x,y,key in [(455,212,"Lamp"),(967,214,"Lamp"),(300,248,"Signal"),
                    (877,247,"Signal"),(122,467,"Planter"),(292,467,"Planter"),
                    (615,467,"Planter"),(700,467,"Planter"),(924,454,"Sign")]:
        out+=shops.sprite(key+str(x),key,x,y)
    return out


def shibati(s):
    b=s.box
    brick_wall(s,"UpperSlopeFoot",221,291,227,24)
    rail(s,"UpperStairsLip",109,333,279)
    brick_wall(s,"MidLaneRockB",555,431,303,23)
    rail(s,"MidLaneLip",349,702,425)
    brick_wall(s,"TeaCourtBacking",525,546,93,18)
    brick_wall(s,"EastCourtBacking",1006,476,173,25)
    brick_wall(s,"SideAlleyTownFoot",899,501,73,27)
    for x,y,w,f,n in (
       (59,214,89,2,"NorthShop"),(176,211,117,2,"NorthHall"),
       (296,215,89,2,"NorthAncillary"),(211,392,122,1,"Cliffhouse"),
       (514,350,119,2,"TeaWindowUpper"),(647,350,115,2,"DryGoods"),
       (773,350,103,2,"SideLandingGable"),
       (540,502,91,1,"CornerCookshop"),(644,501,104,1,"LowerTeaHouse"),
       (888,472,99,3,"StoneSetbackHouse"),(1033,477,119,2,"AlleyWorkshop"),
       (1107,507,89,2,"StreetEnd"),(109,522,174,3,"DistantForegroundCourt"),
    ):
        house(s,n,x,y,w,f,"grand" if f>2 else "balcony")
    for x,y,w,c,n in ((179,212,75,"895c50","NorthShop"),(516,350,72,"82826c","TeaWindowUpper"),
                       (653,350,67,"a18e74","DryGoods"),(646,503,72,"a17d62","TeaLower"),
                       (536,502,66,"7a876b","Cookshop"),(1043,477,73,"898671","Workshop")):
        shop_canopy(s,n+"Entry",x,y,w,c)
    stair(s,"FirstBlueStoneFlight",389,278,359,99)
    stair(s,"SecondBlueStoneFlight",764,420,510,96)
    rail(s,"OverlookLowerQuarter",822,1116,607)
    rail(s,"TeaCourtSide",488,634,608)
    rail(s,"OlderLaneEdge",25,327,288)
    b("DownhillPost",742,328,4,47,7,53,"beam")
    b("LowerTownSign",742,304,84,23,8,55,"beam")


def town_street(s):
    b=s.box
    for x,y,w,storeys,n in (
        (120,217,104,2,"CangbaiLowHouse"),(432,212,108,2,"CangbaiRearShop"),
        (555,211,120,2,"SlopeCafe"),(676,213,88,3,"CangbaiRestoredBay"),(950,206,131,1,"EntryWing"),
    ):
        house(s,n,x,y,w,storeys,"grand" if n=="EntryWing" else "balcony",True)
    for lo,hi in ((4,191),(278,749),(841,1019)):
        rail(s,f"CangbaiRoadEdge{lo}",lo,hi,261)
        rail(s,f"CangbaiByRoad{lo}",lo,hi,313)
    brick_wall(s,"Upper11thPlatformLeft",169,419,338,26)
    brick_wall(s,"Upper11thPlatformRight",839,419,368,26)
    brick_wall(s,"Upper11thCentralCantilever",496,439,311,22)
    rail(s,"HighWalkLeftRailing",8,337,405)
    rail(s,"HighWalkRightRailing",655,1013,405)
    rail(s,"CentralBalconyRailing",342,652,427)
    b("CantileverSlab",496,436,313,5,20,24,"dusk_stone")
    for x,y in ((28,416),(134,421),(280,421),(390,448),(574,446),(704,419),(889,419),(966,420)):
        b(f"UpperCliffStone{x}",x,y,75,5,9,48,"4c5368")
    for i,(x,y,w) in enumerate(((113,448,39),(259,470,24),(356,455,22),(498,464,55),(627,476,39),(751,459,48),(878,447,31),(917,472,38))):
        b(f"WaterStreak{i}",x,y,w,2,1,8,"586581")
    b("HongyadongElevenPosts",915,184,70,76,15,48,"dusk_wall")
    for dx in (-27,27):
        b(f"ElevatorJamb{dx}",915+dx,191,5,62,17,52,"7b7884")
    b("ElevatorDoors",915,191,48,63,9,57,"586174")
    b("ElevatorMeetingJamb",915,191,2,63,10,62,"3d485b")
    b("ElevatorHeader",915,148,100,24,14,61,"4c4f66")
    b("CangbaiPost",302,190,4,50,9,46,"464958")
    b("CangbaiStreetSign",302,167,72,23,12,52,"48495d")


def jiabin(s):
    b=s.box
    # The nighttime 3D playable district remains independent from the
    # separate cinematic artwork. Stacked bays share load-bearing timbers.
    brick_wall(s,"HongyaCliff",462,157,950,135,-36,"dusk_rock")
    for i in range(17):
        x=19+i*52; y=191+(i*19)%23
        b(f"CliffRecess{i}",x,y,41+(i%4)*3,64+(i*5)%59,25,-20,"dusk_rock",roll=(i%5)*3-6)
        beam(s,f"Seam{i}",x-22,y-18,x+14,y-23,2,-4,"596070")
    for i,(x,foot,w,n) in enumerate((
        (79,204,138,4),(224,209,149,4),(364,200,145,4),(515,190,152,4),
        (667,207,137,3),(792,193,139,3),(905,211,103,2),(1011,215,98,2))):
        s0=foot-41*n
        house(s,f"StiltGallery{i}",x,foot-24,w,n,"grand",True,z=1+(i%4)*2)
        for j in range(5):
            xx=x+(j-2)*w/5
            b(f"LoadBearingStilt{i}_{j}",xx,foot-16,4.4,38+(i%3)*3,12,29,"dusk_wood")
            if j%2==0:
                beam(s,f"DiagonalBrace{i}_{j}",xx,foot-8,xx+10,foot-25,3,37,"warm_wood")
            b(f"StoneFoot{i}_{j}",xx,foot+4,7,8,12,33,"dusk_stone")
        # Extend selected towers upward; not every lit window is a balcony.
        if i in (1,3,4) and s0>22:
            roof(s,f"DetachedUpperRoof{i}",x-20,s0+4,w*.75,21,-1,"grand")
    brick_wall(s,"QuayRetainingFoot",576,438,1160,38,13)
    # Set back from the coping: a full strip of stone is visible underneath the posts.
    rail(s,"QuaysideGuardPosts",8,1145,414)
    for lo,hi in ((6,588),(684,1146)):
        rail(s,"RiversideRoadGuard"+str(lo),lo,hi,337)
        rail(s,"HongyaFacadeCurb"+str(lo),lo,hi,272)
    b("StreetLiftPortal",92,194,62,69,23,53,"dusk_wall")
    b("StreetLiftDoor",92,197,47,60,14,64,"555f73")
    b("StreetLiftJoint",92,197,2,60,12,70,"373e52")
    b("StreetLiftNamePanel",92,155,96,24,14,69,"57526a")
    # Qiansimen Bridge's near span beyond the eastern façades; off the road
    # plane, tip visible from the far eastern promenade.
    beam(s,"QiansimenUpperDeck",972,150,1197,130,4.6,-63,"7b555c")
    beam(s,"QiansimenLowerDeck",978,159,1197,140,3.2,-62,"59485f")
    beam(s,"DistantPylonA",1102,165,1119,48,5.3,-61,"8b616d")
    beam(s,"DistantPylonB",1119,48,1147,160,5.1,-61,"724d62")
    for i in range(7):
        dx=14*(i+1)
        beam(s,"UpperBridgeCable"+str(i),1119,54+i*7,1119-dx,137+i*.55,1.1,-62,"8d6975")


def plaza(s):
    # Low foreground shopping podiums leave space for individual tower sprites.
    for x,w,n in [(72,140,"Cafe"),(214,131,"Baker"),(363,136,"FacingWest"),
                  (689,136,"FacingEast"),(828,126,"Window"),(964,127,"Corner")]:
        s.box(n+"Podium",x,151,w,120,55,0,"dusk_wall")
        for row in range(3):
            for bay in range(4):
                window(s,n+f"Pane{row}_{bay}",x-45+bay*30,113+row*34,23,27,23,(bay+row+x)%3!=0)
            s.box(n+f"Trim{row}",x,98+row*34,w,3,12,31,"dusk_wood")
        s.box(n+"Awning",x,162,w+3,6,26,42,"926052")
        s.box(n+"Light",x,165,w+2,2,15,58,"ffd484")
        s.box(n+"Entrance",x-14,188,29,45,16,47,"3d4356")
        s.box(n+"Steps",x-14,210,33,3,14,49,"bfafa1")
    for x,bay in ((288,"West"),(780,"East")):
        brick_wall(s,bay+"Garden",x,341,184,45,z=10)
        rail(s,bay+"Fence",x-91,x+91,317,night=True)
    for x,name in ((139,"Restaurant"),(954,"River")):
        s.box(name+"Post",x,371 if x==139 else 184,4,43,6,50,"dusk_steel")
    for y in (219,365,439,445):
        s.box("PlazaBands"+str(y),522,y,1056,3,3,-7,"cbaa7b")


def tile_set():
    t='''[gd_resource type="TileSet" format=3]

[ext_resource type="Texture2D" path="'''+ATLAS+'''" id="CqArt"]

[sub_resource type="TileSetAtlasSource" id="StreetAtlas"]
texture = ExtResource("CqArt")
texture_region_size = Vector2i(32, 32)
'''
    t+= "".join(f"{x}:{y}/0 = 0\n" for y in range(8) for x in range(6))
    t+='\n[resource]\ntile_size = Vector2i(32, 32)\nsources/0 = SubResource("StreetAtlas")\n'
    (ROOT/"assets/tilesets/chongqing_streets.tres").write_text(t)


def cells_layer(label,rect,row,mode=None,crossings=()):
    x,y,x1,y1=rect
    cells=[]
    for j in range((y1-y+31)//32):
        for i in range((x1-x+31)//32):
            if mode=="road":
                xx=x+i*32+16
                v=4 if any(lo+5<=xx<=hi-5 for lo,hi in crossings) else 5 if j==0 and i%2 else (i+j)%4
            else:
                v=(i*7+j*11+(i*j)%7)%4
            cells.append((i,j,v,row))
    raw=b"\x00\x00"+b"".join(struct.pack("<6h",i,j,0,a,b,0) for i,j,a,b in cells)
    data=base64.b64encode(raw).decode()
    return f'''[node name="{label}" type="TileMapLayer" parent="Environment"]
position = Vector2({x},{y})
texture_filter = 1
tile_set = ExtResource("StreetTiles")
tile_map_data = PackedByteArray("{data}")

'''


def obstacle_regions(w,h,walks):
    xs=sorted({0,w,*[v for p in walks for v in (p[0],p[2])]})
    ys=sorted({0,h,*[v for p in walks for v in (p[1],p[3])]})
    boxes=[]
    active={}
    for ya,yb in zip(ys,ys[1:]):
        runs=[]; start=None
        for xa,xb in zip(xs,xs[1:]):
            is_open=any(lo<=xa and bot<=ya and hi>=xb and top>=yb for lo,bot,hi,top in walks)
            if is_open:
                if start is not None:
                    runs.append((start,xa))
                    start=None
            elif start is None:
                start=xa
        if start is not None:
            runs.append((start,w))
        nxt={}
        for l,r in runs:
            if (l,r) in active:
                b=active[(l,r)]
                boxes[b]=(l,boxes[b][1],r,yb)
                nxt[(l,r)]=b
            else:
                nxt[(l,r)]=len(boxes)
                boxes.append((l,ya,r,yb))
        active=nxt
    return boxes


def txt(name,copy,x,y,width,pt,back):
    theme_bg='theme_override_styles/normal = SubResource("Plaque")\n' if back else ""
    return f'''[node name="{name}" type="Label" parent="Environment"]
offset_left = {x-width/2:.1f}
offset_top = {y:.1f}
offset_right = {x+width/2:.1f}
offset_bottom = {y+19:.1f}
mouse_filter = 2
theme_override_colors/font_color = Color(0.95, 0.9, 0.76, 1)
theme_override_colors/font_outline_color = Color(0.13, 0.18, 0.21, 1)
theme_override_constants/outline_size = 2
theme_override_fonts/font = ExtResource("CqFont")
theme_override_font_sizes/font_size = {pt}
{theme_bg}text = {json.dumps(copy,ensure_ascii=False)}
horizontal_alignment = 1
vertical_alignment = 1

'''


def write_level(key):
    w,h,sky=GRADES[key]
    spec=STREETS[key]
    if key=="hongyadong_upper": h=592  # View below the upper deck, not a larger 3D street.
    night=key.startswith("hong") or key=="jiefangbei"
    skyline="hongyadong_upper" if key=="jiefangbei" else key
    terrain="res://scenes/chapter_09_chongqing/parts/"+key+"_streetset.tscn"
    boxes=obstacle_regions(w,h,spec["walks"])
    for _,x,y,*_ in frontage.RESIDENTS[key]:
        boxes.append((x-10,y-5,x+10,y+5))
    terrain_ref=('\n[ext_resource type="Texture2D" path="res://assets/art/backgrounds/chongqing/shibati_terrain.png" id="Slope"]' if key=="shibati_lower" else "")
    if key=="hongyadong_upper":
        terrain_ref="\n"+terrace.REF
    if key=="jiaochangkou_upper":
        terrain_ref="\n"+streets.REF+"\n"+shops.REF
    if key=="hongyadong_river":
        terrain_ref="\n"+streets.REF+'\n[ext_resource type="PackedScene" path="res://scenes/chapter_09_chongqing/parts/river_direction_post.tscn" id="Sign"]'
    if key=="jiefangbei":
        terrain_ref='\n[ext_resource type="Texture2D" path="res://assets/art/props/chongqing_streets/jiefangbei_clock.png" id="Monument"]\n'+INN_TEXTURE
    t=f'''[gd_scene format=3]

[ext_resource type="PackedScene" path="{terrain}" id="StreetSet"]
[ext_resource type="TileSet" path="res://assets/tilesets/chongqing_streets.tres" id="StreetTiles"]
[ext_resource type="Texture2D" path="res://assets/art/backgrounds/chongqing/{sky}.png" id="Sky"]
[ext_resource type="PackedScene" path="res://scenes/chapter_09_chongqing/parts/{skyline}_skyline.tscn" id="Skyline"]
[ext_resource type="FontFile" path="{FONT}" id="CqFont"]{terrain_ref}
{frontage.TEX}
{frontage.cast_refs(key)}

[sub_resource type="StyleBoxFlat" id="Plaque"]
content_margin_left = 3.0
content_margin_right = 3.0
bg_color = Color(0.15,0.19,0.21,0.96)
border_width_bottom = 1
border_width_top = 1
border_color = Color(0.54,0.51,0.46,0.8)

'''
    for i,(l,top,r,bottom) in enumerate(boxes):
        t+=f'[sub_resource type="RectangleShape2D" id="Ledge{i}"]\nsize = Vector2({r-l}, {bottom-top})\n\n'
    t+=f'''[node name="Cq{key.title().replace("_","")}" type="Node2D"]
texture_filter = 1
metadata/native_chunks = PackedStringArray("airport_floor","authored_chongqing","terminal_cq_{key}")
metadata/native_click_navigation = true
metadata/world_origin_x = 0
metadata/world_width = {w}
metadata/world_height = {h}
metadata/authored_chongqing_elevation = true

[node name="Environment" type="Node2D" parent="."]

[node name="SkyAndRiverAtmosphere" type="Sprite2D" parent="Environment"]
centered = false
texture = ExtResource("Sky")

[node name="SkylineAssets" parent="Environment" instance=ExtResource("Skyline")]

'''
    if key=="hongyadong_river":
        t+=cells_layer("JialingWater",(0,429,w,h),6)
    elif key=="hongyadong_upper":
        t+=cells_layer("JialingBelowTheBalcony",(0,407,w,h),6)
    elif key=="shibati_lower":
        t+='[node name="PaintedHillside" type="Sprite2D" parent="Environment"]\ncentered = false\ntexture = ExtResource("Slope")\n\n'
    elif key=="jiaochangkou_upper":
        t+=upper_street_tiles()
    else:
        t+=cells_layer("DistantTerrainAtEdge",(0,410,w,h),4 if night else 7)
    for i,r in enumerate(spec["pavement"]):
        t+=cells_layer("StonePaving"+str(i),r,4 if night else (1 if key=="shibati_lower" else 0))
    if key=="jiefangbei":
        # The planting beds, not a hidden line on plain paving, divide the
        # plaza's upper promenade from its food stalls.
        for x in (192,681):
            t+=cells_layer(f"Garden{x}",(x,281,x+192,345),7)
    if key=="hongyadong_upper":
        t+=cells_layer("JialingBelowTheCantilever",(341,447,656,h),6)
    for i,r in enumerate(spec["roads"]):
        t+=jiabin_street_tiles() if key=="hongyadong_river" else cells_layer("MarkedLocalRoad"+str(i),r,5 if night else 2,"road",CROSSINGS[key])
    t+='[node name="EditableStreetDepth" parent="Environment" instance=ExtResource("StreetSet")]\n\n'
    if key=="jiefangbei":
        t+='[node name="LiberationMonument" type="Sprite2D" parent="Environment"]\nposition = Vector2(518, 179)\ntexture = ExtResource("Monument")\n\n'
    if key=="jiaochangkou_upper":
        t+=upper_street_fronts()
    t+=frontage.decorate(key)
    if key=="hongyadong_upper": t+=terrace.nodes()
    if key=="jiefangbei":
        t+=artwork("ClockInn",782,148,"entrance")
    for i,value in enumerate(spec["signs"]):
        t+=txt(f"Wayfinding{i}",*value)
    if key=="hongyadong_river":
        t+='[node name="RiverwalkSteps" type="TileMapLayer" parent="Environment"]\nposition = Vector2(1088,393)\ntile_set = ExtResource("Yuzhong")\ntile_map_data = PackedByteArray("AAAAAAAAAAAAAAIAAAABAAAAAAAAAAIAAAA=")\n\n[node name="RiversideDirections" parent="Environment" instance=ExtResource("Sign")]\nposition = Vector2(1124,347)\n\n'
    for group,d in (("NPCs",{}),("SpawnPoints",spec["spawns"]),("Exits",spec["exits"]),("EncounterAnchors",spec["hooks"])):
        t+=f'[node name="{group}" type="Node2D" parent="."]\n\n'
        if group=='NPCs': t+=frontage.people(key)
        for marker,(x,y) in d.items():
            t+=f'[node name="{marker}" type="Marker2D" parent="{group}"]\nposition = Vector2({x}, {y})\n\n'
    t+='[node name="Collisions" type="Node2D" parent="."]\n\n'
    for i,(l,top,r,bottom) in enumerate(boxes):
        t+=f'''[node name="Boundary{i}" type="StaticBody2D" parent="Collisions"]
position = Vector2({(l+r)/2}, {(top+bottom)/2})

[node name="Shape" type="CollisionShape2D" parent="Collisions/Boundary{i}"]
shape = SubResource("Ledge{i}")

'''
    (LEVEL/("cq_"+key+".tscn")).write_text(compose_depth(key,t).rstrip()+"\n")


if __name__=="__main__":
    import argparse
    parser=argparse.ArgumentParser()
    parser.add_argument('--room', choices=GRADES, help='Only rebuild this street and its editable architecture.')
    room=parser.parse_args().room
    if not room:
        tile_set()
    for key,writer in zip(GRADES,(upper_town,shibati,town_street,jiabin,plaza)):
        if room and key!=room:continue
        district=District(key)
        writer(district)
        district.save_district()
        write_level(key)
