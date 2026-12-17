"""Build an editable tree in the existing Pingjiang painted-mesh palette."""
import math, sys
from pathlib import Path
from random import Random
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_pingjiang_models import Part, palette, bpy

out = Path(sys.argv[sys.argv.index("--")+1]).resolve()
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(518)
trunk, branches, canopy, fringe = [Part(n) for n in ("Rooted trunk", "Boughs", "Willow crown", "Trailing sprays")]

def bend(part, points, widths, tone, edges=8):
    start = len(part.points)
    for (x,y,z),r in zip(points,widths):
        for i in range(edges):
            a = i*math.tau/edges
            part.points.append((x+math.sin(a)*r,y,z+math.cos(a)*r))
    for j in range(len(points)-1):
        for i in range(edges):
            a=start+j*edges+i; b=start+j*edges+(i+1)%edges
            part.face([a,b,b+edges,a+edges],tone, .76+.30*max(0,math.cos(i*math.tau/edges-.7)))
    top=start+(len(points)-1)*edges
    part.face(list(range(top,top+edges)),tone,1.08)

bend(trunk, [(0,0,0),(-2,11,0),(-5,28,-1),(0,54,-2),(7,81,-3)], [8,6,5,4,1], "665445")
for i, (x,y,z) in enumerate([(-30,87,-12),(-23,116,5),(5,131,-14),(28,108,-11),(37,88,12),(-21,94,18),(17,115,16)]):
    start_y=43+i%3*9
    bend(branches,[(0,start_y,0),(x*.43,start_y+25,z*.5),(x,y,z)],[3.5,2.4,.85], ("715a43","624e3d")[i%2])
    for s in range(12):
        a = s*math.tau/12 + rng.uniform(-.21,.21)
        px=x+math.cos(a)*rng.uniform(5,18); pz=z+math.sin(a)*rng.uniform(6,16)
        py=y+rng.uniform(-10,7)
        main=("405d48","526e4c","668357","345547","77915d")[(s+i)%5]
        # Overlapping tapered clusters leave deep pockets between boughs.
        canopy.lathe(px,pz,[(py-6,1),(py-4,3.3),(py,5.6),(py+3,5.0),(py+7,3.2),(py+8,1)],main,7)
        droop=rng.uniform(24,54)
        fringe.lathe(px+math.cos(a)*4,pz+math.sin(a)*3,[(py-droop,0.5),(py-droop+6,1.45),(py-13,2.35),(py-3,1.8)],main,5)
        if s%2==0:
            fringe.lathe(px+math.cos(a)*7,pz+math.sin(a)*6,[(py-droop*.7,0.7),(py-droop*.7+3,1.55),(py-5,1.7),(py-2,.7)],"82945d",5)
parts=[trunk,branches,canopy,fringe]
mat,uv=palette("willow",parts)
for part in parts: part.finish(mat,uv)
bpy.ops.export_scene.gltf(filepath=str(out/"willow.glb"),use_selection=True,
    export_animations=False,export_normals=False,export_vertex_color="NONE",export_texcoords=True)
