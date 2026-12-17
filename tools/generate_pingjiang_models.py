"""Build the Pingjiang props in a fresh, background Blender 4.3 session.

blender -b --factory-startup -P tools/generate_pingjiang_models.py -- /tmp/pingjiang

Output is deliberately separate from the project. Compare before replacing any
GLBs in assets/art/props/pingjiang_3d. Keep the Godot .import sidecars.
"""
import math
import sys
from pathlib import Path

import bpy

# Author at 24 native pixels/metre in Godot axes: x across, y up, z toward
# the player. Per-face colours bake in the shade under eaves and each step.
PPM = 24
INK, BEAM, REDWOOD, HONEY = '241f2e', '452b32', '823e32', 'c17a4e'
IRON, SLATE, GLAZE = '272c34', '4f5559', '7d8380'
BONE, PLASTER, GOLD = 'd4d1c2', 'f4f2e8', 'dfae63'
GRANITE = ('91928b', 'b4b4aa', 'c6c5ba', 'a1a39b', 'cbc9bc')


def linear(value):
    c = value / 255
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def display(c):
    return min(1, 12.92*c if c <= .0031308 else 1.055*c**(1/2.4)-.055)


def palette(name, parts):
    # glTF colours are linear. The compatibility renderer used on phones
    # was displaying unlit vertex values much too dark. Sample one sRGB
    # texel per face instead, including in Blender and other glTF viewers.
    colors = dict.fromkeys(c for part in parts for c in part.colors)
    width = 32
    assert len(colors) <= width**2
    pixels = [0, 0, 0, 1] * width**2
    for i, c in enumerate(colors):
        colors[c] = ((i % width + .5)/width, (i // width + .5)/width)
        pixels[i*4:i*4+3] = [display(channel) for channel in c[:3]]
    paint = bpy.data.images.new(name+'_paint', width, width)
    paint.pixels[:] = pixels
    paint.pack()
    # An unlit glTF material; no lamps or project-wide lighting changes.
    mat = bpy.data.materials.new('Pingjiang • painted faces')
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    output = nodes.new('ShaderNodeOutputMaterial')
    tint = nodes.new('ShaderNodeTexImage')
    tint.image = paint
    tint.interpolation = 'Closest'
    mat.node_tree.links.new(tint.outputs['Color'], output.inputs['Surface'])
    mat.use_backface_culling = True
    return mat, colors


class Part:
    """Batch solid blocks, lofts and details by editable architectural part."""
    def __init__(self, name):
        self.name = name
        self.points = []
        self.faces = []
        self.colors = []

    def face(self, ids, color, shade=1):
        self.faces.append(ids)
        rgb = bytes.fromhex(color)
        self.colors.append(tuple(min(linear(c)*shade, 1) for c in rgb) + (1,))

    def solid(self, front, back, color):
        # Rings are CCW when seen from the front. Both caps are closed.
        i, n = len(self.points), len(front)
        self.points.extend(front + back)
        self.face(list(range(i, i+n)), color)
        self.face(list(reversed(range(i+n, i+2*n))), color, .75)
        for k in range(n):
            a, b = i+k, i+(k+1)%n
            x1, y1, _ = self.points[a]
            x2, y2, _ = self.points[b]
            length = math.hypot(x2-x1, y2-y1)
            shade = .7 + (.38*(x1-x2) - .14*(y2-y1))/length if length else .65
            self.face([a, a+n, b+n, b], color, shade)

    def prism(self, xy, back, front, color):
        self.solid([(x,y,front) for x,y in xy], [(x,y,back) for x,y in xy], color)

    def block(self, x0, x1, y0, y1, z0, z1, color):
        self.prism([(x0,y0), (x1,y0), (x1,y1), (x0,y1)], z0, z1, color)

    def lathe(self, x, z, profile, color, sides=10):
        # (height, radius) pairs, from bottom to top.
        start = len(self.points)
        for y,r in profile:
            for k in range(sides):
                a = math.tau*k/sides
                self.points.append((x+r*math.sin(a), y, z+r*math.cos(a)))
        for row in range(len(profile)-1):
            for k in range(sides):
                i = start + row*sides
                a, b = i+k, i+(k+1)%sides
                shade = .68 + .37*math.cos(math.tau*(k+.5)/sides+.55)
                if profile[row][1] > profile[row+1][1]:
                    shade += .23
                self.face([a, b, b+sides, a+sides], color, shade)
        self.face(list(range(start,start+sides)), color, .4)
        self.face(list(reversed(range(len(self.points)-sides,len(self.points)))), color, 1.1)

    def finish(self, material, palette_uv):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([(x/PPM,-z/PPM,y/PPM) for x,y,z in self.points], [], self.faces)
        paint = mesh.uv_layers.new(name='Paint')
        for p,c in zip(mesh.polygons, self.colors):
            for i in p.loop_indices:
                paint.data[i].uv = palette_uv[c]
        mesh.materials.append(material)
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.select_set(True)


def lantern(p, x, z, h):
    p.lathe(x,z, [(h-12,1), (h+12,1)], INK)
    p.lathe(x,z, [(h-7,4), (h-4,6), (h+4,6), (h+7,4)], 'e43b2b', 12)
    for y in (h-8,h+6):
        p.lathe(x,z, [(y,4), (y+2,4)], GOLD)
    p.lathe(x,z, [(h-16,2), (h-10,1)], 'ce3830')
    p.lathe(x,z, [(h-11,1.5), (h-9,1.5)], GOLD)
    for dx in (-3, 0, 3):
        p.block(x+dx-.45,x+dx+.45,h-5,h+5,z+4,z+(6 if not dx else 5.4),'ff9951')


def roof(kind):
    p = Part('01 Ink tile roof')
    # Two sloping planes and kicked-up eaves, including the rear pitch.
    # Adjacent strips share edges. The raised rolls taper up to the ridge.
    def tile(x0, x1, row, color, up=0):
        def section(z):
            def lift(x):
                return max(0, abs(x)-60)**2 * (.005 + .00006*abs(z))
            def edge(x, dy):
                return (x, 134 - abs(z)*.49 + lift(x) + dy + up, z)
            return [edge(x0,-3), edge(x1,-3), edge(x1,0), edge(x0,0)]
        p.solid(section(row+32), section(row), color)
    for row in (-64,-32,0,32):
        for x in range(-96,96,8):
            tile(x,x+8,row, IRON if (x//8)%3 else '363c42')
            tile(x,x+2,row, SLATE if x%24 else '61686b', 2.1)
    for side in (-1,1):
        # Overlapping courses, with a row of circular drip tiles.
        for depth in (16,32,48,63):
            z = depth*side
            y = 134-depth*.49
            p.block(-65,65,y-.2,y+1.25,z-1,z+1, ('53595a', '636a6b', '535758')[kind])
        for x in range(-95,96,8):
            y = 103 + max(0,abs(x)-60)**2*.00884
            z = 64*side
            p.prism([(x-2,y),(x-1,y-2),(x+1,y-2),(x+2,y),(x+1,y+2),(x-1,y+2)],
                    z-2,z+2,GLAZE if x%16==1 else SLATE)
    p.block(-91,91,134,139,-3,3,SLATE)
    p.block(-92,92,138,140,-3.5,3.5,GLAZE)
    for side in (-1,1):
        for i in range(3):
            x = side*(83+i*4)
            p.block(x-3,x+3,134+i,140+i,-4,4,SLATE)
    return p


def house(kind):
    shell = Part('02 Limewash and stepped gables')
    shell.block(-87,87,0,104,-47,47,PLASTER)
    shell.block(-88,88,0,14,-48,48,'646663')
    shell.block(-89,89,13,16,-49,49,'adab9e')
    for s in (-1,1):
        x = s*85
        for i in range(3):
            d = 53-i*16
            y = 108+i*10
            shell.block(x-5,x+5,96,y,-d,d,BONE)
            shell.block(x-6,x+6,y,y+3,-d-1,d+1,IRON)
        for z in (-29,4,28):
            shell.block(x-3,x+3,36,76,z-8,z+8,BEAM)
            for j in (-4,0,4):
                shell.block(x-3.5,x+3.5,39,73,z+j-1,z+j+1,'b59a7b')
    shell.block(-82,82,99,122,-20,20,IRON)
    for y in (24,70,95):
        shell.block(-83,83,y,y+4,-49,-46,BEAM)
    for x in range(-78,79,26):
        shell.block(x-2,x+2,14,98,-49,-45,BEAM)

    for x in (-90,90):
        for i in range(3):
            # The plaster fire wall terminates under the pitched verge.
            d = 46-i*14
            y = 112+i*8
            shell.block(x-1,x+1,99,y,-d,d,PLASTER)
            shell.block(x-2,x+2,y,y+2,-d,d,IRON)

    timber = Part('03 Lintels and recessed entrance')
    timber.block(-80,80,82,102,47,51,BEAM)
    timber.block(-83,83,79,82,48,53,REDWOOD)
    timber.block(-86,86,89,93,49,56,HONEY)
    for x in (-78,-32,32,78):
        timber.block(x-4,x+4,4,96,48,56,BEAM)
        timber.block(x-2,x+2,9,89,56,56.4,REDWOOD)
        timber.block(x-5,x+5,0,10,47,57,SLATE)
        timber.block(x-6,x+6,8,10,46,58,GLAZE)
        for i in range(3):
            w = 5 + i*3
            timber.block(x-w,x+w,84+i*4,88+i*4,53,56+i*3, REDWOOD if i!=1 else HONEY)
    timber.block(-30,30,0,82,47,50,INK)
    for x in (-24,24):
        timber.block(x-4,x+4,4,81,50,54,REDWOOD)
        timber.block(x-3,x+3,8,49,54,55,BEAM)
        timber.block(x-3,x+3,54,74,54,55,'cf9f64')
        for y in (60,67):
            timber.block(x-3,x+3,y,y+1,55,56,BEAM)
    for i in range(3):
        width = 33-i*2
        timber.block(-width,width,i*2,i*2+2,45,65-i*4,GRANITE[i+1])

    glass = Part('04 Lattice and lantern light')
    for x in (-55,55):
        if kind == 0:
            for r,z,color in [(20,49,BEAM), (18,50,HONEY), (16,51,'ffd17c')]:
                rim = [(x+r*math.cos(i*math.pi/12), 53+r*math.sin(i*math.pi/12)) for i in range(24)]
                glass.prism(rim,47,z,color)
            for dx in (-9,0,9):
                length = 17 if not dx else 14
                glass.block(x+dx-1,x+dx+1,53-length,53+length,51,52,BEAM)
                glass.block(x-length,x+length,52+dx,54+dx,51,52,BEAM)
        else:
            glass.block(x-19,x+19,25,76,47,49.5,BEAM)
            glass.block(x-17,x+17,27,74,49.5,50,'55828a' if kind==1 else 'f3b366')
            for dx in (-11,0,11):
                glass.block(x+dx-1,x+dx+1,26,75,50,51.5,BEAM)
            for y in (32,45,58,70):
                glass.block(x-17,x+17,y,y+2,50,52,BEAM)
            for dx in (-6,6):
                for y in (37,50,63):
                    glass.block(x+dx-2,x+dx+2,y-2,y+2,50,51,REDWOOD)
        glass.block(x-20,x+20,22,26,47,56,REDWOOD)
        glass.block(x-20,x+20,24,26,55,57,HONEY)
        lantern(glass, x*1.32,61,78)

    shop = Part('05 Shopfront and goods')
    # Native Godot labels remain live text centred over the plaque.
    shop.block(-50,50,95,115,61,67,BEAM)
    shop.block(-48,48,96,114,67,67.6,GOLD)
    shop.block(-47,47,97,113,67.6,68,IRON)
    if kind == 2:
        for i in range(9):
            x = i*10 - 45
            tint = REDWOOD if i%2 else 'b44234'
            shop.block(x,x+10,80,88,54,68,tint)
            shop.block(x,x+10,80,82,68,69,GOLD)
    trim = ('20756c','405282','ac3235')[kind]
    for i in range(4):
        x = i*10 - 20
        shop.block(x,x+9.5,56+i%2,79,54,57,trim)
        shop.block(x,x+9.5,58+i%2,59+i%2,57,57.4,BONE)
    for x in (-55,55):
        if kind == 0:  # Tea jars with lids and a bamboo shelf.
            for dx in (-7,6):
                shop.lathe(x+dx,57,[(25,4),(28,5),(34,5),(36,3)],'419d8b')
                shop.lathe(x+dx,57,[(36,4),(38,3)],GOLD)
        elif kind == 1:  # A rack of rolled silks.
            for i, tint in enumerate(('e6bb7d','cb7266','488388','8487bf')):
                shop.block(x-13+i,x+14-i,26+i*4,30+i*4,52,62,tint)
                shop.block(x-8,x-6,26+i*4,30+i*4,60,63,BONE)
        else:
            for i in range(3):
                shop.lathe(x,56,[(26+i*5,11),(30+i*5,11)],HONEY)
                shop.lathe(x,56,[(30+i*5,11),(31+i*5,11)],GOLD)
    return [roof(kind), shell, timber, glass, shop]


def bridge(arch):
    body = Part('01 Masonry and foundations')
    steps = Part('02 Stone treads')
    rails = Part('03 Parapets and coping')
    posts = Part('04 Finials')
    rise = 22 if arch else 5

    def deck(x):
        return rise * min(1, (128-abs(x))/96)

    # Raised bridge: a contiguous barrel vault, with an exposed ring of
    # wedge-shaped stones on both elevations. Low bridge: slab on two piers.
    if arch:
        def arch_y(x):
            return 10 - 33*(x/80)**2
        for i in range(20):
            a = -80+i*8
            b = a+8
            u, v = arch_y(a), arch_y(b)
            body.prism([(a,u),(b,v),(b,deck(b)-2),(a,deck(a)-2)],-85,85,SLATE)
            for z in (-87,85):
                body.prism([(a,u),(b-.6,v),(b-.6,v+6),(a,u+6)],z,z+2,GRANITE[(i+1)%5])
        for s in (-1,1):
            a,b = sorted((80*s,128*s))
            body.prism([(a,-23),(b,-23),(b,deck(b)-2),(a,deck(a)-2)],-85,85,SLATE)
            for row in range(2):
                for k in range(3):
                    x = a + k*16
                    for z in (-87,85):
                        body.block(x,x+15,-23+row*8,-16+row*8,z,z+2,GRANITE[(row+k)%5])
    else:
        body.block(-128,128,-10,-3,-85,85,SLATE)
        for x in (-110,-44,44,110):
            body.block(x-6,x+6,-23,-7,-82,82,SLATE)
            body.block(x-9,x+9,-13,-7,-85,85,GLAZE)

    # Damp lower courses on the returns and sparse growth below the coping.
    # Break up the exposed dark end faces when approaching along the bridge.
    for s in (-1,1):
        for j in range(6):
            z = -85 + 28*j
            body.block(*sorted((128*s,128.5*s)), -10,-3,z,z+27, GRANITE[(j+2)%4])
            if arch:
                body.block(*sorted((128*s,128.5*s)), -22,-11,z,z+27, '626a63')
        for x in (-119,-99,94,114):
            for k in range(3):
                y = -19 + ((k*3+x)%7)
                body.block(x+k*3,x+k*3+4,y,y+3,*sorted((87*s,87.5*s)),
                           ('526251','76815f','627055')[k])

    for i in range(16):
        x = -128+i*16
        h = max(deck(x),deck(x+16))
        steps.block(x,x+16,h-6,h-1,-86,86,'676961')
        cuts = [-85,-51,-17,17,51,85] if i%2 else [-85,-64,-30,4,38,72,85]
        for k,(z,end) in enumerate(zip(cuts,cuts[1:])):
            tint = ('a4a69d','afb1a8','bab9af','b3b1a7','b9b8ae')[(i+3*k)%5]
            steps.block(x+.45,x+15.55,h-1,h,z+.5,end-.5,tint)
            if (k+i)%3 == 1:
                steps.block(x+4,x+6.5,h,h+.2,z+5,z+8,GRANITE[0])
        for z in (-87,82):
            steps.block(x,x+16,h-3,h+1,z,z+5,BONE)
    for s in (-1,1):
        z = s*78
        for i in range(8):
            a = -128+i*32
            b = a+32
            u, v = deck(a), deck(b)
            for low,high,tint in [(0,4,GLAZE),(10,13,GRANITE[1]),(13,15,BONE)]:
                rails.prism([(a,u+low),(b,v+low),(b,v+high),(a,u+high)],z-3,z+3,tint)
            for dx in (9,23):
                x = a+dx
                y = deck(x)
                rails.block(x-2,x+2,y+3,y+11,z-2,z+2,GRANITE[2])
        for x in (-123,-96,-64,-32,0,32,64,96,123):
            y = deck(x)
            posts.block(x-4,x+4,y,y+16,z-4,z+4,GRANITE[0])
            posts.block(x-5,x+5,y+15,y+18,z-5,z+5,BONE)
            posts.block(x-2,x+2,y+5,y+13,z-4.4,z+4.4,GLAZE)
            if arch:
                posts.lathe(x,z,[(y+18,2),(y+20,4),(y+23,2),(y+24,.5)],GRANITE[4],8)
    return [body,steps,rails,posts]


def main(output):
    recipes = {
        'tea_house': house(0), 'silk_house': house(1), 'steamer_house': house(2),
        'stone_arch': bridge(True), 'slab_bridge': bridge(False),
    }
    output.mkdir(parents=True,exist_ok=True)
    if any((output/(k+'.glb')).exists() for k in recipes):
        raise FileExistsError('Choose a fresh output directory to preserve previous edits.')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name, parts in recipes.items():
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.delete(use_global=False)
        material, palette_uv = palette(name, parts)
        for part in parts:
            part.finish(material, palette_uv)
        bpy.ops.export_scene.gltf(filepath=str(output/(name+'.glb')), use_selection=True,
            export_animations=False, export_normals=False, export_vertex_color='NONE',
            export_texcoords=True, export_image_format='AUTO')


if __name__ == '__main__':
    if not bpy.app.background or '--' not in sys.argv:
        raise SystemExit('Run this recipe with background Blender and -- OUTPUT_DIRECTORY')
    main(Path(sys.argv[sys.argv.index('--')+1]).resolve())
