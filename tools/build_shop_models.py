"""Blender 4.3: blender -b --factory-startup -P tools/build_shop_models.py -- OUT

Write to a fresh directory, then review before copying into assets/art/props/shop_3d/.
The fixtures are separate instanced scenes; shelving, inventory and trim are
editable meshes. 24 pixels/metre; Y up, +Z faces the customer. Height zero is
the floor, depth zero is the front toe kick. No third-party art or textures.
"""
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_pingjiang_models import Part

INK, STEEL, ALU, WHITE = '202b41', '48637b', 'a8bdc4', 'fdf4df'
OAK, LATTE, HONEY, LIGHT = '935338', 'd28b4c', 'f5b762', 'fff1ad'
GREEN, LEAF, ORANGE, RED = '04735c', '20b682', 'ff852d', 'da443a'
WINE, CHOC, BLUE, ICE = '912b3b', '503037', '168ac6', 'a3ecf4'
SHADOW, BONE, TEA = 'b3a999', 'd4c6ad', '92be58'


def fascia():
    box = Part('Ribbed soffit')
    # Leave the tiled rear wall visible below the sign. The cashier stands
    # in front of that wall and behind the counter, in the 2D actor plane.
    box.block(-330, 330, 126, 185, -19, -16, STEEL)
    box.block(-330, 330, 126, 139, -16, -12, BONE)
    box.block(-330, 330, 139, 182, -16, -6, WHITE)
    for x in range(-324, 325, 24):
        box.block(x, x+1, 126, 139, -12, -11, 'b5aa98')
    box.block(-330, 330, 127, 128, -12, -11, STEEL)
    trim = Part('Enamel bands and sign housing')
    for y, h, c in [(140, 4, INK), (145, 8, GREEN), (155, 5, RED), (162, 10, ORANGE)]:
        trim.block(-329, 329, y, y+h, -6, 0, c)
    trim.block(-63, 63, 139, 178, -5, 3, INK)
    trim.block(-61, 61, 142, 176, 3, 5, GREEN)
    trim.block(-58, 58, 144, 145, 5, 6, LEAF)
    lights = Part('Recessed lamps')
    for x in (-281, -146, -68, 68, 146, 281):
        lights.block(x-18, x+18, 135, 139, -10, 1, STEEL)
        lights.block(x-16, x+16, 135, 138, 1, 2, LIGHT)
    menu = Part('Backlit lunch and coffee menu')
    menu.block(-102, 102, 92, 124, -12, -7, INK)
    for x, accent in [(-75, RED), (-25, TEA), (25, ORANGE), (75, GREEN)]:
        menu.block(x-24, x+24, 94, 122, -7, -6, WHITE)
        menu.block(x-23, x-20, 94, 122, -6, -5, accent)
        menu.block(x+5, x+21, 110, 114, -6, -5, accent)
        for i in range(2):
            menu.block(x+5, x+20-i*5, 101+i*4, 103+i*4, -6, -5, STEEL)
        if x == -75:
            menu.prism([(x-17, 100), (x+2, 100), (x-7, 118)], -6, -5, INK)
            menu.prism([(x-15, 102), (x, 102), (x-7, 115)], -5, -4, BONE)
            menu.block(x-11, x-5, 100, 108, -4, -3, INK)
        elif x == -25:
            menu.block(x-17, x+1, 100, 116, -6, -5, RED)
            menu.block(x-15, x-8, 102, 114, -5, -4, LIGHT)
            menu.block(x-7, x-1, 102, 108, -5, -4, TEA)
            menu.block(x-7, x-1, 109, 114, -5, -4, OAK)
        else:
            menu.prism([(x-13, 99), (x-3, 99), (x, 116), (x-16, 116)], -6, -5, accent)
            menu.block(x-17, x+1, 115, 118, -5, -4, INK)
            menu.block(x-11, x-5, 105, 111, -5, -4, WHITE)
    return [box, trim, lights, menu]


