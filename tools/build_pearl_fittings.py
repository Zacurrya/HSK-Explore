"""Blender sources for the Pearl hall and observation gallery.
blender -b --factory-startup --python tools/build_pearl_fittings.py -- --write
Add --blends DIRECTORY to keep editable .blend files. No external assets.
"""
import argparse
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_shanghai_models import (bpy, Part, PALETTE, ROOT, clear, profile, cos,
                                   sin, angles, PI)

PALETTE.update(mahogany='944b42', veneer='cf7951', brass='d5a14e',
               teal='33718b', rim='ffde95', marble='ecdfce', satin='8598b4')


def faceted_lintel(p, x, y, z, n):
    p.box('wine', x, y, z, 16*n, 3, 16)
    for i in range(n):
        a = x-n*8+i*16
        profile(p, 'rose' if i%2 else 'ruby',
                [(a,z+15),(a+8,z+1),(a+16,z+15)],y-2,1)
        p.beam('brass',(a,y-3,z+16),(a+8,y-3,z),.58,5)
        p.beam('rim',(a+8,y-3,z),(a+16,y-3,z+16),.59,5)


def lift():
    p=Part("Lift_portal")
    p.box('navy',0,12,0,96,19,127)
    p.box('ink',0,2,6,80,5,99)
    p.box('steel',0,1,0,92,15,5)
    p.box('cloud',0,-5,3,84,3,2)
    p.box('brass',0,-2,98,94,4,2)
    for s in (-1,1):
        p.box('satin',s*19,1,5,36,4,92)
        p.box('silver',s*18,-1,5,32,1,92)
        p.box('steel',s*31,-1,5,8,1,92)
        for i,w in ((9,3),(25,1.5)):
            p.box('cloud',s*i,-1.7,5,w,1,92)
        for z in (28,62,66):
            p.beam('satin',(s*2,-2.35,z),(s*35,-2.35,z+12),.68,4)
        p.column('steel',s*43,0,2,5,98,10)
        p.box('rim',s*38,-2,3,1.5,3,95)
    p.box('navy',43,-6,43,8,3,18)
    p.box('reflection',43,-8,54,4,1,4)
    p.box('flare',43,-8,46,4,1,4)
    p.box('ink',0,0,102,34,6,9)
    for x in (-9,-3,3):
        p.box('lamp',x,-4,104,3,1,5)
    p.box('brass',0,-2,111,96,5,2)
    faceted_lintel(p,0,-3,113,6)
    p.box('rim',0,0,129,98,17,2)
    p.box('navy',0,1,131,98,18,2)
    p.build()


def box_office():
    p=Part("Three_service_bays")
    p.box('ink',0,55,0,248,10,146)
    p.box('navy',0,27,1,250,47,37)
    p.box('brass',0,4,5,252,4,3)
    p.box('teal',0,3,9,248,3,27)
    for x in range(-120,123,7):
        p.box('navy',x,1,8,3,4,28)
    p.box('brass',0,24,36,256,49,3)
    p.box('marble',0,24,39,256,51,4)
    for x in (-81,0,81):
        p.box('pane',x,47,48,75,4,64)
        p.box('glass',x,44,107,72,3,3)
        p.box('lamp',x,33,110,62,6,2)
        p.box('ink',x-17,43,74,31,4,29)
        for z in (79,85,91,97):
            p.box('cloud',x-19,40,z,18,2,1.6)
            p.box('honey',x-6,40,z,4,2,1.6)
        p.box('navy',x+14,16,43,19,9,2)
        p.box('ink',x+14,16,45,5,5,9)
        p.box('ink',x+14,16,52,28,5,20)
        p.box('glass',x+14,13,54,24,1.5,16)
        for z in (57,61,65): p.box('reflection',x+12,12,z,15,1,1.4)
        p.box('steel',x-16,11,43,18,13,7)
        p.box('snow',x-16,12,50,16,9,2)
        p.box('ink',x-16,4,47,12,2,1.6)
    for x in (-123,-41,41,123):
        p.column('steel',x,20,41,3,85,8)
    p.box('navy',0,25,113,256,48,15)
    for i,x in enumerate((-81,0,81)):
        for j in range(i+1):p.box('lamp',x-i*2+j*5,0,117,3,4,7)
    faceted_lintel(p,0,0,129,16)
    p.box('brass',0,25,145,256,56,3)
    p.box('rim',0,0,127,256,6,2)
    p.box('navy',0,21,148,256,48,2)
    p.box('navy',0,-5,125,78,3,20)
    p.build()


