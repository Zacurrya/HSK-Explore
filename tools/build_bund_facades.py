"""Rebuild editable Bund architecture meshes from authored elevations.

Usage: python3 tools/build_bund_facades.py NEW_OUTPUT_DIR (Python + Pillow).
No Blender generator is needed; Blender can import all four standard glTFs.
Original artwork remains source material. Depth fields describe solid masonry,
recessed glazing, roof silhouettes and projecting balconies/entrances.
"""
from array import array
from collections import defaultdict
from io import BytesIO
import argparse
import json
import math
from pathlib import Path
import struct

from PIL import Image, ImageDraw

ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/"assets/art/props/bund_city"
SCALE=24.0
PARTS=("Masonry and silhouettes","Pilasters and cornices","Recessed glazing",
       "Portals and canopies","Roof and parapets","Side and rear returns",
       "Window jambs and material returns")
SPEC={
    "HankouCouncil": {
        "name":"hankou_council","rear":-58,"roof":61,"stone":(168,124,79),
        "bands":[(47,65,9),(100,112,5),(138,147,4),(163,181,8),(214,220,6),(233,240,3)],
        "pillars":[(83,90,77,166,6),(113,128,92,165,8),(153,168,91,165,8),
                   (188,204,91,165,8),(224,239,91,165,8),(264,273,76,169,6)],
        "bays":[(x,y,x+w,y+h) for y,h in [(71,22),(112,28),(145,22),(188,23)] for x,w in [(24,22),(87,21),(130,17),(168,17),(205,17),(242,18),(304,20)]],
        "arches":[(87,74,112,97),(129,74,151,97),(166,74,188,97),(203,74,225,97),(240,74,265,97)],
        "doors":[(157,183,199,230)],
        "awnings":[],
        "tiers":[(27,88,0,52,2),(263,322,0,52,2),(139,214,15,49,5)],
    },
    "MetropoleHotel": {
        "name":"metropole_hotel","rear":-66,"roof":69,"stone":(159,110,79),
        "bands":[(176,190,4),(222,228,2),(234,240,3)],
        "pillars":[(111,130,38,173,7),(222,241,37,175,7),(162,173,37,163,5),
                   (181,193,39,163,5),(94,102,90,176,4),(250,259,90,176,4)],
        "bays":[(x,y,x+w,y+h) for y,h in [(76,20),(109,16),(133,19),(158,18),(191,34)] for x,w in [(24,9),(50,10),(70,9),(86,8),(268,9),(289,10),(319,9)]],
        "arches":[(134,49,159,166),(164,49,189,166),(194,49,217,166)],
        "doors":[(127,197,229,234)],
        "awnings":[(121,177,231,199,13)],
        "tiers":[(133,217,0,47,4),(151,201,0,44,9),(170,184,0,47,12),(110,242,25,70,4)],
    },
    "FuzhouMansion": {
        "name":"fuzhou_mansion","rear":-68,"roof":65,"stone":(150,93,78),
        "bands":[(46,56,5),(96,110,6),(138,152,6),(180,190,5),(193,207,4),(244,256,3)],
        "pillars":[(55,65,44,196,6),(68,74,40,202,4),(103,123,54,190,9),
                   (232,247,54,192,9),(257,265,50,200,5),(282,295,53,204,5)],
        "bays":[(x,y,x+w,y+h) for y,h in [(73,25),(114,29),(155,26),(207,34)] for x,w in [(31,18),(77,24),(127,19),(146,18),(165,23),(190,16),(209,19),(247,23),(301,18)]],
        "arches":[],
        "doors":[(124,204,233,249)],
        "awnings":[(116,183,237,213,16)],
        "tiers":[(69,280,23,54,3),(118,235,9,56,9),(144,207,4,49,12),(169,185,0,63,17)],
        "bow":True,
    },
    "FuzhouBookArcade": {
        "name":"fuzhou_book_arcade","rear":-50,"roof":57,"stone":(151,91,74),
        "bands":[(50,68,4),(132,148,7),(226,240,4)],
        "pillars":[(5,16,40,236,7),(100,119,49,239,8),(264,279,49,239,8),(365,379,45,238,6)],
        "bays":[],
        "arches":[(24,76,47,127),(49,40,73,65),(49,78,74,128),(76,78,97,128),
                  (133,80,160,128),(179,79,207,128),(222,80,252,128),
                  (284,89,310,129),(308,49,335,75),(315,87,339,129),(341,87,364,129)],
        "doors":[(23,179,103,232),(131,177,260,232),(285,178,363,232)],
        "awnings":[(14,153,105,181,14),(123,152,263,181,16),(278,153,369,181,14)],
        "tiers":[(28,99,0,59,5),(149,244,20,64,4),(283,364,0,65,6)],
    },
}


