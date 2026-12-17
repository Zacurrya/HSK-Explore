"""Original Chongqing Line 2 model. Blender: -b -P this_file -- OUTPUT_DIRECTORY."""
import math
from pathlib import Path
import sys
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from generate_pingjiang_models import Part, palette

P=24
W=1.49
L=14.8

def box(p,x,X,y,Y,z,Z,c):
    p.block(x*P,X*P,y*P,Y*P,z*P,Z*P,c)

def panel(p,x,y,w,h,z,c,r=.08):
    a,b=x-w/2,x+w/2
    d,e=y-h/2,y+h/2
    xy=[(a+r,d),(b-r,d),(b,d+r),(b,e-r),(b-r,e),(a+r,e),(a,e-r),(a,d+r)]
    p.prism([(a*P,b*P) for a,b in xy],(z-.006)*P,(z+.006)*P,c)

def body(p,cab):
    front=[(.06,.74,3.50,1.30),(.28,.68,3.67,1.43),(.65,.63,3.80,W),(1.2,.60,3.84,W)] if cab else [
        (.12,.65,3.69,1.38),(.30,.6,3.84,W)]
    sections=front+[(14.58,.6,3.84,W),(14.72,.66,3.72,1.40)]
    shape=[(-.70,0),(-.91,.085),(-1,.18),(-1,.25),(-1,.34),(-1,.72),(-.95,.85),(-.75,.956),(-.42,1),
           (.42,1),(.75,.956),(.95,.85),(1,.72),(1,.34),(1,.25),(1,.18),(.91,.085),(.70,0)]
    ids=[]
    for x,y,Y,r in sections:
        ids.append(len(p.points))
        p.points.extend((x*P,(y+(Y-y)*t)*P,w*r*P) for w,t in shape)
    n=len(shape)
    p.face(list(range(ids[0]+n-1,ids[0]-1,-1)), "596b79")
    p.face(list(range(ids[-1],ids[-1]+n)), "475b68")
    for i,(a,b) in enumerate(zip(ids,ids[1:])):
        for j in range(n):
            k=(j+1)%n
            h=(shape[j][1]+shape[k][1])/2
            c="dadfd8"
            if h<.13: c="455967"
            elif .25<h<.34: c="5494a8"
            elif .86<h<.98: c="758ba5"
            elif h>=.98: c="a0b3be"
            if cab and i<2 and .37<h<.75: c="395360"
            shade=.83+.16*h+(.045 if j>=9 else -.04)
            p.face([a+j,a+k,b+k,b+j],c,shade)

def windshield(p):
    # Add a sculpted forward bilaterally tinted cab glass to the slanted cap.
    ring=[(-1.11,2.31),(1.11,2.31),(1.03,3.27),(.86,3.49),(-.86,3.49),(-1.03,3.27)]
    ix=len(p.points)
    p.points.extend(((-.015 if y<3 else .017)*P,y*P,z*P) for z,y in ring)
    p.face(list(range(ix,ix+6)),"253e51")
    ix=len(p.points)
    p.points.extend(((-.030 if y<3 else .001)*P,y*P,z*P) for z,y in [(-.96,2.48),(.96,2.48),(.87,3.24),(-.87,3.24)])
    p.face(list(range(ix,ix+4)),"4e7488")
    box(p,-.042,.002,2.41,3.36,-.034,.034,"2e465a")
    for z in (-.91,.91):
        box(p,-.040,.009,1.31,1.46,z-.15,z+.15,"e2d9ad")
        box(p,-.043,.015,1.14,1.21,z-.09,z+.09,"996963")

def gear(p):
    for x in (2.22,12.58):
        # Concrete beam occupies +/-0.425 m and its running surface is y=0.
        # The negative-y guide housings hug the sides and never fill that gap.
        for side in (-1,1):
            zz=sorted((side*.457,side*1.29))
            box(p,x-.90,x+.90,-1.28,.67,*zz,"3f5362")
            zz=sorted((side*.51,side*1.34))
            box(p,x-.84,x+.84,-.69,-.49,*zz,"657887")
            for xx in (x-.48,x+.48):
                zz=sorted((side*.431,side*.67))
                box(p,xx-.25,xx+.25,-.66,-.37,*zz,"2d3b4b")
        # Top-running tyres only occupy y >= 0. Opposite running gear is
        # paired across the same beam, not the left/right rails of a metro.
        for xx in (x-.51,x+.51):
            xy=[((xx+.38*math.cos(i*math.tau/12))*P,(.38+.38*math.sin(i*math.tau/12))*P) for i in range(12)]
            p.prism(xy,-.26*P,.26*P,"2d3d4c")

def make(cab):
    main=Part("01 Painted aluminium profile")
    trim=Part("02 Glazing and stainless door frames")
    details=Part("03 Roof equipment and straddle guides")
    body(main,cab)
    if cab: windshield(trim)
    for side in (-1,1):
        z=side*(W+.015)
        for i,x in enumerate((2.09,5.7,7.36,8.97,12.96) if cab else (1.69,3.22,6.4,8.13,9.65,13.27)):
            panel(trim,x,2.66,1.35,.83,z,"2f495d")
            panel(trim,x,2.67,1.16,.66,z+side*.022,("4d7183","66828b","6a8290")[i%3],.07)
            panel(trim,x,2.88,.95,.082,z+side*.040,"a2aab0",.026)
            panel(trim,x-.28,2.52,.29,.193,z+side*.042,"546673",.029)
        for x in (4.12,11.25):
            panel(trim,x,2.07,1.62,1.87,z,"405766")
            panel(trim,x,2.07,1.49,1.77,z+side*.021,"c1cdca")
            for dx in (-.34,.34):
                panel(trim,x+dx,2.47,.50,.73,z+side*.038,"426578")
                panel(trim,x+dx,2.67,.39,.071,z+side*.047,"8b9ea1",.025)
            panel(trim,x,2.045,.041,1.68,z+side*.040,"334b5d",.012)
            panel(trim,x,1.51,1.39,.19,z+side*.044,"5795a9",.019)
    for x in (5.84,9.06):
        box(details,x-.88,x+.88,3.78,3.84,-.74,.74,"657b90")
        for i in range(6):
            xx=x-.62+i*.24
            box(details,xx,xx+.06,3.83,3.84,-.57,.57,"526778")
    gear(details)
    box(details,L-.24,L+.016,1.0,3.29,-1.19,1.19,"405666")
    if not cab:
        box(details,-.016,.20,1.0,3.29,-1.19,1.19,"405666")
    return [main,trim,details]

if __name__=="__main__":
    output=Path(sys.argv[sys.argv.index("--")+1]).resolve()
    output.mkdir(exist_ok=True,parents=True)
    for cab,name in ((True,"liziba_qkz2_cab"),(False,"liziba_qkz2_coach")):
        target=output/(name+".glb")
        if target.exists(): raise FileExistsError(target)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        parts=make(cab)
        mat,image=palette(name,parts)
        mat.name="Matte rail paint and shaded steel"
        for part in parts:
            part.finish(mat,image)
        bpy.ops.export_scene.gltf(filepath=str(target),use_selection=True,export_animations=False,
            export_normals=False,export_texcoords=True,export_vertex_color="NONE",export_image_format="AUTO")
