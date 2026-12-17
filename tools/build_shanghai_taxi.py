"""Original Blender taxi and seated driver, in metres (nose along +X).

blender -b --factory-startup -P tools/build_shanghai_taxi.py -- /path/to/fresh-output

The body and person are separate editable exports. This does not replace the
hand-painted windshield plates, brand an actual operator, or generate a valid
registration. No external textures or car models.
"""
import argparse
from pathlib import Path
import sys

import bpy
from mathutils import Vector
from math import cos,sin

sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_shanghai_models import Part, PALETTE, material, clear, angles, PI

ROOT=Path(__file__).resolve().parents[1]
PALETTE.update(
    cab_teal="358c92", cab_light="70aeb1", cab_deep="214e5d", cab_pearl="c6d8d4",
    cab_trim="25323f", cab_chrome="94a9b2", tyre="202733", hub="637486",
    wind="75a9b3", cabin="343a48", upholstery="485363", dash_navy="192b3e",
    marker="fff5ab", panel_white="e6ecff", driver_hair="302d39", hair_rim="443e47", skin="c49476",
    warm_skin="d9a881", dark_skin="a37360", work_coat="a67645",
    work_lit="bb8953", work_shadow="76513c", work_trim="414858",
    shirt_d="556983", wheel="252935", seat_seam="7c7d84", cab_badge="e3c581",
)


def ellipsoid(part, col, centre, half, rings=12, sides=24):
    x,y,z=centre
    a,b,c=half
    bands=[]
    for i in range(rings+1):
        t=(i/rings-.5)*PI*.98
        bands.append([(x+a*cos(t)*cos(w),y+b*cos(t)*sin(w),z+c*sin(t)) for w in angles(sides)])
    part.loft(col,bands)


def shell_quad(part,colour,points):
    base=len(part.verts)
    part.verts.extend(points)
    part.faces.append(tuple(range(base,base+len(points))))
    part.colors.append(colour)


def softly(obj, keep=()):
    for poly in obj.data.polygons:
        if len(poly.vertices)==4 and obj.data.materials[poly.material_index].name not in keep:
            poly.use_smooth=True


def glass_material():
    mat=material("wind")
    mat.diffuse_color=(*mat.diffuse_color[:3],.34)
    bs=mat.node_tree.nodes["Principled BSDF"]
    bs.inputs["Alpha"].default_value=.28
    bs.inputs["Roughness"].default_value=.26
    mat.surface_render_method='BLENDED'


def text_label(name, message, loc, rotation, size, colour="cab_trim"):
    font=bpy.data.curves.new(name,"FONT")
    font.body=message
    font.size=size
    font.align_x="CENTER"
    font.align_y="CENTER"
    font.materials.append(material(colour))
    if any(ord(char)>127 for char in message):
        font.font=bpy.data.fonts.load(str(ROOT/"assets/art/ui/fonts/noto_sc.otf"))
    obj=bpy.data.objects.new(name,font)
    obj.location=loc
    obj.rotation_euler=rotation
    bpy.context.scene.collection.objects.link(obj)