def in_rect(x,y,box):
    x0,y0,x1,y1=box[:4]
    return x0<=x<x1 and y0<=y<y1


def in_arch(x,y,arch):
    if not in_rect(x,y,arch):
        return False
    x0,y0,x1,_=arch
    radius=(x1-x0)/2
    fx=(x+0.5-(x0+radius))/radius
    fy=(y+0.5-(y0+radius))/radius
    return fy>=0 or fx*fx+fy*fy<=1


def key(spec,x,y,px):
    if px[3]<128:
        return None
    z,part=0,0
    if y<spec["roof"]:
        part=4
    for y0,y1,depth in spec["bands"]:
        if y0<=y<y1:
            z,part=depth,1
    for x0,x1,y0,y1,depth in spec["pillars"]:
        if x0<=x<x1 and y0<=y<y1:
            z,part=depth,1
    for tiers in spec["tiers"]:
        if in_rect(x,y,tiers):
            z,part=tiers[4],4
    for index,awning in enumerate(spec["awnings"]):
        if in_rect(x,y,awning):
            z,part=-100-index,3
    for door in spec["doors"]:
        if in_rect(x,y,door) and part!=3:
            z,part=-8,3
    for x0,y0,x1,y1 in spec["bays"]:
        if part not in (3,4) and z<=4 and in_rect(x,y,(x0+1,y0+1,x1-1,y1-1)):
            z,part=-5,2
    for x0,y0,x1,y1 in spec["arches"]:
        if part not in (3,4) and in_arch(x,y,(x0+1,y0+1,x1-1,y1-1)):
            z,part=-6,2
    return (z,part)


def tonal(rgb,f):
    return tuple(min(255,max(0,round(v*f))) for v in rgb)