def carcass(warm):
    side = OAK if warm else STEEL
    rim = HONEY if warm else ICE
    rack = Part('Case and ventilation')
    rack.block(-94, 94, 0, 1, -36, 7, SHADOW)
    rack.block(-92, 92, 0, 134, -32, -25, CHOC if warm else INK)
    rack.block(-92, 92, 0, 12, -25, 0, INK)
    rack.block(-90, 90, 3, 11, 0, 1, side)
    for x in range(-83, 83, 5):
        rack.block(x, x+2, 5, 9, 1, 2, INK)
    for x in (-92, 86):
        rack.block(x, x+6, 0, 134, -32, 0, INK)
        rack.block(x+1, x+5, 4, 132, 0, 1, side)
        rack.block(x+1, x+2, 13, 111, 1, 2, rim)
    rack.block(-92, 92, 110, 134, -32, 0, INK)
    rack.block(-90, 90, 112, 132, 0, 1, OAK if warm else '16628b')
    rack.block(-85, 85, 110, 112, -5, 2, rim)
    for x in (-76, 76):
        rack.block(x-5, x+5, 118, 125, 1, 2, rim)
        rack.block(x-2, x+2, 116, 127, 1, 3, WHITE)
    return rack


def bakery():
    rack = carcass(True)
    buns, packets = Part('Baked buns and rolls'), Part('Paper wraps and shelf tickets')
    for row, y in enumerate((12, 36, 60, 84)):
        rack.block(-86, 86, y, y+4, -26, 0, LATTE)
        rack.block(-86, 86, y+3, y+4, 0, 1, LIGHT)
        for i in range(8):
            x = -73.5 + 21*i
            if row == 3 and i < 5:
                buns.lathe(x, -12, [(y+4, 7), (y+8, 9), (y+11, 9)], LATTE, 8)
                buns.lathe(x, -12, [(y+11, 9), (y+14, 8), (y+15, 4)],
                           CHOC if i < 3 else WHITE, 8)
                buns.lathe(x, -12, [(y+15, 3), (y+16, 2)], HONEY, 6)
            elif row == 0 or row == 3:
                tint = [GREEN, RED, '456496', ORANGE][(i//2 + row) % 4]
                packets.block(x-8, x+8, y+4, y+19, -18, -4, WHITE)
                packets.block(x-7, x+7, y+6, y+15, -4, -3, HONEY)
                packets.block(x-8, x+8, y+4, y+8, -3, -2, tint)
                packets.block(x-5, x+5, y+19, y+21, -13, -11, tint)
            elif row == 1:
                buns.lathe(x, -12, [(y+4, 7), (y+9, 9), (y+13, 7), (y+15, 3)], HONEY, 8)
                buns.lathe(x, -12, [(y+15, 3), (y+16, 2)], CHOC if i < 4 else WHITE, 6)
            else:
                buns.prism([(x-9, y+5), (x+9, y+5), (x+9, y+12), (x+5, y+16),
                            (x-5, y+16), (x-9, y+12)], -20, -5, 'e89a44' if i < 4 else LATTE)
                for a in (-6, 0, 6):
                    buns.prism([(x+a-2, y+10), (x+a, y+10), (x+a+2, y+15),
                                (x+a, y+15)], -6, -4, LIGHT)
            if i % 2:
                packets.block(x-13, x-4, y-1, y+3, 1, 2, WHITE)
                packets.block(x-11, x-6, y, y+1, 2, 3, WINE)
    return [rack, buns, packets]


def cooler():
    rack = carcass(False)
    bottles, doors = Part('Water tea coffee and juice'), Part('Illuminated door frames')
    for row, y in enumerate((12, 36, 60, 84)):
        rack.block(-86, 86, y, y+3, -26, -3, ALU)
        rack.block(-86, 86, y, y+1, -3, -2, ICE)
        for panel in (-1, 0, 1):
            color = [[TEA, GREEN, ORANGE, RED], [BLUE, BLUE, '2469ad', BLUE],
                     [WINE, OAK, LEAF, RED]][panel+1][row]
            for i in range(5):
                x = 57*panel + (i-2)*10
                water = panel == 0
                bottles.lathe(x, -11, [(y+3, 4), (y+15, 4), (y+18, 2)],
                              ICE if water else [HONEY, BONE, WHITE, ORANGE][row], 6)
                bottles.lathe(x, -11, [(y+18, 2.5), (y+20, 2.5)], color, 6)
                bottles.block(x-4, x+4, y+6, y+13, -9, -6.5, color)
                bottles.block(x-2, x+2, y+10, y+11, -7, -6, WHITE)
            rack.block(57*panel-8, 57*panel+5, y-1, y+3, -3, -1, WHITE)
            rack.block(57*panel-6, 57*panel-3, y, y+3, -1, 0, ORANGE)
    for x in (-85, -29, 29, 85):
        doors.block(x-2, x+2, 11, 110, -5, 2, STEEL)
        doors.block(x-1, x+1, 14, 110, 2, 3, ICE)
    for x in (-81, 35):
        # Two diagonal highlights on the fixed side panes.
        for i in (0, 8):
            doors.prism([(x+i, 80), (x+2+i, 80), (x+13+i, 106), (x+10+i, 106)], -1, 0, ICE)
    for x in (-35, 79):
        doors.block(x-1.5, x+1.5, 43, 75, 1, 6, INK)
        doors.block(x-1, x, 45, 73, 6, 7, ALU)
    return [rack, bottles, doors]


def fridge_door():
    # Left hinge at x=0. Preserve a clear view of the product through the glass.
    door = Part('Silver rails and handle')
    for x in (0, 53):
        door.block(x, x+2, 11, 110, 0, 3, ALU)
        door.block(x, x+1, 11, 110, 3, 4, ICE)
    for y in (11, 108):
        door.block(1, 54, y, y+2, 0, 3, STEEL)
    door.block(48, 51, 43, 75, 2, 8, INK)
    door.block(49, 50, 45, 73, 8, 9, ALU)
    return [door]


def till():
    body, register = Part('Checkout and slatted front'), Part('LCD receipt printer and scanner')
    body.block(-112, 112, 0, 1, -48, 6, SHADOW)
    body.block(-108, 108, 0, 36, -44, -1, INK)
    body.block(-106, 106, 5, 34, -2, 0, GREEN)
    for x in range(-104, 106, 7):
        body.block(x, x+2, 6, 31, 0, 1, '09574d')
    for y, h, color in [(26, 2, RED), (29, 4, ORANGE), (34, 5, WHITE)]:
        body.block(-110, 110, y, y+h, -46, 3, color)
    register.block(19, 53, 39, 44, -28, -7, INK)
    register.block(30, 38, 44, 52, -22, -17, STEEL)
    register.block(18, 50, 50, 69, -24, -18, INK)
    register.block(20, 48, 52, 67, -18, -17, '1e5b6c')
    for i in range(3):
        register.block(22, 31+i*4, 55+4*i, 56+4*i, -17, -16, ICE)
    register.block(43, 46, 54, 58, -17, -16, LEAF)
    register.block(-15, 6, 39, 40, -25, -11, STEEL)
    register.block(-13, 4, 40, 41, -23, -13, INK)
    register.block(-11, 2, 41, 42, -19, -18, RED)
    register.block(58, 75, 39, 50, -23, -9, STEEL)
    register.block(60, 73, 50, 56, -19, -18, WHITE)
    promo = Part('Impulse shelf and paper bags')
    promo.block(78, 106, 39, 41, -25, -5, STEEL)
    for i in range(4):
        x = 80+i*6
        promo.block(x, x+5, 41, 55+i%2*3, -17, -10, (RED, HONEY, TEA, BLUE)[i])
        promo.block(x, x+5, 47, 50, -10, -9, WHITE)
    promo.block(78, 106, 41, 45, -10, -5, OAK)
    promo.block(-37, -22, 39, 53, -29, -27, LATTE)
    promo.block(-36, -23, 43, 46, -27, -26, GREEN)
    return [body, register, promo]


def hot_case():
    box, hot = Part('Heated display'), Part('Steamed buns and skewers')
    box.block(-30, 30, 0, 42, -27, -24, CHOC)
    for x in (-30, 27):
        box.block(x, x+3, 0, 42, -26, 1, INK)
    for y in (0, 18, 36):
        box.block(-30, 30, y, y+3, -27, 1, ALU)
        box.block(-27, 27, y+2, y+3, 1, 2, LIGHT)
    box.block(-30, 30, 39, 44, -27, 1, RED)
    for i in range(-2, 3):
        x = 10*i
        hot.lathe(x, -11, [(21, 4), (25, 5), (29, 2.5), (30, 1)], WHITE, 8)
        hot.block(x-1, x+1, 3, 16, -7, -6, HONEY)
        for h in (6, 11):
            hot.lathe(x, -11, [(h-2, 2), (h, 4), (h+2, 2)], ORANGE if i < 0 else LATTE, 6)
    for x in (-22, 21):
        box.block(x-1, x+1, 5, 35, 0, 1, ICE)
    box.block(-28, 28, 41, 42, 1, 2, HONEY)
    return [box, hot]


def back_bar():
    oven, cups = Part('Microwave and coffee service'), Part('Cups and pots')
    for x in (-78, 78):
        oven.block(x-32, x+32, 0, 60, -24, 0, STEEL)
        oven.block(x-32, x+32, 60, 63, -25, 2, WHITE)
    for y in (8, 34):
        oven.block(-103, -54, y, y+23, 0, 1, ALU)
        oven.block(-100, -66, y+3, y+20, 1, 2, INK)
        oven.block(-99, -69, y+17, y+18, 2, 3, STEEL)
        oven.block(-64, -58, y+14, y+18, 1, 2, LEAF)
    oven.block(54, 102, 9, 55, 0, 1, INK)
    oven.block(56, 100, 41, 52, 1, 2, CHOC)
    for x in (65, 89):
        oven.block(x-6, x+6, 44, 49, 2, 3, HONEY)
        oven.block(x-2, x+2, 34, 41, 1, 4, ALU)
        cups.lathe(x, 6, [(12, 5), (24, 7)], WHITE, 8)
        cups.lathe(x, 6, [(14, 6), (21, 7)], OAK, 8)
    for x in (-99, -86, -71, -58, 61, 76, 92):
        cups.lathe(x, -7, [(63, 4), (77, 6)], WHITE if x < 0 else RED, 8)
        cups.lathe(x, -7, [(76, 6.5), (78, 6.5)], INK, 8)
    return [oven, cups]


def aisle(right):
    rack, goods = Part('Gondola'), Part('Lunch and instant noodles' if right else 'Rice crackers and snacks')
    rack.block(-83, 83, 0, 1, -41, 6, SHADOW)
    rack.block(-80, 80, 0, 31, -41, -36, INK)
    rack.block(-80, 80, 0, 5, -36, 0, INK)
    for x in (-80, 76):
        rack.block(x, x+4, 0, 28, -36, 0.5, STEEL)
        rack.block(x, x+4, 28, 30, -41, 0, ALU)
    for row in range(2):
        y, z = 5+row*15, -row*19
        rack.block(-76, 76, y, y+4, z-19, z, BONE)
        rack.block(-76, 76, y, y+2, z, z+1, GREEN)
        for i in range(10):
            x = i*15-67.5
            tint = [RED, HONEY, LEAF, ORANGE, '865680', BLUE][(i//2 + 2*row + 2*int(right)) % 6]
            if right and row:
                goods.lathe(x, z-10, [(y+4, 4), (y+15, 7)], tint, 8)
                goods.lathe(x, z-10, [(y+14, 7.5), (y+16, 7.5)], WHITE, 8)
            elif right and i < 5:
                goods.prism([(x-7, y+4), (x+7, y+4), (x, y+16)], z-14, z-5, INK)
                goods.prism([(x-5, y+5), (x+5, y+5), (x, y+14)], z-5, z-4, WHITE)
                goods.block(x-2, x+2, y+4, y+9, z-4, z-3, GREEN if i < 3 else RED)
            elif right:
                goods.block(x-6, x+6, y+4, y+6, z-17, z-3, INK)
                goods.block(x-5, x+5, y+6, y+10, z-16, z-4, WHITE)
                goods.block(x-5, x, y+10, y+11, z-14, z-6, tint)
                goods.block(x+1, x+5, y+10, y+11, z-14, z-6, TEA)
            elif row == 0 and i < 6:
                goods.block(x-6, x+6, y+4, y+13, z-17, z-4, CHOC if i < 3 else RED)
                goods.block(x-4, x+4, y+6, y+11, z-4, z-3, HONEY)
                goods.block(x-4, x+4, y+13, y+14, z-14, z-7, LIGHT)
            else:
                goods.prism([(x-5, y+4), (x+5, y+4), (x+7, y+16), (x-7, y+16)], z-14, z-6, tint)
                goods.block(x-6, x+6, y+15, y+17, z-14, z-6, LIGHT)
                goods.block(x-3, x+3, y+8, y+12, z-6, z-5, WHITE)
                goods.block(x-2, x+2, y+9, y+10, z-5, z-4, WINE)
            if i % 2:
                rack.block(x-12, x-2, y-1, y+3, z+1, z+2, LIGHT)
                rack.block(x-10, x-6, y, y+1, z+2, z+3, WINE)
    return [rack, goods]


def painted_meshes(name, parts):
    # The Compatibility renderer on phones treats unlit vertex data as
    # display values. Use the same embedded sRGB palette in Blender and Godot.
    colors = dict.fromkeys(c for part in parts for c in part.colors)
    assert len(colors) <= 1024
    image = bpy.data.images.new(name+'_paint', width=32, height=32)
    pixels = [0, 0, 0, 1]*1024
    for i, color in enumerate(colors):
        colors[color] = ((i%32+.5)/32, (i//32+.5)/32)
        pixels[4*i:4*i+3] = [12.92*v if v <= .0031308 else 1.055*v**(1/2.4)-.055 for v in color[:3]]
    image.pixels[:] = pixels
    image.pack()
    material = bpy.data.materials.new(name + ' enamel and inventory')
    material.use_nodes = True
    material.use_backface_culling = True
    nodes = material.node_tree.nodes
    nodes.clear()
    out = nodes.new('ShaderNodeOutputMaterial')
    tex = nodes.new('ShaderNodeTexImage')
    tex.image = image
    tex.interpolation = 'Closest'
    material.node_tree.links.new(tex.outputs['Color'], out.inputs['Surface'])
    for part in parts:
        mesh = bpy.data.meshes.new(part.name)
        mesh.from_pydata([(x/24, -z/24, y/24) for x, y, z in part.points], [], part.faces)
        uv = mesh.uv_layers.new(name='Paint')
        for face, color in zip(mesh.polygons, part.colors):
            for index in face.loop_indices:
                uv.data[index].uv = colors[color]
        mesh.materials.append(material)
        mesh.update()
        obj = bpy.data.objects.new(part.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.select_set(True)


def build(out):
    recipes = {'fascia': fascia(), 'bakery': bakery(), 'cold_drinks': cooler(),
               'fridge_door': fridge_door(), 'checkout': till(), 'hot_case': hot_case(), 'back_bar': back_bar(),
               'dry_gondola': aisle(False), 'meal_gondola': aisle(True)}
    out.mkdir(parents=True, exist_ok=True)
    if any((out/(key+'.glb')).exists() for key in recipes):
        raise FileExistsError('Choose an empty destination, not the live art directory.')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for key, parts in recipes.items():
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.delete(use_global=False)
        painted_meshes(key, parts)
        bpy.ops.export_scene.gltf(filepath=str(out/(key+'.glb')), use_selection=True,
                                  export_animations=False, export_normals=False,
                                  export_vertex_color='NONE', export_texcoords=True,
                                  export_image_format='AUTO')


if __name__ == '__main__' and bpy.app.background and '--' in sys.argv:
    build(Path(sys.argv[sys.argv.index('--')+1]).resolve())
