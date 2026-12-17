#!/usr/bin/env python3
"""Offline editable Shanghai Transrapid SMT stock (Blender -- NEW_DIRECTORY)."""
import math
from pathlib import Path
import sys
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_pingjiang_models import Part, palette
from build_rolling_stock import block, panel

P = 24
WIDTH = 1.85
LENGTH = 24.8
# Side height is flat through the window band; gentle running skirt and roof curves.
# X, bottom, roof height, half width. Additional sampled stations create a smooth nose.
NOSE = [(0,.67,1.23,.29),(.50,.57,1.47,.66),(1.42,.49,1.79,1.09),
        (2.79,.43,2.21,1.49),(4.16,.40,2.75,1.69),
        (5.76,.40,3.36,1.80),(7.30,.40,3.68,1.85),(8.8,.40,3.70,1.85)]
BACK = [(24.57,.40,3.70,1.85),(24.74,.46,3.61,1.78)]
FRONT = [(.06,.46,3.61,1.78),(.23,.40,3.70,1.85)]
# Levels include the exact aperture bounds so the side panels really are cut.
BELT = [(0.,.68),(.53,.89),(.68,.97),(.81,1),(.88,1),(.92,1),(1.09,1),
        (1.33,1),(1.40,1),(1.57,1),(1.66,1),(1.92,1),(2.12,1),(2.39,1),
        (2.63,1),(2.71,1),(2.85,1),(2.92,1),(3.01,.984),(3.14,.948),
        (3.27,.898),(3.41,.815),(3.52,.700),(3.60,.552),(3.65,.387),
        (3.69,.197),(3.70,0.)]
DOTS = {
    1: ["1"],
    2: ["1","1"],
    3: ["1","1","1"],
    4: ["11111","10101","10101","11011","10001","11111"],
    5: ["11111","00100","11110","01010","01010","11111"],
}


def pchip(rows, x, column):
    if x <= rows[0][0]:
        return rows[0][column]
    if x >= rows[-1][0]:
        return rows[-1][column]
    dx = [b[0]-a[0] for a,b in zip(rows,rows[1:])]
    slope = [(b[column]-a[column])/d for a,b,d in zip(rows,rows[1:],dx)]
    m = [slope[0]]+[(2*a*b/(a+b) if a*b>0 else 0) for a,b in zip(slope,slope[1:])]+[slope[-1]]
    for i,(a,b,h) in enumerate(zip(rows,rows[1:],dx)):
        if x <= b[0]:
            t = (x-a[0])/h
            return ((2*t**3-3*t*t+1)*a[column] + (t**3-2*t*t+t)*h*m[i] +
                    (-2*t**3+3*t*t)*b[column] + (t**3-t*t)*h*m[i+1])
    raise AssertionError(x)


def corners(x,y,w,h,r):
    # Three steps per 90 degrees; outer ring, structural rebate and glass use
    # identical perimeter counts for independently editable bevel faces.
    pts=[]
    for xx,yy,start in [(x+w/2-r,y+h/2-r,0),(x-w/2+r,y+h/2-r,90),
                         (x-w/2+r,y-h/2+r,180),(x+w/2-r,y-h/2+r,270)]:
        for step in range(4):
            a=math.radians(start+step*30)
            pts.append((xx+r*math.cos(a),yy+r*math.sin(a)))
    return pts


def strip(part,outer,inner,z0,z1,paint,side):
    n=len(outer); ix=len(part.points)
    part.points.extend([(x*P,y*P,z0*P) for x,y in outer])
    part.points.extend([(x*P,y*P,z1*P) for x,y in inner])
    for i in range(n):
        j=(i+1)%n
        face=[ix+i,ix+j,ix+n+j,ix+n+i]
        part.face(face if side>0 else face[::-1],paint,1.08 if i in range(4,8) else .91)


def prism(part, xy, z, dz, paint):
    panel(part,xy,min(z,z+dz),max(z,z+dz),paint)


