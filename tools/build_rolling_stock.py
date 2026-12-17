"""Build original low-poly train components. Blender: -b --factory-startup -P this.py -- NEW_DIR."""
import math
from pathlib import Path
import sys
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_pingjiang_models import Part, palette

# Part's training-art paint system takes pixels; here model inputs are metres.
P = 24
def block(part, a,b,y,Y,z,Z, tint):
    part.block(a*P,b*P,y*P,Y*P,z*P,Z*P,tint)

def panel(part, points, low, high, tint):
    part.prism([(a*P,b*P) for a,b in points],low*P,high*P,tint)

def bevel(part,x,y,w,h,side,col,cut=.08):
    a,b=x-w/2,x+w/2
    c,d=y-h/2,y+h/2
    panel(part, [(a+cut,c),(b-cut,c),(b,c+cut),(b,d-cut),(b-cut,d),(a+cut,d),(a,d-cut),(a,c+cut)],
          min(side,side+.015),max(side,side+.015),col)

# Vertical cross-section, clockwise as seen along +X. Sections towards the
# nose narrow and lower independently. The thin ribbon has its own paint.
RIM = ((-.74,0),(-.94,.10),(-1,.25),(-1,.37),(-1,.43),(-1,.74),(-.93,.88),(-.64,.99),
       (-.32,1),(.32,1),(.64,.99),(.93,.88),(1,.74),(1,.43),(1,.37),(1,.25),(.94,.10),(.74,0))

def loft(part, sections, swatches, fleet, cab):
    ids=[]
    for x, bottom, top, half in sections:
        start=len(part.points)
        part.points.extend((x*P,(bottom+(top-bottom)*t)*P,z*half*P) for z,t in RIM)
        ids.append(start)
    color=swatches[0]
    part.face(list(range(ids[0]+len(RIM)-1,ids[0]-1,-1)),color,.77)
    part.face(list(range(ids[-1],ids[-1]+len(RIM))),color,.82)
    for i,(a,b) in enumerate(zip(ids,ids[1:])):
        for j in range(len(RIM)):
            k=(j+1)%len(RIM)
            t=(RIM[j][1]+RIM[k][1])/2
            tint=swatches[1] if .38<t<=.41 else swatches[2] if t<.1 else color
            # Keep deliberate highlight and underside values at game resolution.
            shade = .85 if j <= 5 else 1.05 if 6<=j<=10 else .96 if j<15 else .76
            if .1<t<.32 and fleet=="transrapid":
                tint = "427387" if t<.18 else "719bab"
            if .53<t<.69 and fleet=="metro_02a01":
                tint = "8caa83"
            if 0.39<t<.44 and fleet=="cr400af":
                tint="b52c3b"
            if cab and fleet!="metro_02a01":
                if t>=.81 and 2<=i<5:
                    tint=("263944","3d5765","4e6878")[min(2,i-2)]
                if .36<t<.63 and fleet=="cr400af" and i<3:
                    tint = "bd343e"
                if i<2 and .40<t<.80 and fleet=="transrapid":
                    tint = "d5dfdd"
            if tint!=color: shade=min(shade,1)
            part.face([a+j,a+k,b+k,b+j],tint,shade)

FLEETS={
    # car wheel-height/section, colours, head stations from front to full body.
    "transrapid": (24.8,3.7,1.85, .40, ("e6e9e6","1685a9","456779"),
        ((0,.76,1.47,.33),(1,.63,1.66,1.15),(2.8,.48,2.12,1.58),(4.4,.43,2.79,1.75),
         (6.4,.40,3.5,1.83),(8.8,.40,3.7,1.85))),
    "cr400af": (25,3.96,1.68, .79, ("e4e4da","b3273b","696e71"),
        ((0,.78,1.32,.64),(1.3,.79,1.61,1.13),(3.05,.79,1.97,1.39),(5.2,.79,2.46,1.53),
         (8,.79,3.18,1.62),(10.8,.79,3.86,1.68),(12,.79,3.96,1.68))),
    "metro_02a01": (23.6,3.79,1.49, .72, ("c4cbd1","95bc56","576170"),
        ((0,.72,3.36,1.28),(.36,.72,3.67,1.42),(.92,.72,3.79,1.49),(1.5,.72,3.79,1.49))),
}

