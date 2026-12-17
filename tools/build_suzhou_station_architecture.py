#!/usr/bin/env python3
"""Optional editor-time authoring tool; no runtime geometry generation."""
from math import hypot, degrees, atan2
from pathlib import Path
from build_shanghai_metro_architecture import Set

OUT = Path(__file__).resolve().parents[1] / "scenes/chapter_03_suzhou/parts"


def diag(b, name, x1, y1, x2, y2, thickness, z, color):
    return b(name, (x1+x2)/2, (y1+y2)/2, hypot(x2-x1,y2-y1)+1, thickness,
             12, z, color, roll=degrees(atan2(y1-y2,x2-x1)))


def bay(b, tag, x, y, width, height, z, patterns=True):
    b("WindowRecess"+tag, x, y, width+7, height+9, 10, z, "556468")
    b("Glazing"+tag, x, y, width, height, 4, z+6, "6c8794")
    b("GlazingSky"+tag, x, y-height/4, width, height/2, 3, z+9, "819ba5")
    b("HorizontalMullion"+tag, x, y+height/8, width, 2, 7, z+11, "bdc6bc")
    b("VerticalMullion"+tag, x, y, 3, height+2, 7, z+11, "bdc6bc")
    if patterns:
        w, h = width*.46, height*.44
        a, B, c, d = (x-w,y), (x,y-h), (x+w,y), (x,y+h)
        for i, ((x1,y1),(x2,y2)) in enumerate(((a,B),(B,c),(c,d),(d,a))):
            diag(b, f"Rhombus{tag}_{i}", x1,y1,x2,y2,2,z+14,"c2cac1")


def door(b, tag, x, width, y=119, height=72):
    b("DoorRecess"+tag, x, y, width+24, height+17, 22, 0, "40494c")
    b("LimestoneLintel"+tag, x, y-height/2-4, width+32, 9, 34, 11, "c8c9bd")
    b("DoorGlass"+tag, x, y, width, height-1, 16, 7, "62808b")
    b("DoorGlassTone"+tag, x, y-height/5, width, height/2, 10, 17, "7796a1")
    for dx in (-width/2, -width/6, width/6, width/2):
        at=round(x+dx)
        b("DoorFrame"+tag+str(at), x+dx, y, 4, height, 16, 17, "b7bfb8")
    b("DoorRail"+tag, x, y+height/10, width, 3, 14, 21, "c0c6b7")
    b("DoorThreshold"+tag, x, y+height/2, width+28, 5, 23, 19, "747d77")


def exterior():
    s=Set(); b=s.box
    b("SkyBehindRoofs",320,25,690,140,4,-83,"778993")
    b("LimestoneFoundation",320,109,700,115,23,-24,"91968f")
    b("WhiteStoneFacade",320,107,674,96,20,-8,"d2d0c3")
    b("WallPlinth",320,151,684,17,28,4,"969e96")
    for x in (31,89,330,386,442,498,554,610):
        bay(b,str(x),x,112,37,55,6)
    for x in (5,61,116,312,348,406,462,518,574,637):
        b("WhitePier"+str(x),x,111,10,91,27,13,"dad9cc")
        b("PierRebate"+str(x),x+4,111,3,88,28,17,"b3b7a9")
    door(b,"Main",216,164,119,72)
    # The roof volume has overlapping, low angular gables and no pagoda ornament.
    for name,x,w,ridge in (("West",73,155,35),("Porch",216,216,15),
                           ("Centre",391,186,23),("East",553,186,37)):
        eave=72
        b("RoofFascia"+name,x,eave,w+6,11,24,13,"3e4b53")
        b("GableBacking"+name,x,61,w-8,21,16,3,"6c7a7a")
        for i in range(7):
            half=w/2*(1-i/9)
            y=eave-i*(eave-ridge)/8
            b(f"RoofCourse{name}_{i}",x,y,2*half,7,30-i,11-i,"4f5a5d" if i%2 else "414e55")
        diag(b,"WestBlackTileEave"+name,x-w/2,eave,x,ridge,6,25,"343d46")
        diag(b,"EastBlackTileEave"+name,x,ridge,x+w/2,eave,6,25,"343d46")
        diag(b,"WestEaveHighlight"+name,x-w/2,eave-3,x,ridge-3,2,29,"6b7878")
        diag(b,"EastEaveHighlight"+name,x,ridge-3,x+w/2,eave-3,2,29,"6b7878")
        b("SteelFrieze"+name,x,77,w-3,3,21,24,"80908a")
    s.save("SuzhouOldTownStationFacade",OUT/"suzhou_station_facade.tscn")


def hall(style):
    upper=style=="concourse"
    h=160 if upper else 192
    s=Set(height=h); b=s.box
    b("StationHallShell",320,h/2,690,h+32,21,-30,"a5a799")
    b("LimestoneBase",320,h-20,690,47,24,-5,"9fa99d")
    b("CeilingFascia",320,22 if upper else 26,690,29,42,10,"535f60")
    for x in (50,156,262,368,474,580):
        b("RecessedCeilingLight"+str(x),x,17,79,6,11,29,"d0d5c1")
    for x in (27,96,163,230,297,364,431,498,565,628):
        bay(b,str(x),x,108 if upper else 106,55,69 if upper else 102,-5)
    for x in (5,58,128,195,263,331,399,466,533,601,638):
        b("InteriorPier"+str(x),x,103,8,126,18,8,"cdcec1")
        b("InnerFace"+str(x),x+3,103,3,123,23,9,"9ea79b")
    truss_y=51 if upper else 44
    for x in range(0,640,64):
        diag(b,"TrussUp"+str(x),x,truss_y+11,x+32,truss_y-11,4,23,"7a8b89")
        diag(b,"TrussDown"+str(x),x+32,truss_y-11,x+64,truss_y+11,4,23,"adb8a7")
    if upper:
        door(b,"EastExit",560,135,119,73)
    b("InteriorStoneSkirt",320,h-4,682,7,23,22,"6f8078")
    s.save("SuzhouStationConcourse" if upper else "SuzhouStationServiceHall",
           OUT / f"suzhou_station_{style}.tscn")


def platform():
    s=Set(height=128,transparent=True); b=s.box
    for tag,x in (("West",96),("East",544)):
        b("WingRecess"+tag,x,64,193,133,31,-4,"6b7981")
        b("LimestoneWing"+tag,x,42,193,91,24,9,"b6b9ac")
        for i, dx in enumerate((-62,0,62)):
            bay(b,tag+str(i),x+dx,67,51,62,13)
        b("WingRoofBeam"+tag,x,15,193,20,30,22,"525d63")
        b("WingKickPlate"+tag,x,115,193,12,24,18,"85948d")
    s.save("SuzhouStationPlatformWings",OUT/"suzhou_station_platform_wings.tscn")


if __name__ == "__main__":
    exterior()
    hall("concourse")
    hall("service_hall")
    platform()