def taxi():
    glass_material()
    # Rounded estate-saloon profile and a single fine pale fleet stripe.
    shape=[(-2.29,-.55),(-2.12,-.79),(-1.66,-.856),(1.52,-.865),(2.11,-.82),
           (2.32,-.56),(2.32,.56),(2.11,.82),(1.52,.865),(-1.66,.856),
           (-2.12,.79),(-2.29,.55)]
    p=Part("Painted_body")
    levels=[(.25,.91,'cab_trim'),(.35,.985,'cab_deep'),(.47,1.0,'cab_teal'),
            (.68,1.008,'cab_light'),(.733,1.0,'cab_teal'),(.86,.986,'cab_teal'),(.94,.942,'cab_teal')]
    p.loft(lambda i,j:levels[min(i,len(levels)-1)][2],
           [[(x*scale,y*scale,z) for x,y in shape] for z,scale,_ in levels])
    for sign in [-1,1]:
        y=sign*.859
        p.box('cab_pearl',-.02,y,.694,3.85,.029,.054)
        p.box('cab_chrome',-.02,y,.397,3.82,.032,.030)
        for x in [-1.16,-.24,.71]:
            p.box('cab_deep',x,y,.50,.013,.030,.35)
        for x in [-.91,.46]:
            p.box('cab_trim',x,y+sign*.014,.761,.215,.032,.052)
            p.box('cab_chrome',x,y+sign*.025,.77,.17,.021,.025)
        p.box('navy',-.05,y+sign*.016,.59,.63,.024,.065)
        p.box('cab_badge',-.05,y+sign*.032,.601,.36,.012,.031)
        p.box('cab_badge',(.83 if sign<0 else .86),sign*.863,.821,.148,.036,.021)
        for x in [-1.41,1.42]:
            p.beam('cab_deep',(x,sign*.857,.31),(x,sign*.882,.31),.377,40)
    p.box('cab_trim',2.269,0,.408,.123,1.20,.169)
    p.box('cab_chrome',2.322,0,.512,.044,1.25,.024)
    p.box('cab_trim',-2.245,0,.437,.127,1.19,.129)
    p.box('cab_chrome',-2.319,0,.515,.04,1.03,.035)
    p.box('navy',2.334,0,.53,.028,.335,.089)
    p.box('navy',-2.324,0,.537,.024,.335,.095)
    p.build()
    p=Part("Glazing_and_posts")
    front=[(.98,-.797,.98),(.98,.797,.98),(.52,.639,1.544),(.52,-.639,1.544)]
    back=[(-1.63,.738,.98),(-1.63,-.738,.98),(-1.19,-.635,1.552),(-1.19,.635,1.552)]
    for points in (front,back):
        shell_quad(p,'wind',points)
        for a,b in zip(points,points[1:]+points[:1]):
            p.beam('cab_chrome',a,b,.027,8)
    for side in [-1,1]:
        a=(.979,side*.796,.985)
        b=(.52,side*.640,1.544)
        c=(-1.195,side*.636,1.552)
        d=(-1.63,side*.737,.987)
        shell_quad(p,'wind',[a,b,c,d])
        for start,end in [(a,b),(b,c),(c,d),(d,a),((-.29,side*.778,.98),(-.30,side*.66,1.55)),
                          ((-1.34,side*.749,.99),(-1.09,side*.642,1.54))]:
            p.beam('cab_trim',start,end,.035,8)
        p.beam('cab_light',(.63,side*.805,1.02),(.77,side*.906,1.054),.057,12)
        ellipsoid(p,'cab_teal',(.769,side*.95,1.068),(.113,.092,.047),6,12)
        p.beam('cab_chrome',(-1.46,side*.755,1.004),(.837,side*.802,1.004),.021,8)
    p.build()
    p=Part("Roof_seats_and_meter")
    roof=[(-1.23,-.593),(-1.11,-.644),(.42,-.646),(.57,-.579),
          (.57,.579),(.42,.646),(-1.11,.644),(-1.23,.593)]
    p.loft("cab_pearl", [[(x*scale,y*scale,z) for x,y in roof] for z, scale in [(1.52,1.0),(1.59,.94),(1.611,.89)]])
    p.box('cab_trim',-.16,0,1.604,.52,.397,.088)
    p.box('marker',-.16,0,1.692,.48,.359,.126)
    for x in (-.97,.02):
        for y in (-.372,.372):
            p.box('upholstery',x+.089,y,.497,.50,.47,.16)
            if x<0 or y<0:
                p.box('cabin',x-.23,y,.49,.16,.43,.65)
                p.box('seat_seam',x-.304,y,1.021,.075,.32,.15)
    p.box('dash_navy',.783,0,.891,.314,1.40,.155)
    p.box('cab_trim',.70,.115,.995,.17,.254,.114)
    p.box('flare',.606,.115,1.027,.031,.195,.048)
    p.build()
    p=Part("Tires_and_trim")
    for x in [-1.41,1.42]:
        for sign in [-1,1]:
            p.beam('tyre',(x,sign*.76,.314),(x,sign*.931,.314),.314,36)
            p.beam('hub',(x,sign*.929,.314),(x,sign*.944,.314),.192,32)
            p.beam('cab_chrome',(x,sign*.946,.314),(x,sign*.953,.314),.128,24)
            for t in angles(5):
                p.box('cab_trim',x+.080*cos(t),sign*.954,.314+.08*sin(t),.042,.014,.043)
    for sign in [-1,1]:
        p.box('cab_chrome',2.248,sign*.532,.654,.118,.333,.154)
        p.box('panel_white',2.306,sign*.531,.666,.043,.278,.095)
        p.box('red',-2.23,sign*.536,.653,.09,.293,.116)
        p.box('flare',-2.29,sign*.536,.645,.034,.237,.047)
    p.build()
    # Two orientated roof labels; plates depict a fictional demonstration car.
    text_label("Taxi_roof_label_near","TAXI",(-.165,-.185,1.751),(PI*.5,0,0),.091)
    text_label("Taxi_roof_label_far","TAXI",(-.165,.185,1.751),(PI*.5,0,PI),.091)
    text_label("Fictional_plate_front","沪·TAXI", (2.352,0,.543),(PI*.5,0,PI*.5),.057,"panel_white")
    text_label("Fictional_plate_rear","沪·TAXI", (-2.347,0,.548),(PI*.5,0,-PI*.5),.057,"panel_white")