def display():
    p=Part("Museum_plinth")
    for h,r,material in [(0,73,'navy'),(6,76,'brass'),(9,76,'navy'),
                          (15,77,'rim'),(17,76,'teal'),(19,70,'glass')]:
        p.column(material,0,0,h,r,2 if h in (15,17,19) else 7,32)
    for angle in angles(32):
        p.column('steel',72*cos(angle),72*sin(angle),0,1.2,14,6)
    p.box('brass',0,-75,6,40,6,11)
    p.box('ink',0,-78,7,37,2,9)
    p.build()


def customs():
    p=Part("Puxi_silhouette")
    for x in (-42,0,42):
        p.box('veneer',x,0,0,34,29,27)
        p.box('brass',x,0,26,37,32,3)
        p.box('rim',x,0,29,35,26,2)
        for i in range(-2,3):
            p.column('marble',x+6*i,-15,2,1.4,23,8)
            for z in (7,15,21): p.box('navy',x+6*i+3,-14,z,2,3,4)
        if x!=0:
            p.orb('green',x,0,31,12,16,8,.82)
        else:
            p.box('marble',0,0,30,20,20,28)
            p.box('brass',0,0,56,22,22,3)
            p.beam('ink',(0,-10,46),(0,-12,46),8,16)
            p.beam('rim',(0,-12,46),(0,-13,46),6.8,16)
            p.beam('navy',(0,-14,46),(0,-14,51),.71)
            p.beam('navy',(0,-14,46),(4,-14,44),.71)
            p.column('teal',0,0,59,16,12,4,.4)
    p.build()


def seat():
    p=Part("Slatted_bench")
    for x in (-35,35):
        for y in (-7,7):
            p.box('ink',x,y,0,5,5,11)
        p.box('navy',x,8,0,4,4,26)
        p.box('navy',x,0,12,4,23,3)
    for y in (-7,0,7):
        p.box('veneer',0,y,11,90,6,3)
        p.box('brass',0,y-2.8,13,90,.9,1)
    for z in (17,23):
        p.box('mahogany',0,8,z,90,4,5.5)
        p.box('veneer',0,7,z+3,90,4,2)
    p.build()


def kiosk():
    p=Part("Ticket_terminal")
    p.box('navy',0,0,0,52,22,5)
    p.box('steel',0,0,5,40,16,74)
    p.box('navy',0,-8,4,34,4,27)
    p.box('brass',0,-8,31,41,5,3)
    p.box('ink',0,-10,21,22,3,6)
    p.box('reflection',0,-12,23,18,2,2)
    p.box('navy',0,-8,36,36,5,40)
    p.box('rose',0,-11,66,30,2,6)
    for z in (42,50,58):
        p.box('silver',-5,-11,z,20,2,2)
        p.box('honey',12,-11,z,5,2,3)
    p.build()


def planter():
    p=Part("Palm")
    p.column('navy',0,0,0,10,13,8,13)
    p.column('brass',0,0,12,13.5,2,8)
    p.column('mahogany',0,0,14,12,1,8)
    for i,t in enumerate(angles(9)):
        tip=(11*cos(t),11*sin(t),21+(i%3)*3)
        p.beam('green',(0,0,13),tip,1.2,5)
        p.orb(('fir','mint','green')[i%3],*tip,5.7,6,4,1.18)
    p.orb('lime',0,1,26,7,7,5)
    p.build()


def stanchion():
    p=Part("Queue_post")
    p.column('ink',0,0,0,8,2,12)
    p.column('brass',0,0,2,7,2,12,3)
    p.column('brass',0,0,3,2,24,8)
    p.column('navy',0,0,23,3,3,8)
    p.orb('honey',0,0,30,4,10,6)
    p.build()


def build():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write',action='store_true')
    parser.add_argument('--blends',type=Path)
    args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    if not args.write and not args.blends:
        parser.print_help()
        return
    for name,make in [('lift',lift),('counter',box_office),('kiosk',kiosk),('plinth',display),
                      ('bund_model',customs),('bench',seat),('planter',planter),('post',stanchion)]:
        clear()
        make()
        filename='pearl_'+name
        if args.write:
            bpy.ops.export_scene.gltf(filepath=str(ROOT/'props/shanghai'/(filename+'.glb')),
                                      export_format='GLB',export_animations=False,export_yup=True)
        if args.blends:
            args.blends.mkdir(parents=True,exist_ok=True)
            bpy.ops.wm.save_as_mainfile(filepath=str(args.blends/(filename+'.blend')))


if __name__=='__main__':
    build()
