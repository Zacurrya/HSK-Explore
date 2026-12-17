"""Offline art source. From the project root, run:
blender -b --factory-startup --python tools/build_shanghai_models.py -- --write
Optional: --blends /path/to/local/sources to retain the editable Blender projects.
No external models, textures, plug-ins or network requests. Metres, Z up, nose +X.
"""
import argparse
import math
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector

PI = math.pi
TAU = 2 * PI
sin, cos = math.sin, math.cos
ROOT = Path(__file__).resolve().parents[1] / "assets/art"
# A limited palette carries the chapter's blue shadows, gold light and enamel reds.
PALETTE = dict(
    ink='17243e', navy='223958', blue='354ea4', cobalt='2459ac', sea='23768c',
    steel='526b83', silver='96adbf', cloud='cfdbed', snow='fff4e6',
    gold='f69e26', honey='ffd46c', lamp='fff3be', red='d03c49', flare='ff6248',
    wine='753450', ruby='ad345d', rose='ea5780', pink='ff97a6', violet='57498b',
    pane='2e546e', glass='5696b0', reflection='a2e0ee',
    mint='6baa78', fir='286666', green='438875', lime='b1cb79',
    far='9aaed1', lilac='c4bfd8', haze='90a3c2', peach='ffce99', dusk='748db4',
    midnight='141835', asphalt='292f50', ocean='1b3370', apricot='fc935e',
)
MATS = {}


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()


def material(key):
    if key not in MATS:
        hexcol = PALETTE[key]
        rgb = tuple((int(hexcol[n:n+2], 16) / 255) ** 2.2 for n in (0, 2, 4))
        mat = bpy.data.materials.new(key)
        mat.diffuse_color = (*rgb, 1)
        mat.use_nodes = True
        shader = mat.node_tree.nodes['Principled BSDF']
        shader.inputs['Base Color'].default_value = (*rgb, 1)
        shader.inputs['Roughness'].default_value = .8
        if key in ('lamp', 'flare'):
            shader.inputs['Emission Color'].default_value = (*rgb, 1)
            shader.inputs['Emission Strength'].default_value = .65
        MATS[key] = mat
    return MATS[key]


class Part:
    """Batch all same-colour faces within one editable part into one glTF surface."""

    def __init__(self, name):
        self.name = name
        self.verts, self.faces, self.colors = [], [], []

    def loft(self, color, rings, caps=True):
        # Points in each ring run anti-clockwise as viewed towards its predecessor.
        n = len(rings[0])
        start = len(self.verts)
        for ring in rings:
            self.verts.extend(ring)
        for i in range(len(rings)-1):
            for j in range(n):
                a = start + i*n + j
                b = start + i*n + (j+1) % n
                self.faces.append((a, b, b+n, a+n))
                self.colors.append(color if isinstance(color, str) else color(i, j))
        if caps:
            end = start + (len(rings)-1)*n
            self.faces += [tuple(reversed(range(start, start+n))), tuple(range(end, end+n))]
            self.colors += [color, color] if isinstance(color, str) else [color(0, 0), color(len(rings)-2, 0)]

    def slab(self, color, poly, z, height):
        self.loft(color, [[(x, y, h) for x, y in poly] for h in (z, z+height)])

    def box(self, color, x, y, z, w, d, h):
        self.slab(color, rect(x, y, w, d), z, h)

    def column(self, color, x, y, z, radius, height, n=12, top=None):
        self.loft(color, [ring(x, y, h, r, n) for h, r in [(z, radius), (z+height, radius if top is None else top)]])

    def beam(self, color, a, b, r, n=8):
        axis = (Vector(b)-Vector(a)).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        self.loft(color, [[Vector(p) + r*(cos(t)*u + sin(t)*v) for t in angles(n)] for p in [a, b]])

    def orb(self, color, x, y, z, r, n=12, m=7, scale=1):
        self.loft(color, [ring(x, y, z+r*scale*sin(t), r*cos(t), n)
                          for t in [PI*(i/m-.5)*.96 for i in range(m+1)]])

    def build(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)
        slots = list(dict.fromkeys(self.colors))
        for key in slots:
            mesh.materials.append(material(key))
        for face, key in zip(mesh.polygons, self.colors):
            face.material_index = slots.index(key)
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def angles(n):
    return [TAU*i/n for i in range(n)]