def return_tiles(spec,height):
    """Pixel return wall with real stone courses and dark framed side windows."""
    stone=spec["stone"]
    im=Image.new("RGB",(80,height),tonal(stone,.9))
    d=ImageDraw.Draw(im)
    for y in range(0,height,9):
        d.line((0,y,79,y),fill=tonal(stone,.72))
        d.line((0,y+1,79,y+1),fill=tonal(stone,1.12))
        for x in range(-24,80,20):
            x+=(y//9%2)*10
            d.line((x,y+1,x,y+8),fill=tonal(stone,.78))
            if (x*13+y*7)%11<4:
                d.line((x+2,y+6,x+15,y+6),fill=tonal(stone,.94))
    return im


def roof_tiles(spec):
    stone=spec["stone"]
    im=Image.new("RGB",(32,32),tonal(stone,.66))
    d=ImageDraw.Draw(im)
    for y in range(0,32,4):
        d.line((0,y,31,y),fill=tonal(stone,.54))
        d.line((0,y+1,31,y+1),fill=tonal(stone,.83))
        for x in range(-8,32,8):
            x+=((y//4)%2)*4
            d.line((x,y,x,y+3),fill=tonal(stone,.55))
    return im


class Meshes:
    def __init__(self,w,h,spec):
        self.spec=spec
        self.w=w
        self.h=h
        self.groups=defaultdict(list)

    def depth(self,x,y,offset):
        if offset<=-100:
            x0,y0,x1,y1,depth=self.spec["awnings"][-offset-100]
            pitch=max(0,min(1,(y-y0)/(y1-y0)))
            taper=math.sin(math.pi*max(0,min(1,(x-x0)/(x1-x0))))*.9
            offset=4+pitch*depth+taper
        if offset>=-10 and self.spec.get("bow"):
            delta=abs(x-177)/62
            offset+=10*max(0,1-delta*delta)
        return offset

    def quad(self,part,material,points,tex):
        volume=[(x,y,self.depth(x,y,z)) for x,y,z in points]
        self.groups[part,material].extend(((volume[i],tex[i]) for i in (0,1,2,0,2,3)))

    def columns(self,first,last):
        # Increase tessellation only where bends need it.
        count=math.ceil((last-first)/6) if self.spec.get("bow") and first<239 and last>115 else 1
        return zip([first+(last-first)*i/count for i in range(count)],
                   [first+(last-first)*i/count for i in range(1,count+1)])

    def front(self,begin,end,k):
        x0,y0=begin
        x1,y1=end
        z,part=k
        for a,b in self.columns(x0,x1):
            self.quad(part,0,[(a,y0,z),(a,y1,z),(b,y1,z),(b,y0,z)],
                      [(a/self.w,y0/self.h),(a/self.w,y1/self.h),(b/self.w,y1/self.h),(b/self.w,y0/self.h)])

    def side(self,axis,fixed,begin,end,base,outer,part,material):
        if axis==0:  # x constant
            pts=[(fixed,begin,base),(fixed,end,base),(fixed,end,outer),(fixed,begin,outer)]
            tex=[((self.depth(*q)+72)/80,q[1]/self.h) for q in pts]
            self.quad(part,material,pts,tex)
        else:        # y constant
            for a,b in self.columns(begin,end):
                pts=[(a,fixed,base),(b,fixed,base),(b,fixed,outer),(a,fixed,outer)]
                tex=[(q[0]/32,self.depth(*q)/32) for q in pts]
                self.quad(part,material,pts,tex)


def shell_mesh(spec,art):
    w,h=art.size
    pixels=art.load()
    surface=[[key(spec,x,y,pixels[x,y]) for x in range(w)] for y in range(h)]
    shell=Meshes(w,h,spec)
    # Merge adjacent cells in both axes. Each quad retains its exact UV area.
    live={}
    for y in range(h+1):
        next_live={}
        if y<h:
            x=0
            while x<w:
                q=surface[y][x]
                end=x+1
                while end<w and surface[y][end]==q:
                    end+=1
                if q is not None:
                    region=(x,end,q)
                    next_live[region]=live.get(region,y)
                x=end
        for (left,right,q), first in live.items():
            if (left,right,q) not in next_live:
                shell.front((left,first),(right,y),q)
        live=next_live
    # Close the silhouette and add solid reveals at each depth transition.
    for axis in [0,1]:
        nx,ny=(w,h) if axis==0 else (h,w)
        def sample(x,y):
            if x<0 or x>=nx:
                return None
            item=surface[y][x] if axis==0 else surface[x][y]
            return item[0] if item else None
        for i in range(nx+1):
            columns=[]
            for s in range(ny):
                a,b=sample(i-1,s),sample(i,s)
                if a==b:
                    columns.append(None)
                elif a is None or b is None:
                    y=s if axis==0 else i
                    back=spec["rear"] if y>spec["roof"] else max(spec["rear"],-8-y//2)
                    columns.append((back,b if a is None else a,5))
                else:
                    columns.append((min(a,b),max(a,b),6))
            start=0
            while start<ny:
                item=columns[start]
                end=start+1
                while end<ny and columns[end]==item:
                    end+=1
                if item is not None:
                    base,outer,part=item
                    shell.side(axis,i,start,end,base,outer,part,1+axis)
                start=end
    # A painted rear face and its door/window bays close the shell in 3D.
    for y in range(spec["roof"],h):
        row=[x for x in range(w) if surface[y][x]]
        if not row:
            continue
        a,b=min(row),max(row)+1
        z=spec["rear"]
        points=[(a,y,z),(a,y+1,z),(b,y+1,z),(b,y,z)]
        shell.quad(5,1,points,[(x/80,y/h) for x,y,_ in points])
    # Each rendered return has inset side-window outlines (3D trim,
    # dark glass, with source-atlas mullions) and sill depth.
    for direction in [-1,1]:
        for y in range(max(92,spec["roof"]+36),h-30,36):
            for pocket in [-24,-48] if spec["rear"]<-52 else [-23]:
                ys=range(y,y+23)
                edges=[(next((x for x in range(w) if surface[s][x]),0) if direction<0 else
                        next((x+1 for x in range(w-1,-1,-1) if surface[s][x]),w)) for s in ys]
                x=(min(edges) if direction<0 else max(edges))+.25*direction
                # Fold the reveal into the side, not onto the painted frontage.
                shell.side(0,x,y,y+23,pocket-6,pocket+5,1,3)
                shell.side(0,x+.65*direction,y+1,y+21,pocket-5,pocket+4,2,4)
                shell.side(0,x+1.0*direction,y+11,y+12,pocket-5,pocket+4,1,3)
                shell.side(0,x+1.0*direction,y+20,y+21,pocket-7,pocket+6,1,3)
    return shell


def png(im):
    output=BytesIO()
    im.save(output,format="PNG",optimize=True)
    return output.getvalue()


def encode_glb(spec,art,shell,path):
    data=bytearray()
    views=[]
    accessors=[]
    meshes=[]
    nodes=[{"name":spec["name"],"children":[]}]
    doc={"asset":{"version":"2.0","generator":"HSK Explore native Bund modeller"},
         "extensionsUsed":["KHR_materials_unlit"],"scene":0,"scenes":[{"nodes":[0]}],
         "nodes":nodes,"meshes":meshes,"accessors":accessors,"bufferViews":views,
         "textures":[{"source":i,"sampler":i} for i in range(3)],
         "samplers":[{"magFilter":9728,"minFilter":9728,"wrapS":wrap,"wrapT":wrap} for wrap in (33071,10497,10497)],
         "materials":[],"images":[]}
    def view(blob,target=None):
        data.extend(b"\0"*((-len(data))%4))
        desc={"buffer":0,"byteOffset":len(data),"byteLength":len(blob)}
        if target:
            desc["target"]=target
        data.extend(blob)
        views.append(desc)
        return len(views)-1
    def acc(values,kind,require_bounds):
        size={"VEC3":3,"VEC2":2}[kind]
        blob=array("f",values)
        item={"bufferView":view(blob.tobytes(),34962),"componentType":5126,
              "count":len(blob)//size,"type":kind}
        if require_bounds:
            item["min"]=[min(blob[c::size]) for c in range(size)]
            item["max"]=[max(blob[c::size]) for c in range(size)]
        accessors.append(item)
        return len(accessors)-1
    for mat,(name,tex,colour) in enumerate([
        ("Original stone, glazing and lamps",0,None),("Stone courses",1,None),
        ("Slate / cornice underside",2,None),("Sandstone reveal frame",None,tonal(spec["stone"],1.28)),
        ("Deep side glass",None,(43,64,70))]):
        pbr={"metallicFactor":0,"roughnessFactor":1}
        if tex is not None:
            pbr["baseColorTexture"]={"index":tex}
        if colour is not None:
            pbr["baseColorFactor"]=[(v/255+0.055)**2.4/1.055**2.4 for v in colour]+[1]
        doc["materials"].append({"name":name,"doubleSided":True,"pbrMetallicRoughness":pbr,
                                  "extensions":{"KHR_materials_unlit":{}}})
    for im in (art.convert("RGB"),return_tiles(spec,art.height),roof_tiles(spec)):
        doc["images"].append({"bufferView":view(png(im)),"mimeType":"image/png"})
    for part in range(len(PARTS)):
        prim=[]
        for (p,m),items in sorted(shell.groups.items()):
            if p!=part:
                continue
            values=[v for (x,y,z),_ in items for v in (x/SCALE,(art.height-y)/SCALE,z/SCALE)]
            uv=[v for _,t in items for v in t]
            prim.append({"material":m,"attributes":{"POSITION":acc(values,"VEC3",True),"TEXCOORD_0":acc(uv,"VEC2",False)}})
        if prim:
            meshes.append({"name":PARTS[part],"primitives":prim})
            nodes[0]["children"].append(len(nodes))
            nodes.append({"name":PARTS[part],"mesh":len(meshes)-1})
    doc["buffers"]=[{"byteLength":len(data)}]
    packed=json.dumps(doc,separators=(",",":")).encode()
    packed+=b" "*((-len(packed))%4)
    data.extend(b"\0"*((-len(data))%4))
    with path.open("xb") as f:
        f.write(struct.pack("<4sII",b"glTF",2,28+len(packed)+len(data)))
        f.write(struct.pack("<I4s",len(packed),b"JSON"))
        f.write(packed)
        f.write(struct.pack("<I4s",len(data),b"BIN\0"))
        f.write(data)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("output",type=Path)
    out=p.parse_args().output
    if out.exists() and any(out.iterdir()):
        p.error("output directory must be empty")
    out.mkdir(parents=True,exist_ok=True)
    for stem,spec in SPEC.items():
        art=Image.open(ART/f"{stem}.png").convert("RGBA")
        shell=shell_mesh(spec,art)
        encode_glb(spec,art,shell,out/(spec["name"]+".glb"))
        print(stem,sum(len(points)//3 for points in shell.groups.values()),"triangles")


if __name__=="__main__":
    main()
