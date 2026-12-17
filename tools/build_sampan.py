"""Bake an open, painted Suzhou sampan. Blender background mode -- OUTPUT.glb PAINT.png."""
from pathlib import Path
import math
import sys
import bpy

W,H=256,128

class Builder:
    def __init__(self,name):
        self.name=name
        self.points=[]
        self.faces=[]
        self.mapping=[]

    def face(self,coords,uv):
        i=len(self.points)
        self.points.extend((x,-z,y) for x,y,z in coords)
        self.faces.append(tuple(range(i,i+len(coords))))
        self.mapping.append(tuple(((u+.5)/W,1-(v+.5)/H) for u,v in uv))

    def quad(self,coords,rect):
        u,v,U,V=rect
        self.face(coords,[(u,V),(U,V),(U,v),(u,v)])

    def block(self,x,X,y,Y,z,Z,band):
        r=(1,band+2,159,band+18)
        self.quad([(x,y,Z),(X,y,Z),(X,Y,Z),(x,Y,Z)],r)
        self.quad([(X,y,z),(x,y,z),(x,Y,z),(X,Y,z)],r)
        self.quad([(x,Y,z),(x,Y,Z),(X,Y,Z),(X,Y,z)],r)
        self.quad([(x,y,z),(X,y,z),(X,y,Z),(x,y,Z)],r)
        self.quad([(x,y,z),(x,y,Z),(x,Y,Z),(x,Y,z)],(0,band+2,28,band+18))
        self.quad([(X,y,Z),(X,y,z),(X,Y,z),(X,Y,Z)],(136,band+2,164,band+18))

    def finish(self, material):
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points,[],self.faces)
        mesh.update()
        layer=mesh.uv_layers.new(name='Hand painted UV')
        for face,coords in zip(mesh.polygons,self.mapping):
            for loop,uv in zip(face.loop_indices,coords):
                layer.data[loop].uv=uv
        mesh.materials.append(material)
        obj=bpy.data.objects.new(self.name,mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def make(paint):
    mat=bpy.data.materials.new("Sampan • original plank painting")
    mat.use_nodes=True
    mat.use_backface_culling=False
    nodes=mat.node_tree.nodes
    nodes.clear()
    sampler=nodes.new("ShaderNodeTexImage")
    sampler.interpolation='Closest'
    sampler.image=bpy.data.images.load(str(paint))
    sampler.image.pack()
    mat.node_tree.links.new(sampler.outputs['Color'],nodes.new("ShaderNodeOutputMaterial").inputs['Surface'])
    shell=Builder("01 Carved hollow hull")
    inner=Builder("02 Oiled interior")
    rim=Builder("03 Gunwales and stems")
    floor=Builder("04 Floorboards and seats")
    brace=Builder("05 Pegs and brackets")
    section=[]
    for i in range(27):
        t=i/26
        x=(t-.5)*6.84
        run=abs(t*2-1)
        width=.81*(.075+.925*math.sqrt(max(0,1-run**3)))
        y=.70+.64*run**4
        bottom=-.14+.68*run**5
        u=1+t*164.5
        section.append((x,width,y,bottom,u))

    for a,b in zip(section,section[1:]):
        x,w,y,bottom,u=a
        X,Wd,Y,B,U=b
        for sign in (-1,1):
            points1=[(x,bottom,.56*w*sign),(x,bottom+(y-bottom)*.22,.81*w*sign),
                     (x,bottom+(y-bottom)*.58,.95*w*sign),(x,y,w*sign)]
            points2=[(X,B,.56*Wd*sign),(X,B+(Y-B)*.22,.81*Wd*sign),
                     (X,B+(Y-B)*.58,.95*Wd*sign),(X,Y,Wd*sign)]
            levels=(47,37,20,1)
            for i in range(3):
                shell.face([points1[i],points2[i],points2[i+1],points1[i+1]],
                           [(u,levels[i]),(U,levels[i]),(U,levels[i+1]),(u,levels[i+1])])
            # The interior slopes toward inset floor panels, making depth
            # visible from the district's higher camera, not just in side view.
            z=(w*.42)*sign
            Z=(Wd*.42)*sign
            low=max(.12,bottom+.10)
            Low=max(.12,B+.10)
            inner.face([(x,low,z),(X,Low,Z),(X,Y-.05,(Wd-.04)*sign),(x,y-.05,(w-.04)*sign)],
                       [(u,73),(U,73),(U,54),(u,54)])
            rim.quad([(x,y,(w-.06)*sign),(X,Y,(Wd-.06)*sign),(X,Y+.013,(Wd+.014)*sign),(x,y+.013,(w+.014)*sign)],
                     (u,76,U,86))
            rim.quad([(x,y-.074,(w+.018)*sign),(X,Y-.074,(Wd+.018)*sign),(X,Y+.013,(Wd+.014)*sign),(x,y+.013,(w+.014)*sign)],
                     (u,84,U,93))
        shell.quad([(x,bottom,w*.56),(X,B,Wd*.56),(X,B,-Wd*.56),(x,bottom,-w*.56)],(u,103,U,120))
        inner.quad([(x,max(.105,bottom+.08),w*.47),(X,max(.105,B+.08),Wd*.47),
                    (X,max(.105,B+.08),-Wd*.47),(x,max(.105,bottom+.08),-w*.47)],(u,95,U,117))
    for x in (-3.29,3.29):
        rim.block(x-.055,x+.055,.46,1.21,-.092,.092,100)
    # Backrests are deliberately absent: the learner must see Tao and the fish.
    for x in (-2.16,-1.06,.04,1.15,2.25):
        width=.68 if abs(x)>2 else .74
        floor.block(x-.158,x+.158,.36,.421,-width,width,76)
        for z in (-width+.13,width-.13):
            brace.block(x-.105,x+.105,.20,.36,z-.06,z+.06,100)
            brace.block(x-.043,x+.042,.418,.425,z-.035,z+.035,100)
    for x in (-2.7,2.7):
        floor.block(x-.17,x+.17,.48,.532,-.37,.37,76)
        for z in (-.26,.26):
            brace.block(x-.035,x+.035,.510,.62,z-.035,z+.035,100)
    return [part.finish(mat) for part in (shell,inner,rim,floor,brace)]


def main(dest,paint):
    if dest.exists():
        raise FileExistsError("Choose a new output path to preserve previous edits")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for obj in make(paint):
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(dest),use_selection=True,
                             export_animations=False,export_normals=False,
                             export_image_format='AUTO',export_texcoords=True,
                             export_vertex_color='NONE')


if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:]
    main(*(Path(a).resolve() for a in args))