def ring(x, y, z, radius, n):
    return [(x + radius*cos(t), y + radius*sin(t), z) for t in angles(n)]


def rect(x, y, w, d):
    return [(x+i*w/2, y+j*d/2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


def profile(part, color, points, y, width):
    """Extrude a counter-clockwise X/Z side profile towards the camera."""
    part.loft(color, [[(x, y+d, z) for x, z in points] for d in (width/2, -width/2)])


def passenger_jet():
    # A single-aisle twinjet with the cobalt fin and gold sweep of river_jet.png.
    p = Part("Airframe")
    stations = [(-18.8,.10,1.02), (-17.6,.58,.88), (-15.0,1.13,.60),
                (-11,1.87,.1), (-8,1.96,0), (11.4,1.96,0), (13.4,1.88,-.04),
                (14.7,1.67,-.18), (16.1,1.24,-.45), (17.4,.89,-.58),
                (18.3,.51,-.64), (18.65,.18,-.68)]
    p.loft(lambda i,j: 'navy' if 12 <= j <= 17 else 'silver' if j in (11,18) else 'cloud',
           [[(x,r*cos(t),h+r*sin(t)) for t in angles(20)] for x,r,h in stations])
    for side in (-1, 1):
        for k in range(30):
            x = -9.54 + k*.755
            if k in (13, 14):
                continue
            y = 1.95 if -8 <= x <= 11.4 else 1.90
            p.box('navy', x, side*y, -.02, .43, .09, .52)
            p.box('lamp', x, side*(y+.045), .056, .26, .08, .34)
        for x,y in [(-10.5,1.88), (.12,1.95), (1.02,1.95), (13.03,1.88)]:
            p.box('steel', x, side*y, -.82, .69, .08, 1.78)
            p.box('cloud', x, side*(y+.04), -.75, .58, .08, 1.63)
            p.box('navy', x, side*(y+.085), .18, .28, .06, .33)
        # Slanted cockpit quarterlights wrap around the tapered nose.
        for a,b in [((13.9,1.78,.14),(14.98,1.64,.14)), ((15.10,1.61,.14),(15.9,1.17,.13)),
                    ((15.99,1.10,.13),(16.35,.025,.11))]:
            coords = [(a[0],a[1]*side,a[2]),(b[0],b[1]*side,b[2]),
                      (b[0]-.67,(b[1]*.9)*side,b[2]+.65),(a[0]-.18,(a[1]*.9)*side,a[2]+.65)]
            p.loft('ink', [[(x,y+side*d,z) for x,y,z in coords] for d in (.10,-.19)])
    p.build()

    p = Part("Fin_and_wings")
    profile(p, 'blue', [(-17.8,1.1),(-10,1.36),(-12,2.1),(-16.5,8.35),(-18.6,8.35)], 0, .3)
    profile(p, 'gold', [(-18.33,6.2),(-13.38,3.7),(-14.1,4.92),(-18.39,6.85)], 0, .34)
    for s in (-1,1):
        def wing(color, sections):
            rings = [[(x,y*s,h+d) for x,d in ((front,0), (front-.5,.6*t), (rear,t*.2), (rear,-.3*t), (front-.6,-.45*t))]
                     for y,front,rear,h,t in sections]
            p.loft(color, rings[::-1] if s==1 else rings)
        wing('silver', [(1,4.4,-6.45,-1,1.2),(5,2.5,-5.3,-.83,.92),(16.9,-4.2,-5.65,.43,.27)])
        wing('cobalt', [(16.9,-4.2,-5.65,.43,.27),(17.35,-5.38,-6.10,2.8,.17)])
        wing('silver', [(.1,-11.78,-16.25,.7,.58),(6.12,-15.75,-17.3,1.5,.21)])
        p.beam('cloud', (4,1.6*s,-1),(-4.2,16.84*s,.43),.115)
        p.orb('flare' if s<0 else 'lamp',-4.12,16.92*s,.55,.18,8,4)
        profile(p,'navy',[(.8,-2.32),(4.7,-2.34),(3.34,-.69),(-.6,-.66)],5.92*s,.38)
        # Recessed intake, polished leading lip and tapered exhaust.
        y = s*5.92
        def engine(color, stations):
            p.loft(color,[[(x,y+r*cos(t),-2.65+r*sin(t)) for t in angles(16)] for x,r in stations])
        engine('steel',[(-.32,.56),(.38,.88),(1.24,.96)])
        engine('blue',[(.91,1.00),(2.13,1.37),(4.78,1.41),(5.56,1.33)])
        engine('gold',[(4.79,1.42),(5.18,1.40)])
        engine('cloud',[(5.39,1.39),(5.69,1.31)])
        engine('ink',[(5.70,1.13),(5.72,1.13)])
        engine('silver',[(5.74,.29),(5.96,.07)])
        for t in angles(10):
            p.beam('steel',(5.74,y+.34*cos(t),-2.65+.34*sin(t)),
                   (5.74,y+cos(t+.34),-2.65+sin(t+.34)),.065,4)
    p.build()
    p = Part("Undercarriage")
    for x,y,r in [(13,0,.42),(-1.8,-3.45,.64),(-1.8,3.45,.64)]:
        p.beam('silver',(x,y,-1.15),(x,y,-5+r),.16)
        p.beam('steel',(x+1.2,y,-1.32),(x,y,-4.1+r),.1)
        for s in (-1,1):
            p.beam('ink',(x,y+s*.12,-5+r),(x,y+s*.57,-5+r),r,12)
            p.beam('silver',(x,y+s*.58,-5+r),(x,y+s*.6,-5+r),r*.43,10)
    p.build()


def runway():
    p = Part("Pudong")
    rng = random.Random(1708)
    p.box('midnight', 0, -190, -2.16, 600, 860, 2)
    p.box('asphalt', 0, 0, -.15, 600, 63, .15)
    for y in range(-307,-64,17):
        p.box('asphalt',0,y,-.14,600,14,.05)
    for y in (-31,31):
        p.box('silver', 0,y,.02,600,2.35,.04)
    for x in range(-288,290,16):
        for y in (-36,36,63,-74):
            p.box('lamp' if abs(y)==36 else 'reflection', x, y, .04, 1.2, 1.25, .41)
        p.box('cloud', x,0,.03,10,2.95,.04)
        for y in (-22,22):
            p.box('silver', x,y,.03,3,5,.04)
        roof = 15+2.5*cos(x*PI/32)
        p.box('ocean', x,128,0,16,28,roof)
        p.box('steel',x,125,roof,16,34,1.2)
        p.box('reflection',x,108,roof,16,1,.34)
        p.box('gold',x,-121,.01,16,2.8,.07)
        p.box('gold',x,-206,.01,16,2.4,.07)
        p.box('reflection',x,-258,.02,1.35,1.6,.85)
        p.box('silver',x,-258,.01,5.5,2.1,.04)
        p.box('reflection',x,-171,.02,.95,1.4,.55)
        for z in (3,8):
            p.box('glass', x,113,z,15.8,1,2.5)
            for dx in range(-7,8,3):
                p.box(rng.choice(('lamp','gold','silver')), x+dx,112,z+.24,1.55,1,1.34)
        if x%48==0:
            p.column('steel',x,96,0,.35,21,6)
            p.box('lamp',x,96,20,3,1.6,1)
    p.column('steel',-38,152,0,2,41)
    p.column('silver',-38,152,41,3,4,12,8)
    p.column('navy',-38,152,45,8,6,12,10)
    p.column('lamp',-38,152,46,8.8,1,12,9)
    p.column('silver',-38,152,51,11,1)
    p.column('flare',-38,152,52,.36,5)
    p.build()

def dongjin():
    # Reference: municipal ferry photo in Shanghai's “Exploring Shanghai by boat”.
    # A swept white pilothouse, gold bands, open aft deck and fenders distinguish
    # this pedestrian riverboat from the much larger sightseeing dinner boats.
    p = Part("Hull")
    hull = [(-14,-3.8),(-12.6,-5),(10.2,-5),(14.9,-4.6),(16.4,-3.2),
            (16.4,3.2),(14.9,4.6),(10.2,5),(-12.6,5),(-14,3.8)]
    p.loft('navy',[[(x*k,y*k,z) for x,y in hull] for k,z in ((.94,-.15),(1,.45),(1,.94))])
    p.slab('ink',hull,.86,.24)
    p.slab('gold',hull,1.1,.56)
    p.slab('cloud',hull,1.66,.10)
    p.box('snow',-.72,0,1.76,22.3,9.25,2.64)
    p.box('gold',-.72,0,1.77,22.45,9.35,.39)
    for y in (-3.3,-2.25,-1.1,0,1.1,2.25,3.3):
        p.box('pane',10.46,y,2.53,.15,.95,1.32)
        p.box('glass',10.54,y,3.32,.04,.95,.41)
    for s in (-1,1):
        for i in range(13):
            x = -10.92+1.68*i
            if i in (2,11):
                p.box('steel',x,s*4.63,1.77,1.55,.19,2.56)
                p.box('navy',x,s*4.75,1.79,1.17,.04,2.45)
                p.box('glass',x,s*4.8,2.73,.97,.02,1.3)
            else:
                p.box('navy',x,s*4.63,2.47,1.47,.12,1.56)
                p.box('pane',x,s*4.71,2.58,1.33,.06,1.31)
                p.box('glass',x,s*4.75,3.35,1.31,.03,.49)
        for x in (-12,-8,-4,1,6,10):
            p.beam('ink',(x,s*4.96,1.11),(x,s*5.24,1.11),.57,12)
            p.beam('steel',(x,s*5.23,1.11),(x,s*5.28,1.11),.23,8)
        for k in (-10,-6,8):
            p.box('ink',k,4.97*s,.4,.32,.29,1.31)
    p.build()
    p = Part("Passenger_deck")
    p.box('snow',-.61,0,4.4,23.2,9.71,.21)
    p.box('steel',-1.5,0,4.61,20,8.86,.1)
    p.box('snow',2.45,0,4.71,12.9,8.96,2.7)
    for side in (-1,1):
        profile(p,'gold',[(-7.4,4.64),(10.8,4.64),(8.58,6.13),(-3.6,5.34)],4.53*side,.18)
        profile(p,'blue',[(-7.0,4.69),(-4.9,4.69),(6.2,5.87),(4.3,5.88)],4.645*side,.052)
        for i in range(7):
            x = -2.84+1.57*i
            p.box('navy',x,side*4.48,5.98,1.45,.12,1.35)
            p.box('glass',x,side*4.55,6.52,1.22,.05,.68)
        # Boarding stairs and railings fore and aft.
        for a,b,y,z in [(-12,-4.3,side*4.55,4.61),(10.6,15.2,4.28*side,1.78)]:
            for i in range(7):
                x = a+(b-a)*i/6
                p.column('silver',x,y,z,.056,1.02,5)
            for dh in (.45,1.02):
                p.beam('cloud',(a,y,z+dh),(b,y,z+dh),.064,5)
        for j in range(9):
            p.box('steel',-12.97+.34*j,side*3.3,1.79+.31*j,.41,1.5,.3)
        p.beam('silver',(-13,side*4.14,2.92),(-9.6,side*4.14,5.6),.083)
        for x in (-10,-5.45,7.14):
            y = side*4.82
            p.beam('flare',(x,y,5.34),(x,y+side*.11,5.34),.43,12)
            p.beam('snow',(x,y+side*.11,5.34),(x,y+side*.15,5.34),.24,10)
    p.box('snow',.03,0,7.4,17.3,9.47,.22)
    for y in (-4.4,4.4):
        for x in (-8.31,-6.24):
            p.column('snow',x,y,4.6,.09,2.85,6)
    for z in (2.16,2.7):
        p.beam('cloud',(15.2,-4.3,z),(15.2,4.3,z),.07)
    for y in (-3.6,-2,-1,0,1,2,3.6):
        p.column('silver',15.2,y,1.76,.062,.97,6)
    p.build()
    p = Part("Wheelhouse")
    profile(p,'snow',[(8.20,4.53),(14.3,4.53),(11.25,6.7),(8.25,7.6)],0,9.35)
    profile(p,'navy',[(8.81,4.41),(14.21,4.41),(10.48,3.1),(8.81,3.1)],0,8.55)
    p.loft('pane', [[(x,y,z) for x,y in rect(dx,0,w,d)]
                 for z,w,d,dx in [(7.61,4,6,4.3),(9.41,5.3,7.2,4.75)]])
    for y in (-2.65,-1.33,0,1.33,2.65):
        p.beam('snow',(6.39,y,7.61),(7.46,y*1.14,9.47),.083)
    for s in (-1,1):
        for x in (2.43,4.2,6.32):
            p.beam('snow',(x,3*s,7.63),(x*1.26-.59,3.63*s,9.41),.095)
    p.box('snow',4.64,0,9.4,5.93,7.82,.27)
    p.box('gold',4.67,0,9.68,5.9,7.7,.09)
    p.column('snow',-.08,0,7.6,.28,5.54,8,.11)
    p.column('flare',-.08,0,13.14,.15,.31,8)
    p.box('silver',-.08,0,11.53,.17,3.6,.14)
    p.orb('snow',-3,0,8.3,.85,10,6)
    p.box('red',-1.08,0,12.02,2,.08,.96)
    p.box('honey',-.41,-.05,12.49,.26,.07,.27)
    for s in (-1,1):
        p.box('steel',-6,2*s,7.61,2.63,1.32,.8)
        p.box('cloud',-6,2*s,8.41,2.75,1.44,.16)
    p.build()
    # Narrow, broken waterlines catch the sunset on the moving bow and wake.
    p = Part("Wash")
    rng = random.Random(323)
    for sign in (-1,1):
        for k in range(22):
            x = 16-k*1.52
            y = (4.6 if x>12 else 5.0)+(16-x)*.046
            for dy in (0,1.18):
                p.box(rng.choice(('cloud','reflection','glass')) if dy else 'reflection',
                      x,sign*(y+dy+rng.random()*.65),rng.uniform(-.12,.06),rng.uniform(.85,2.9),.61,.095)
    p.build()


def oriental_pearl():
    # Reference dimensions and archive imagery: docs/shanghai_models.md.
    # Z up in metres. Three rakers meet the 9 m cores at the lower equator.
    PALETTE.update(limestone='dac9b2', shade='af9d8c', nickel='94a0b4',
                   mauve='914876', amethyst='663f69', blush='bf6990', pearl='d8e0e2')
    raker_angle = math.radians(58)
    core_radius = 11.8
    directions = [PI/2 + t for t in angles(3)]
    p = Part("Footings")
    for z, r, h, r2, c in [(0,78,2,78,'steel'),(2,76,3,75,'pearl'),(5,71,12,71,'pane'),
                           (17,72,2,74,'nickel'),(19,76,1,76,'pearl'),(20,72,4,42,'silver')]:
        p.column(c,0,0,z,r,h,48,r2)
    for t in angles(48):
        p.beam('silver',(71*cos(t),71*sin(t),5),(71*cos(t),71*sin(t),17),.56,5)
    p.column('steel',0,0,10,71.5,.8,48)
    p.column('rose',0,0,18.7,76.1,.34,48)
    for a in directions:
        u,v = cos(a),sin(a)
        x,y = core_radius*u,core_radius*v
        run = (93-18)/math.tan(raker_angle)
        p.beam('limestone',(x+run*u,y+run*v,18),(x,y,93),3.5,14)
        d = (93-35)/math.tan(raker_angle)
        px,py = x+d*u,y+d*v
        p.orb('pearl',px,py,35,6.65,18,10)
        p.column('nickel',px,py,34.7,6.72,.65,18)
        p.beam('limestone',(px,py,35),(px-17*u,py-17*v,19),1.81,10)
    p.build()
    p = Part("Three_shafts")
    for a in directions:
        x,y = core_radius*cos(a),core_radius*sin(a)
        p.column('limestone',x,y,17,4.5,269,18)
        for z in range(27,252,11):
            if z<68 or z>118:
                p.column('shade',x,y,z,4.52,.21,18)
    # Five smaller pearls are partly enclosed by the flared, magenta bridges.
    for z in (141,164,187,210,233):
        p.orb('steel',0,0,z,6.81,16,10)
        for a,b in zip(directions,directions[1:]+directions[:1]):
            A=Vector((core_radius*cos(a),core_radius*sin(a),z))
            B=Vector((core_radius*cos(b),core_radius*sin(b),z))
            for color,dz,w in [('nickel',-2.45,2.0),('mauve',-.35,2.35),('limestone',1.88,2.42)]:
                p.beam(color,A+Vector((0,0,dz)),B+Vector((0,0,dz)),w,4)
            p.beam('blush',A+Vector((0,0,-.3)),B+Vector((0,0,-.3)),2.42,8)
    p.build()
    p = Part("Pearls")
    def facade(z, radius, n, bottom, top, rows):
        # Alternately offset rings form the real triangular curtain wall.
        def point(row,j):
            h = bottom+(top-bottom)*row/rows
            t = TAU*(j+.5*(row%2))/n
            r = math.sqrt(radius**2-h**2)+.12
            return Vector((r*cos(t),r*sin(t),z+h))
        for i in range(rows):
            for j in range(n):
                a,b = point(i,j),point(i,j+1)
                c,d = point(i+1,j+i%2),point(i+1,j-1+i%2)
                for tri in [(a,b,c),(c,d,a)]:
                    # Satellite triangular facets with thin metallic mullions.
                    center = sum(tri,Vector())/3
                    v = len(p.verts)
                    p.verts.extend(tri)
                    p.verts.extend(q.lerp(center,.055) for q in tri)
                    for k in range(3):
                        a1,b1 = v+k,v+(k+1)%3
                        p.faces.append((a1,b1,b1+3,a1+3))
                        p.colors.append('silver')
                    p.faces.append((v+3,v+4,v+5))
                    p.colors.append(('mauve','blush','ruby','wine','amethyst','blush')[(j*19+i*7+v//6)%6])
    for z,r,n in [(93,25,36),(272.5,22.5,36),(345,7.7,18)]:
        p.orb(lambda i,j:'steel' if i<4 else 'pearl' if i>=11 else 'nickel',
              0,0,z,r-.57,n,16)
        if z==93:
            facade(z,r,n,-13,-3,3)
            facade(z,r,n,1,13,4)
            window = 90
        elif z==272.5:
            facade(z,r,n,-9,12,7)
            window = 259
        else:
            facade(z,r,n,-3,4,3)
            window = 341
        radius = math.sqrt(r*r-(window+1.8-z)**2)+.47
        p.column('navy',0,0,window,radius,3.8,n)
        for t in angles(n):
            p.column('silver',radius*cos(t),radius*sin(t),window,.15,3.8,4)
        for h in (window-.26,window+3.7):
            p.column('silver',0,0,h,radius+.28,.46,n)
        if z==272.5:
            p.column('glass',0,0,259.14,radius+.13,2.18,n)
            p.column('pearl',0,0,258.63,radius+.87,.61,n)
    p.build()
    p = Part("Mast")
    p.column('limestone',0,0,282,5.55,62,18,4.86)
    for z,r in [(295,7.5),(322,6),(352,6),(381,5),(401,4.1),(422,2.9)]:
        p.column('steel',0,0,z,r,1.19,16)
        p.column('silver',0,0,z+1.19,r,.48,16)
    for i in range(12):
        r = 4.55-i*.34
        p.column('red' if i%2==0 else 'pearl',0,0,352+i*9.6,r,9.6,12,r-.34)
    p.orb('flare',0,0,467.2,.8,8,5)
    p.build()


def lujiazui():
    # Forced perspective: the ground and footbridge align with the 2D pavement.
    # Keep the skyline asymmetrical and a clear patch of sky behind the Pearl.
    rng = random.Random(702)
    p = Part("Pudong_offices")
    for x in range(-20,1336,39):
        h = rng.randrange(31,90) if not 805<x<1050 else rng.randrange(20,46)
        p.box(rng.choice(('lilac','haze','far')), x,185,0,42,17,h)
        if x%2:
            p.box('haze',x-7,182,h,12,12,6)
        for i in range(8,h-1,9):
            p.box('lilac',x,175.7,i,32,.92,2)
    for x,w,h in [(12,73,109),(84,56,74),(351,72,86),(489,91,102),(586,40,65),
                  (659,89,120),(724,37,94),(795,62,76),(1085,83,83),(1160,58,116),(1264,86,142)]:
        p.box('dusk',x,83,0,w,32,h)
        p.box('glass',x-w*.06,66,0,w*.88,2,h)
        for z in range(9,h,8):
            p.box('silver',x-w*.06,64.8,z,w*.88,1,1.75)
        for dx in range(0,w-3,14):
            p.box('far',x-w*.5+dx,64,0,2,1,h)
        p.box('cloud',x,80,h,w+2.6,38,3)
        p.box('silver',x,80,h+3,w*.53,15,4)
    p.build()
    p = Part("Financial_skyline")
    # SWFC's aperture, the pagoda-like stepping of Jin Mao and the twisting tower.
    p.loft('dusk', [[(x,y,z) for x,y in rect(166,98,w,22)]
                    for z,w in [(0,51),(141,34)]])
    for s in (-1,1):
        p.beam('silver',(166+s*23,86,0),(166+s*15,86,166),2.4,4)
        profile(p,'glass',[(148,141),(154,141),(159,166),(149,166)] if s<0 else
                [(178,141),(184,141),(183,166),(173,166)],98,21)
    p.box('silver',166,98,166,36,22,4)
    for i in range(9):
        w = 47-3.7*i
        p.box('steel',223,77,16*i,w,30,15.9)
        p.box('silver',223,77,16*i+12,w+2,31,3)
        p.box('honey',223,61,16*i+8,w-3,2,1.5)
    p.column('steel',223,77,143,3,12,8,1)
    for i in range(18):
        r, rot = 35-i*.96, i*.069
        poly = [(292+r*cos(t+rot),97+r*sin(t+rot)) for t in angles(6)]
        p.slab('glass',poly,i*9.6,9.64)
        p.slab('reflection',poly,i*9.6+7,3)
    p.column('silver',292,97,173,18.4,7,12,16.9)
    p.build()
    p = Part("Shopping_arcade")
    for x, w, h in [(160,350,40),(411,170,31),(666,258,36),(1184,217,44)]:
        p.box('steel',x,36,0,w,29,h)
        p.box('cloud',x,35,h,w+7,41,5)
        p.box('peach',x,15,h-.7,w+4,2,1)
        for dx in range(0,w-16,18):
            xp = x-w/2+dx+7
            p.box('pane',xp,20,0,15,4,h-4)
            p.box('glass',xp,17.8,13,15,1,h-17)
            p.box('honey',xp,17.8,5,13,1,4)
            p.box('silver',xp-7,17,0,1.7,2,h)
    p.build()
    p = Part("Pedestrian_bridge")
    for x in (491,680,841):
        p.column('silver',x,-16,0,6,32,10)
        p.column('steel',x,-16,32,6,9,10,16)
    # The arc dips closer to camera, resembling the circular elevated walkway.
    for x in range(450,872,14):
        t = (x-665)/215
        y = -36+24*t*t
        p.box('steel',x+7,y,40,14.1,22,6)
        p.box('cloud',x+7,y-10,44,14.1,3.5,5)
        p.box('glass',x+7,y-10,49,14.1,3,10)
        p.box('silver',x,y-12,47,1.6,2,13)
        p.box('cloud',x+7,y-11,59,14.1,3,1.9)
    p.build()
    p = Part("Plaza_gardens")
    # Close the perspective gap behind the Pearl without covering its supports.
    p.box('fir',945,55,-10,317,16,25)
    for x in range(805,1090,15):
        p.orb('green',x,53,12,13,7,5)
        p.orb('mint',x-4,53,17,9,7,5)
    p.box('steel',640,-4,-9,1300,76,10)
    p.box('silver',640,-7,1,1300,74,1.2)
    for x in [12,39,111,151,208,269,301,342,366,422,537,568,621,747,782,815,862,
              1034,1096,1122,1171,1223,1269]:
        y = rng.randint(-9,3)
        z = rng.randint(18,31)
        p.box('cloud',x,y,1,27,12,5)
        p.box('steel',x,y-6,1,23,2,2)
        p.column('navy',x,y,5,1.8,z-7,6)
        for dx,dy,dz,color,r in [(-7,0,0,'fir',9),(5,1,3,'green',11),(-4,-2,8,'mint',9),(-8,-3,10,'lime',5)]:
            p.orb(color,x+dx,y+dy,z+dz,r,6,4)
    p.build()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    parser.add_argument('--blends', type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    if not args.write and not args.blends:
        parser.print_help()
        return
    for path, generate in [
        ('cinematics/arrival/river_jet', passenger_jet),
        ('cinematics/arrival/pudong_runway', runway),
        ('cinematics/shanghai/dongjin_ferry', dongjin),
        ('props/shanghai/oriental_pearl', oriental_pearl),
        ('props/shanghai/lujiazui_plaza', lujiazui),
    ]:
        clear()
        generate()
        if args.write:
            filename = (ROOT/path).with_suffix('.glb')
            filename.parent.mkdir(parents=True, exist_ok=True)
            bpy.ops.export_scene.gltf(filepath=str(filename), export_format='GLB',
                                      export_animations=False, export_yup=True)
        if args.blends:
            args.blends.mkdir(parents=True, exist_ok=True)
            bpy.ops.wm.save_as_mainfile(filepath=str(args.blends/(Path(path).name+'.blend')))


if __name__ == "__main__":
    main()