def driver():
    p=Part("Driver_seat_and_headrest")
    # The rear seat camera sees the stitched back of this seat, which also
    # occludes the driver's lap so it cannot float over a dashboard plate.
    rings=[]
    for z,x,w in [(0.44,-.21,.205),(.56,-.21,.237),(.84,-.24,.242),
                  (1.025,-.27,.200),(1.086,-.28,.157)]:
        rings.append([(x+.088*cos(t),w*sin(t),z) for t in angles(22)])
    p.loft('upholstery',rings)
    for sign in [-1,1]:
        p.beam('seat_seam',(-.292,sign*.16,.57),(-.32,sign*.17,.916),.005,6)
        p.beam('seat_seam',(-.32,sign*.17,.916),(-.34,sign*.138,1.034),.005,6)
    for u in [-.063,.063]:
        p.beam('cab_chrome',(-.269,u,1.073),(-.264,u,1.157),.013,8)
    ellipsoid(p,'cabin',(-.259,0,1.175),(.087,.141,.087),9,20)
    softly(p.build(),keep=('seat_seam',))
    # Original mustard jacket character likeness, seated feet down and hands
    # forward. Local origin is hips, facing the road along +X, never the camera.
    p=Part("Seated_driver_and_controls")
    ellipsoid(p,'work_trim',(.215,.0,.548),(.29,.229,.118),8)
    for sign in [-1,1]:
        y=sign*.122
        p.beam('work_trim',(.05,y,.567),(.37,y,.517),.109,14)
        p.beam('work_trim',(.36,y,.52),(.46,y,.278),.086,14)
        ellipsoid(p,'cabin',(.491,y,.222),(.123,.079,.045),6,16)
    torso=[(0,.669,.179,.256),(-.035,.84,.173,.243),(-.06,1.034,.144,.216),(-.025,1.133,.105,.099)]
    p.loft(lambda i,j: 'work_shadow' if 7<=j<=14 else 'work_coat',
           [[(x+a*cos(u),b*sin(u),z) for u in angles(20)] for x,z,a,b in torso])
    for sign in [-1,1]:
        p.beam('work_lit',(-.095,sign*.190,1.041),(.094,sign*.207,.872),.087,16)
        p.beam('work_coat',(.094,sign*.207,.872),(.391,sign*.146,.964),.059,16)
        p.beam('work_trim',(.329,sign*.149,.948),(.406,sign*.144,.966),.060,14)
        ellipsoid(p,'warm_skin',(.422,sign*.14,.982),(.060,.045,.043),7,16)
    p.beam('shirt_d',(-.077,0,1.067),(.081,0,1.079),.097,16)
    p.beam('dark_skin',(-.035,0,1.087),(-.019,0,1.171),.073,18)
    p.beam('seat_seam',(-.163,-.034,.893),(-.117,-.190,1.016),.008,6)
    p.beam('work_trim',(-.131,.210,1.06),(-.185,-.111,.744),.028,8)
    # Steering wheel in its oblique plane and the center hub, directly between hands.
    center=Vector((.456,0,.904))
    u=Vector((0,1,0))
    v=Vector((.33,0,.944))
    def ring(r):
        return [center+r*(u*cos(t)+v*sin(t)) for t in angles(36)]
    rim=ring(.146)
    for a,b in zip(rim,rim[1:]+rim[:1]):
        p.beam('wheel',a,b,.016,8)
    for i in [1,13,24]:
        p.beam('wheel',center,rim[i]*.88+center*.12,.011,6)
    p.beam('steel',center,(.651,0,.826),.033,10)
    p.beam('cab_trim',center,(.438,0,.899),.053,14)
    softly(p.build(),keep=('work_trim','wheel','seat_seam'))

    p=Part("Driver_head")
    ellipsoid(p,'skin',(.012,0,1.264),(.128,.101,.153),13,24)
    ellipsoid(p,'warm_skin',(.093,0,1.244),(.065,.087,.103),9,18)
    ellipsoid(p,'warm_skin',(.149,0,1.272),(.032,.029,.029),7,16)
    ellipsoid(p,'driver_hair',(-.008,0,1.357),(.129,.107,.085),11,24)
    ellipsoid(p,'driver_hair',(-.073,0,1.293),(.079,.096,.113),8,18)
    for i in range(5):
        y=-.064+i*.030
        p.beam('hair_rim',(-.123,y,1.338),(-.099,y-.024,1.394),.0075,7)
        p.beam('hair_rim',(-.099,y-.024,1.394),(-.049,y-.035,1.421),.0055,7)
    for side in (-1,1):
        ellipsoid(p,'skin',(-.001,side*.097,1.252),(.034,.019,.045),8,16)
        ellipsoid(p,'dark_skin',(.007,side*.108,1.248),(.015,.006,.022),5,12)
        p.beam('driver_hair',(.088,side*.089,1.293),(.117,side*.074,1.298),.009,8)
        p.beam('dash_navy',(.102,side*.088,1.281),(.122,side*.073,1.281),.005,8)
    softly(p.build())


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder",type=Path)
    out=p.parse_args(sys.argv[sys.argv.index("--")+1:]).folder
    if out.exists() and any(out.iterdir()):
        p.error("output must be a fresh directory")
    out.mkdir(parents=True,exist_ok=True)
    for name, recipe in [("shanghai_taxi",taxi),("seated_taxi_driver",driver)]:
        clear()
        recipe()
        bpy.ops.export_scene.gltf(filepath=str(out/(name+".glb")),export_format="GLB",
                                  export_yup=True,export_animations=False)


if __name__=="__main__":
    main()