def front_visor(part, head, fleet):
    if fleet=="metro_02a01":
        # Twin rectangular cab panes, signature dark face and bright green skirt.
        for z in (-.91,.9):
            block(part,-.035,.055,1.30,2.02,z-.27,z+.27,"6a9d43")
            block(part,-.06,.03,1.91,2.95,z-.42,z+.42,"263941")
            block(part,-.069,-.055,2.08,2.82,z-.31,z+.31,"526d78")
            block(part,-.081,-.065,1.65,1.77,z-.21,z+.25,"e2ece8")
        block(part,-.05,.07,1.0,1.2,-.40,.40,"1e303b")
        block(part,-.065,-.055,2.97,3.14,-.35,.35,"e39b54")
        return
    for s in (-1,1):
        z=s*head[1][3]
        bevel(part,1.3,head[1][1]+.46,.66,.135,z*1.013,"ecf1db",.035)
        bevel(part,2.25,head[1][1]+.52,1.15,.076,z*1.33, "da5460" if fleet=="cr400af" else "eeb962", .018)


def vehicle(fleet, cab, boarding=False):
    L,H,W,B,colors,head=FLEETS[fleet]
    shell=Part("01 Profiled car body and livery")
    trim=Part("02 Recessed glazed windows and equipment")
    doors=Part("03 Boarding doors")
    tiny=Part("04 Lamps grilles and running gear")
    if cab:
        sections=list(head)+[(L-.22,B,H,W),(L-.10,B+.11,H-.13,W-.1)]
    else:
        sections=[(.10,B+.1,H-.14,W-.1),(.22,B,H,W),(L-.22,B,H,W),(L-.10,B+.1,H-.14,W-.1)]
    loft(shell,sections,colors,fleet,cab)
    if cab: front_visor(trim,head,fleet)
    # Silver roof hardware is painted separately from the aluminium shell.
    for x in (() if fleet=="transrapid" else (L*.47,L*.73)):
        block(tiny,x-1.08,x+1.08,H-.04,H+.16,-.68,.68,"717e87")
        for j in range(8):
            a=x-.87+j*.23
            block(tiny,a,a+.09,H+.16,H+.165,-.54,.54,"485761")
    maglev=fleet=="transrapid"
    metro=fleet=="metro_02a01"
    door_x=[5.1,10.7,16.3,21.4] if metro else [21.0] if maglev else [2.6,21.1]
    if cab:
        door_x=[x for x in door_x if x>head[-1][0]+.8]
    for side in (-1,1):
        z=side*(W+.023)
        # Near and far glazing, each with a stepped inset and a shallow highlight.
        for x in range(2,24,2):
            if cab and x<head[-1][0]+1 or any(abs(x-d)<1.37 for d in door_x):
                continue
            h=1.06 if maglev else .89
            w=1.64 if not metro else 1.44
            bevel(trim,x,2.47,w+.10,h+.09,z,"273741")
            bevel(trim,x,2.48,w-.05,h-.07,z+side*.022,"507085")
            bevel(trim,x,2.72,w-.25,.12,z+side*.04,"7a939e",.035)
            bevel(trim,x-.44,2.27,.30,.24,z+side*.04,"3f5c6c",.033)
        for x in door_x:
            width=1.38 if metro else 2.12 if maglev else 1.24
            bevel(doors,x,1.98,width+.18,2.14,z,"394a59")
            bevel(doors,x,1.98,width,1.99,z+side*.027,colors[0])
            if boarding and x==door_x[-1] and side==1:
                # A paused train is boardable here. This is an open vestibule,
                # not an extra collision or an invented passenger interaction.
                bevel(doors,x,1.98,width-.20,1.88,z+side*.066,"303947")
                bevel(doors,x,2.62,width-.52,.43,z+side*.075,"596a72")
                bevel(doors,x,1.09,width-.13,.12,z+side*.090,"d2b860",.024)
                bevel(doors,x-.4,1.94,.08,1.34,z+side*.091,"9ca589",.025)
                continue
            bevel(doors,x,2.42,width-.29,.88,z+side*.055,"263941")
            bevel(doors,x,2.43,width-.43,.74,z+side*.080,"597481")
            bevel(doors,x,1.57,width-.07,.17,z+side*.080,colors[1],.025)
            bevel(doors,x+.38,1.83,.10,.15,z+side*.088,"597871",.025)
            if metro:
                bevel(doors,x,1.96,.044,2.0,z+side*.10,"364854",.008)
        if maglev:
            # The guideway is embraced by a skirt: no bogie or wheel meshes.
            block(tiny,head[-1][0] if cab else .1,L-.1,.19,.48,min(z,z+side*.015),max(z,z+side*.015),"366274")
            block(tiny,head[-1][0] if cab else .1,L-.1,.52,.60,min(z,z+side*.018),max(z,z+side*.018),"db9452")
        else:
            for x in (head[-1][0]-.7 if cab else 3.1,L-3.2):
                block(tiny,x-.9,x+.9,.22,.74,-W*.91,W*.91,"3f464c")
                for X in (x-.57,x+.57):
                    z0,z1=sorted((z*.70,z*.92))
                    circle=[(X+.34*math.cos(i*math.tau/10),.38+.34*math.sin(i*math.tau/10)) for i in range(10)]
                    panel(tiny,circle,z0,z1,"29313a")
    # Recessed accordion connection separates adjacent hull silhouettes.
    if not cab:
        block(tiny,-.018,.28,1.1,H-.19,-W*.86,W*.86,"424955")
    block(tiny,L-.28,L+.018,1.1,H-.19,-W*.86,W*.86,"424955")
    if fleet=="cr400af" and not cab:
        block(tiny,L*.7-1.8,L*.7+1.8,H-.04,H+.09,-.36,.36,"54636a")
        for x in (L*.7-1.1,L*.7+.9):
            block(tiny,x-.12,x+.12,H+.09,H+.23,-.22,.22,"8a5850")
        block(tiny,L*.7-.8,L*.7+.8,H+.21,H+.31,-.12,.13,"414750")
    return shell,trim,doors,tiny


def main(output):
    output.mkdir(parents=True,exist_ok=True)
    for fleet in ("cr400af", "metro_02a01"):  # Transrapid: build_transrapid.py
        modes=[(True,False),(False,False)]
        if fleet in ("cr400af","transrapid"):
            modes.append((False,True))
        for cab,boarding in modes:
            name=fleet+("_cab" if cab else "_boarding" if boarding else "_coach")
            if (output/(name+".glb")).exists():
                raise FileExistsError("Choose a new export folder to preserve existing models.")
            bpy.ops.wm.read_factory_settings(use_empty=True)
            parts=vehicle(fleet,cab,boarding)
            paint, uv=palette(name,parts)
            for part in parts:
                part.finish(paint,uv)
            bpy.ops.export_scene.gltf(filepath=str(output/(name+".glb")),use_selection=True,
                 export_animations=False,export_normals=False,export_vertex_color="NONE",
                 export_texcoords=True,export_image_format="AUTO")


if __name__=="__main__":
    if not bpy.app.background or "--" not in sys.argv:
        raise SystemExit("Use Blender background mode with -- OUTPUT_DIRECTORY")
    main(Path(sys.argv[sys.argv.index("--")+1]).resolve())