def shell(part, cab, apertures):
    rows=(NOSE if cab else FRONT)+BACK
    xx={x for x,*_ in rows}
    if cab:
        xx.update(v*.25 for v in range(1,35))
    for x0,x1,_,_ in apertures:
        xx.update((x0,x1))
    xx=sorted(xx)
    # The final roof centerline is shared; no duplicate coincident vertex strip.
    ring=[(-w,y) for y,w in BELT]+[(w,y) for y,w in reversed(BELT[:-1])]
    ids=[]
    for x in xx:
        floor,roof,wide=(pchip(rows,x,k) for k in range(1,4))
        ids.append(len(part.points))
        part.points.extend((x*P,(floor+(roof-floor)*max(0,y-.4)/3.3)*P,w*wide*P) for w,y in ring)
    n=len(ring)
    part.face(list(range(ids[0]+n-1,ids[0]-1,-1)),"e6e7db",.82)
    part.face(list(range(ids[-1],ids[-1]+n)),"d7dfd9",.84)
    for i,(a,b) in enumerate(zip(ids,ids[1:])):
        x=(xx[i]+xx[i+1])/2
        for j in range(n):
            k=(j+1)%n
            u=(ring[j][0]+ring[k][0])/2
            y=(ring[j][1]+ring[k][1])/2
            if abs(u)>.995 and any(x0<x<x1 and y0<y<y1 for x0,x1,y0,y1 in apertures):
                continue
            tint="e2e9e5"
            if y<1.40: tint="577f8e" if y<.93 else "7ba2ac"
            if 1.40<=y<1.57: tint="2791ac"
            if .82<y<.90: tint="ac9878"
            if y>3.44: tint="e7eae2"
            if cab and 3.05<=x<=7.75 and y>2.85 and abs(u)<.89:
                tint="304b61" if y<3.51 else "43637a"
            shade=(.81 if y<.68 else .90+.12*(y/3.7)) * (.83 if u<0 else 1)
            if cab and x<7.62 and tint=="e2e9e5":
                shade *= .95 + .055*math.sin(x*.7)
            part.face([a+j,a+k,b+k,b+j],tint,round(shade*28)/28)


def window(frames, glazing, x, side, w, tint, fraction=1.0):
    # Actual glass is behind the bright aluminium surround, with a rolled
    # seal and chamfer in the mesh. It does not occupy the hull's outer plane.
    z=side*WIDTH
    outer=corners(x,2.521,w+.20,.96,.13)
    seal=corners(x,2.521,w+.09,.85,.10)
    well=corners(x,2.521,w-.01,.748,.09)
    strip(frames,outer,seal,z+side*.024,z+side*.010,"b6c0b8",side)
    strip(frames,seal,well,z+side*.010,z-side*.107,"354857",side)
    prism(glazing,well,z-side*.128,side*.014,tint)
    prism(glazing,corners(x+w*.004,2.741,w*.87,.10,.035),z-side*.113,side*.006,"6d8d99")
    prism(glazing,corners(x-w*.22,2.361,w*.29,.224,.043),z-side*.108,side*.008,
          "505d62" if fraction==1.0 else "807365")
    prism(glazing,corners(x+w*.226,2.279,w*.30,.07,.02),z-side*.105,side*.011,"343f4b")


def doorway(frames, door, z, x, side, open_):
    contour=corners(x,1.917,2.34,2.036,.15)
    gasket=corners(x,1.917,2.19,1.925,.12)
    inset=corners(x,1.917,2.07,1.80,.11)
    strip(frames,contour,gasket,z+side*.022,z+side*.006,"9daea9",side)
    strip(frames,gasket,inset,z+side*.006,z-side*.067,"263646",side)
    low,high=sorted((z-side*.40,z+side*.019))
    if open_:
        prism(door,corners(x,1.934,2.043,1.81,.09),z-side*.45,side*.015,"253547")
        block(door,x-.98,x+.98,1.005,1.052,low,high,"758789")
        block(door,x-.99,x+.99,.963,1.018,z-.018,z+.018,"dbc284")
        block(door,x-.76,x+.76,2.61,2.67,z-side*.32-.010,z-side*.32+.01,"d3c599")
        for dx in (-.54,.56):
            prism(door,corners(x+dx,1.763,.052,1.27,.016),z-side*.22,side*.022,"b7aaa0")
        block(door,x-.45,x+.46,1.05,1.29,z-side*.32-.014,z-side*.32+.01,"465a5e")
        return
    # A narrow single sliding door with a flush smoked window and attached
    # livery stripe; genuine shallow rebate at the edge of the opening.
    prism(door,inset,z-side*.054,side*.012,"d9e3e0")
    prism(door,corners(x,2.276,1.59,.805,.096),z-side*.034,side*.01,"5f747d")
    prism(door,corners(x,2.282,1.44,.689,.081),z-side*.021,side*.01,"334f68")
    prism(door,corners(x,2.485,1.26,.075,.024),z-side*.008,side*.006,"7693a0")
    prism(door,corners(x,1.479,1.984,.15,.025),z-side*.036,side*.01,"2e97ae")
    prism(door,corners(x+.78,1.798,.09,.168,.02),z-side*.024,side*.01,"717d75")


