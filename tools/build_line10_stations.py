#!/usr/bin/env python3
"""Author seven Shanghai Line 10 shell scenes and their original finishes.

Game launch does not run this helper. It writes only explicit mesh/material
part resources, never touched reader kits, routing, markers, or rolling stock.
"""
from pathlib import Path
import re
from random import Random
from PIL import Image, ImageDraw
from build_shanghai_metro_architecture import Set

ROOT=Path(__file__).resolve().parents[1]
PART=ROOT/"scenes/chapter_02_shanghai/parts"
ART=ROOT/"assets/art/props/line10_station"
PREFIX="res://assets/art/props/line10_station/"
PALETTE={
  "porcelain":("ded7c5","ceramic"),
  "limestone":("c5baa7","limestone"),
  "graphite":("667176","brushed"),
  "glazing":("7496a0","glazing"),
  "jade":("6e8886","ceramic"),
  "mural":("fbede2","nanjing_relief"),
  "concrete":("bac0bf","aggregate"),
}
PURPLE="b39acc"
DARK="29333b"
CREAM="ded6c6"


def tone(h,g=0):
    return tuple(max(0,min(255,int(h[i:i+2],16)+g)) for i in (0,2,4))


def textures():
    ART.mkdir(parents=True,exist_ok=True)
    rng=Random(230)
    for tag in ("ceramic","limestone","brushed","glazing","aggregate"):
        img=Image.new("RGB",(64,64),"#ffffff")
        d=ImageDraw.Draw(img)
        for y in range(64):
            for x in range(64):
                if tag=="ceramic":
                    k=-13 if x%32==0 or y%32==0 else (0 if x%32==1 or y%32==1 else -rng.randrange(0,4))
                elif tag=="brushed":
                    k=-6-rng.randrange(0,12)-(3 if y%5==0 else 0)
                elif tag=="limestone":
                    v=x*3-y*2
                    k=-(2 if x%2 else 4)-rng.randrange(8)-(11 if v%53 in (1,2) else 0)
                elif tag=="aggregate":
                    k=-rng.randrange(7)-(11 if rng.random()<.1 else 0)
                else:
                    k=-(y//4)%17-(14 if (x+y//2)%29 in (0,1,2,3) else 0)
                d.point((x,y),tone("f7f7f5",k))
        img.save(ART/(tag+".png"),optimize=True)
    # Hand-drawn ceramic linework, original and non-photographic. Nanjing
    # frontage heights step and shop awnings vary; it is not a traced mural.
    img=Image.new("RGB",(256,96),"#dbcdbb")
    d=ImageDraw.Draw(img)
    d.rectangle((0,0,255,95),outline="#715850",width=2)
    d.rectangle((4,4,251,91),outline="#b38e79")
    d.rectangle((10,79,245,83),fill="#98806d")
    x=13
    for i,(w,h) in enumerate([(28,49),(32,56),(25,46),(34,62),(32,52),(24,39),(31,53),(30,44)]):
        y=77-h
        c=["#9a785e","#ae866e","#a98871","#ad816a"][i%4]
        d.rectangle((x,y,x+w-3,77),fill=c,outline="#79584b")
        d.rectangle((x-2,y-2,x+w-2,y+2),fill="#735548")
        if i in [1,3,4]:
            d.line([(x+w//3,y-6),(x+w//3,y-8),(x+2*w//3,y-8),(x+2*w//3,y-2)],fill="#7e5c4f",width=2)
        for hy in range(y+7,61,10):
            for hx in range(x+4,x+w-6,7):
                d.rectangle((hx,hy,hx+3,hy+4),fill="#dfc7aa",outline="#927057")
        d.rectangle((x,67,x+w-3,71),fill=("#a35e51" if i%2 else "#d2ae87"))
        d.line([(x+5,73),(x+w-8,73)],fill="#cdb19b")
        x+=w-1
    for x,y in ((22,85),(48,82),(70,85),(105,83),(126,85),(159,82),(192,84),(224,84)):
        d.point((x,y-4),fill="#6f5749")
        d.line([(x,y-3),(x,y),(x+1,y+1)],fill="#6f5749")
    img.save(ART/"nanjing_relief.png",optimize=True)


class Architecture(Set):
    def __init__(self,width=640,height=226):
        super().__init__(width=width,height=height,shrink=1)
        self.textures={}

    def box(self,name,x,y,w,h,depth,z,material,*args,**kwargs):
        if material in PALETTE:
            color,texture=PALETTE[material]
            self.textures[color]=texture
        else:
            color=material
        super().box(name,x,y,w,h,depth,z,color,*args,**kwargs)

    def save_kit(self,name,file):
        path=PART/file
        super().save(name,path)
        text=path.read_text()
        ext="\n".join(f'[ext_resource type="Texture2D" path="{PREFIX}{t}.png" id="{t}"]'
                    for t in sorted(set(self.textures.values())))
        text=text.replace("[gd_scene format=3]\n\n","[gd_scene format=3]\n\n"+ext+"\n\n",1)
        for col,t in self.textures.items():
            start=text.index(f'[sub_resource type="StandardMaterial3D" id="Mat_{col}"]')
            stop=text.index("\n\n",start)
            addition=f'\nalbedo_texture = ExtResource("{t}")\ntexture_filter = 0'
            if t!="nanjing_relief":
                addition+='\nuv1_triplanar = true\nuv1_scale = Vector3(1.05,1.05,1.05)'
            text=text[:stop]+addition+text[stop:]
        if "nanjing_relief" in self.textures.values():
            # BoxMesh face UVs are parts of a box atlas. The relief is a
            # dedicated flat ceramic artwork, so map the full sheet to it.
            node='[node name="GlazedStreetRelief" type="MeshInstance3D" parent="ViewportFrame/Render/Set"]'
            at=text.index(node)
            text=text[:at]+re.sub(r'mesh = SubResource\("Box_\d+"\)', 'mesh = SubResource("StreetReliefFace")', text[at:],count=1)
            at=text.index('[node ')
            text=text[:at]+'[sub_resource type="QuadMesh" id="StreetReliefFace"]\nsize = Vector2(8.3125, 2.625)\n\n'+text[at:]
            text=text.replace('position = Vector3(0.125, -0.46875, 0.03125)','position = Vector3(0.125, -0.46875, 0.18)',1)
        # Complete interior plate. Render once unless a native door is animated.
        path.write_text(text.replace('render_target_update_mode = 2','render_target_update_mode = 1'))


def backing(s,stone,base,tone,profile):
    b=s.box; w=s.width
    b("Substructure",w/2,110,w+36,245,31,-80,"39464a")
    b("Cladding",w/2,110,w+24,224,13,-52,stone)
    b("ShadowAtWallBase",w/2,207,w+20,25,28,-17,"323b42")
    b("BaseStone",w/2,194,w+20,12,27,-3,base)
    b("LineTenEnamel",w/2,164,w+20,10,21,-21,PURPLE)
    b("EnamelShade",w/2,171,w+20,2,21,-15,"786586")
    for x in range(28,w,64):
        b(f"VerticalSeam{x}",x,109,1.2,89,26,-42,"a39a88" if stone=="limestone" else "a2a9a6")
    b("SoffitShade",w/2,22,w+32,40,89,3,"33393f")
    b("Soffit",w/2,14,w+30,28,96,13,tone)
    b("SoffitLip",w/2,29,w+28,3,72,12,"778087")
    for i,x in enumerate(range(63,w,127)):
        ww=89 if profile=="vault" else 102
        b(f"LightRecess{i}",x,18,ww,10,18,64,"202a35")
        b(f"Diffuser{i}",x,18,ww-11,4,17,68,"e1e9de")
        b(f"DiffuserLowerReflection{i}",x,22,ww-16,2,13,70,"a9b9bb")


def pier(s,name,x,y=112,w=24,h=161,tone="porcelain"):
    b=s.box
    b(name+"Core",x,y,w,h,31,2,tone)
    b(name+"CoolFlank",x+w/2-3,y,5,h-2,34,6,"87918f")
    b(name+"BrightQuoin",x-w/2+3,y,4,h-2,34,7,"e4e0d2")
    b(name+"Foot",x,y+h/2-5,w+7,16,38,8,"74817e")
    b(name+"Cap",x,y-h/2+5,w+8,13,38,8,"b9bfc0")


def alcove(s,name,x,w,start,footer,tone,rail="plum",down=False):
    b=s.box
    sign=PURPLE if rail=="plum" else ("91b881" if rail=="green" else "d7b06c")
    b(name+"Recess",x,(start+footer)/2,w,footer-start,53,-29,DARK)
    b(name+"FarLanding",x,start+35,w-13,44,15,-31,"3d5357")
    b(name+"Lintel",x,start-5,w+20,23,38,17,tone)
    b(name+"WayfindingBar",x,start+8,w-5,3,43,22,sign)
    for side in (-1,1):
        b(name+"Pier"+str(side),x+side*(w/2+6),(start+footer)/2,12,footer-start,50,15,tone)
        b(name+"Rail"+str(side),x+side*(w/2-16),footer-47,4.5,68,8,19,"c0c6bb",pitch=-23 if down else 24,roll=side*3)
    for j in range(11):
        yy=footer-7*j
        ww=w-10-j*.72
        band=["949b93","89928e","818b8a"][j%3]
        b(name+"Tread"+str(j),x,yy,ww,7.4,28-j*.7,12-j*2.0,band)
        b(name+"Nosing"+str(j),x,yy+2,ww-2,1.6,23,15-j*2.0,"515f65")
    b(name+"Toe",x,footer+7,w+12,3,23,6,"99a3a0")


def directory(s,name,x,w,y=82):
    b=s.box
    b(name+"Frame",x,y,w,35,18,30,"444c54")
    b(name+"Face",x,y,w-6,29,14,35,"24323c")
    b(name+"Reflect",x,y-12,w-11,1.5,15,39,"a1a9ac")


def benches(s,name,x,y=199):
    b=s.box
    b(name+"Back",x,y-22,74,19,12,4,"graphite")
    b(name+"Seat",x,y-8,78,7,31,18,"aab3ae")
    b(name+"Shade",x,y-4,75,3,31,17,"627073")
    for dx in (-28,28):
        b(name+"Leg"+str(dx),x+dx,y+1,3,14,9,19,"808f91")


def louver(s,name,x,y,w=56,h=52):
    b=s.box
    b(name+"Frame",x,y,w,h,11,3,"graphite")
    b(name+"AirVoid",x,y,w-7,h-7,11,9,"424b52")
    for i in range(8):
        b(name+"Vent"+str(i),x,y-h/2+9+i*4.6,w-11,1.9,7,15,"818e8b")


def cabinet(s,name,x,y=177,tone="graphite"):
    b=s.box
    b(name+"Body",x,y,38,50,22,9,tone)
    b(name+"Face",x,y,32,44,14,19,"9faead")
    b(name+"Window",x,y-7,24,19,12,24,"46606a")
    b(name+"Handle",x+8,y+7,6,4,5,33,"e1c9a6")
    b(name+"Foot",x,y+26,40,6,25,10,"677680")


def nanjing_transfer():
    s=Architecture()
    backing(s,"porcelain","8a9292","72797d","transfer")
    b=s.box
    for x in (15,149,489,631):
        pier(s,"TransferPier"+str(x),x,w=17)
    alcove(s,"Line2Landing",71,98,70,201,"a4aea9","green")
    alcove(s,"PaidLine10Stair",552,116,64,200,"b7b9af",down=True)
    b("ReliefBacking",324,130,278,96,39,-19,"9a8471")
    b("GlazedStreetRelief",324,128,266,84,8,1,"mural")
    b("ReliefUpperMoulding",324,84,282,5,21,13,"d7b898")
    b("ReliefSill",324,174,282,8,25,11,"ad997f")
    cabinet(s,"Emergency",459,178)
    directory(s,"Approach",324,232,55)
    directory(s,"TransferWayfinding",552,116,46)
    directory(s,"FromLineTwo",71,101,53)
    s.save_kit("EastNanjingPaidLine10", "line10_nanjing_interchange.tscn")


def nanjing_hall():
    s=Architecture()
    backing(s,"limestone","a19b8c","757e7b","hall")
    for x in (13,141,348,503,630):
        pier(s,"PassagePier"+str(x),x,w=21,tone="limestone")
    alcove(s,"StreetLanding",68,92,76,198,CREAM,"gold")
    alcove(s,"PlatformStairs",565,107,75,197,CREAM,down=True)
    directory(s,"HallMap",313,114,131)
    m=s.box
    m("MapPrint",313,131,99,19,14,37,"abb8af")
    for i,h in enumerate(("758d77",PURPLE,"a78478")):
        m(f"RouteLine{i}",310-i*11,126+i*5,69,1.5,13,41,h)
    louver(s,"RoomDuct",473,110,w=38,h=34)
    directory(s,"Ticketing",237,103,83)
    directory(s,"ReaderDirection",425,110,70)
    directory(s,"HallArrival",71,103,52)
    directory(s,"PlatformDirection",563,113,53)
    s.save_kit("EastNanjingLine10TicketConcourse", "line10_nanjing_hall.tscn")


def doors(s, door_x, bank, open_bay=None):
    b=s.box
    w=s.width
    b("TrackWell",(w/2),134,w+30,146,18,-48,"263840")
    b("TrackSlab",(w/2),203,w+20,15,18,-44,"414c50")
    b("Sill",(w/2),200,w+24,9,18,22,"3f464c")
    b("CanopyVault",(w/2),47,w+30,28,85,9,"667878")
    b("CanopyLip",(w/2),62,w+30,3,90,19,"929e9d")
    for j,x in enumerate(door_x):
        n=f"ScreenBay{j}"
        if j!=open_bay:
            b(n+"LeftGlass",x-28,122,54,111,7,9,"glazing")
            b(n+"RightGlass",x+28,122,54,111,7,9,"glazing")
            b(n+"MeetingRail",x,122,4,109,9,15,"7e918d")
            b(n+"LineStripe",x,142,109,6,10,16,PURPLE)
            b(n+"KickPlate",x,177,109,8,10,15,bank)
            b(n+"ReflectionLeft",x-31,96,9,43,2,15,"91adac",roll=-20)
            b(n+"ReflectionRight",x+37,94,3,29,2,15,"9cb3b0",roll=-20)
        else:
            # Recessed open PSD architecture, not substitute rolling stock.
            b(n+"OpenRecess",x,114,101,130,26,-40,"23333c")
            b(n+"ParkedLeftLeaf",x-51,122,12,111,7,9,"glazing")
            b(n+"ParkedRightLeaf",x+51,122,12,111,7,9,"glazing")
            b(n+"SealedThreshold",x,182,102,9,11,19,"a4b2a9")
        for side in (-1,1):
            b(n+"Post"+str(side),x+side*55,123,5,119,7,19,"8e9d9d")
        b(n+"Header",x,67,117,9,15,14,bank)
        b(n+"Status",x+47,68,4,3,14,23,"aed49e" if j==open_bay else "bba883")


def platform(station):
    s=Architecture()
    if station=="nanjing":
        dock=448
        backing(s,"porcelain","84938f","657d79","platform")
        doors(s,[97,214,331,dock,565],"68787f")
        for x in (14,273,505,627):
            pier(s,"PlatformColumn"+str(x),x,120,19,160)
        alcove(s,"ComingFromConcourse",61,97,77,190,"aab3ad")
        directory(s,"StationName",310,232,88)
        directory(s,"PlatformService",319,281,123)
        directory(s,"DoorMarker",dock,80,48)
    elif station=="yuyuan":
        backing(s,"limestone","9c9887","756e5f","platform")
        doors(s,[68,185,302,419,536],"7d776b")
        for x in (134,361,481,627):
            pier(s,"StonePost"+str(x),x,119,21,162,"limestone")
        benches(s,"WallBench",259,y=206)
        alcove(s,"PaidConcourseStair",548,119,69,202,CREAM,"gold")
        directory(s,"UpperLevelWayfinding",548,120,48)
        directory(s,"YuyuanWallName",298,219,93)
    else:
        backing(s,"porcelain","8b9a9e","5b6973","wide")
        doors(s,[68,185,302,419,536],"657984")
        for x in (134,280,449,626):
            pier(s,"PlatformStructure"+str(x),x,119,26,163,"porcelain")
        alcove(s,"B1MetroConcourse",541,120,69,200,"a2adaf","gold")
        cabinet(s,"Comms",320,166)
        directory(s,"RailwayMetroName",300,212,88)
        directory(s,"TransferUp",542,125,44)
    s.save_kit("Line10"+station.title()+"Platform",f"line10_{station}_platform_wall.tscn")


def yuyuan_hall():
    s=Architecture()
    backing(s,"limestone","96958a","796f61","vault")
    for x in (15,145,288,499,634):
        pier(s,"WarmStonePier"+str(x),x,w=22,tone="limestone")
    alcove(s,"FromTrackStair",68,96,70,196,CREAM)
    alcove(s,"ToFuyouRoad",558,117,62,201,"d1c1a2","gold")
    directory(s,"StreetHeader",558,125,40)
    directory(s,"YuyuanExit",236,180,72)
    directory(s,"FareExit",426,116,75)
    b=s.box
    b("InsetDisplay",240,133,123,55,17,2,"806e5d")
    b("WindowLatticePaper",240,132,116,49,9,13,"e5d6b7")
    for x in range(188,297,13):
        b(f"VerticalLattice{x}",x,132,1.5,48,6,20,"987b61")
    for y in (111,132,153):
        b(f"HorizontalLattice{y}",240,y,114,1.7,6,20,"987b61")
    benches(s,"ExitWaitingBench",216,202)
    s.save_kit("YuyuanGardenLine10ExitConcourse", "line10_yuyuan_exit_wall.tscn")


def hongqiao_hall():
    s=Architecture(1024)
    backing(s,"porcelain","99a6a8","636e78","wide")
    for x in (18,152,262,543,704,967,1018):
        pier(s,"MainSpanColumn"+str(x),x,w=26,h=177)
    alcove(s,"FromPlatform",79,103,70,197,"aab4b6")
    alcove(s,"RailwayDepartureStair",790,149,67,205,"a7b4b9","gold")
    directory(s,"Departure2F",791,155,45)
    directory(s,"StationHeader",597,148,50)
    directory(s,"GuideBack",80,110,50)
    directory(s,"PaidMetroExit",430,119,153)
    b=s.box
    b("DepartureInfoHousing",404,84,251,108,33,8,"333f48")
    b("DepartureInfoGlass",404,83,240,99,15,27,"253541")
    for y in (60,80,99,119):
        b(f"TimetableGuide{y}",405,y,226,1.6,16,32,"52666d")
    louver(s,"ClerestoryVent",948,103,w=74,h=64)
    cabinet(s,"InformationCabinet",930,174)
    benches(s,"ClearSpaceBench",603,197)
    s.save_kit("HongqiaoB1MetroExitAndRailwayConnection", "line10_hongqiao_b1_wall.tscn")


if __name__=="__main__":
    textures()
    nanjing_transfer()
    nanjing_hall()
    platform("nanjing")
    platform("yuyuan")
    platform("hongqiao")
    yuyuan_hall()
    hongqiao_hall()