def plaque(details, x, y, side, number):
    z=side*(WIDTH+.017)
    # Small car number sits on the same metal skin as the vestibule trim.
    # Hanzi strokes are geometric markings using the same shared paint atlas.
    prism(details,corners(x,y,1.73,.467,.056),z,side*.008,"405762")
    strokes=DOTS[number]
    if number<=3:
        for i in range(number):
            width=(.89 if number==1 else [.89,.75,1.12][i]) if number<=3 else .57
            yy=y+(number-1)*.069-i*.138
            prism(details,corners(x,yy,width,.046,.012),z+side*.009,side*.006,"ecd6a5")
    else:
        for i,row in enumerate(strokes):
            for j,char in enumerate(row):
                if char=="1":
                    xx=x+(j-2)*.13*side; yy=y+.16-i*.064
                    prism(details,corners(xx,yy,.12,.073,.009),z+side*.009,side*.006,"ecd6a5")


def unit(kind, number):
    cab = kind=="cab"
    # The matching end section is mirrored in Godot as a second editable instance.
    fleet=Part("Painted aluminium shell")
    frames=Part("Rebated door frames and aluminium window surrounds")
    glazing=Part("Inset glazing and seat silhouettes")
    fixed=Part("Open vestibule" if number==2 else "Closed side doors")
    badges=Part("Car numbers and skirt equipment")
    closure=Part("DepartureDoor")
    xdoor=21.0 if cab else 17.65
    windows=([9.32,11.28,13.22,15.16,17.12,19.08,23.0] if cab else
             [1.42,3.36,5.29,7.23,9.16,11.11,13.07,15.03,20.30,22.26])
    apertures=[(x-0.717,x+0.717,2.12,2.85) for x in windows]+[(xdoor-1.0,xdoor+1.,1.09,2.85)]
    shell(fleet,cab,apertures)
    for side in (-1,1):
        z=side*WIDTH
        for i,x in enumerate(windows):
            window(frames,glazing,x,side,1.55,["3e5d71","416175","4a6879","476478"][i%4],(i%3)/3)
        doorway(frames,fixed,z,xdoor,side,number==2 and side==1)
        if number==2 and side==1:
            # Static frame plus separate closure; the train closes it before
            # moving. Discard the identical closure ring—it already exists.
            dummy=Part("trim template")
            doorway(dummy,closure,z+.06,xdoor,side,False)
        plaque(badges,xdoor,3.09,side,number)
        for xx in range(9 if cab else 1,24,4):
            # Actual under-skirt segments and gaskets, not exposed rail bogies.
            prism(badges,corners(xx,0.705,1.24,.13,.033),z-side*.035,side*.056,"416172")
            prism(badges,corners(xx,.685,.89,.028,.009),z+side*.018,side*.010,"344c60")
        if cab:
            for xx,yy,c in ((1.31,1.072,"efdfbb"),(1.77,1.198,"f2ead0"),(2.25,.93,"c66e63")):
                zz=side*pchip(NOSE,xx,3)*.97
                prism(badges,corners(xx,yy,.41,.098,.036),zz,side*.035,c)
    block(badges,LENGTH-.34,LENGTH+.018,1.04,3.30,-1.55,1.55,"3b4851")
    if not cab:
        block(badges,-.018,.31,1.04,3.30,-1.55,1.55,"49525a")
    return [fleet,frames,glazing,fixed,badges]+([closure] if number==2 else [])


def main(out):
    out.mkdir(parents=True,exist_ok=True)
    for kind,number,name in (("cab",1,"transrapid_cab"),("coach",2,"transrapid_boarding"),
                             ("coach",3,"transrapid_coach"),("coach",4,"transrapid_section4"),
                             ("cab",5,"transrapid_tail")):
        dest=out/(name+".glb")
        if dest.exists():
            raise FileExistsError(dest)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        parts=unit(kind,number)
        mat,uv=palette(name,parts)
        mat.name="Painted metal, rubber seals and glazing"
        for part in parts:
            part.finish(mat,uv)
        bpy.ops.export_scene.gltf(filepath=str(dest),use_selection=True,export_animations=False,
              export_normals=False,export_vertex_color="NONE",export_texcoords=True,export_image_format="AUTO")


if __name__=="__main__":
    main(Path(sys.argv[sys.argv.index("--")+1]).resolve())
