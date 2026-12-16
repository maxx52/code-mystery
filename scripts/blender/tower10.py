"""Original clockwork heart and rotor for the Academy. Run in Blender 5."""
from pathlib import Path
import math
import bpy

dest = Path(__file__).resolve().parents[2] / "godot/assets/models/lesson_artifacts"
bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(name, rgb, metal):
    mat = bpy.data.materials.new(name)
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb,1)
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = .29
    mat.use_backface_culling = True
    return mat


brass = finish("Sun brass", (.97,.54,.07), .54)
enamel = finish("Indigo", (.068,.025,.23), .22)
aqua = finish("Glacial blue", (.035,.68,.94), .25)


def export(name):
    for mat in [brass, enamel, aqua]:
        group = [o for o in bpy.context.scene.objects if o.active_material == mat]
        if len(group) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in group:
            o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.join()
    bpy.ops.export_scene.gltf(filepath=str(dest/(name+".glb")),export_format="GLB",export_animations=False)


def rim(name, teeth, outer, inner, depth, material):
    points, faces = [], []
    n = teeth*4
    for i in range(n):
        angle = math.tau*i/n
        radius = outer if i%4 in [1,2] else outer*.84
        for r,y in [(inner,-depth),(radius,-depth),(radius,depth),(inner,depth)]:
            points.append((r*math.cos(angle),y,r*math.sin(angle)))
        for j in range(4):
            k = (j+1)%4
            faces.append((4*i+j,4*i+k,4*((i+1)%n)+k,4*((i+1)%n)+j))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points,[],faces)
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(material)
    mod = obj.modifiers.new("Polished edges","BEVEL")
    mod.width = .012
    mod.segments = 2
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


rim("Toothed wheel",14,.52,.33,.06,brass)
rim("Pinion",8,.17,.07,.095,enamel)
for i in range(6):
    a=math.tau*i/6
    bpy.ops.mesh.primitive_cube_add(size=1,location=(.23*math.cos(a),0,.23*math.sin(a)))
    beam=bpy.context.object
    beam.dimensions=(.25,.072,.062)
    beam.rotation_euler.y=-a
    beam.data.materials.append(brass)
export("rotor")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
# Cut a heart-shaped gemstone from five tapered cross-sections.
verts,faces=[],[]
n=36
for layer,(y,r) in enumerate([(-.32,.16),(-.21,.69),(0,1),(.21,.69),(.32,.16)]):
    for i in range(n):
        a=math.tau*i/n
        x=16*math.sin(a)**3
        z=13*math.cos(a)-5*math.cos(2*a)-2*math.cos(3*a)-math.cos(4*a)
        verts.append((x*r*.034,y,z*r*.034))
        if layer:
            k=(layer-1)*n
            j=(i+1)%n
            faces.append((k+i,k+j,k+j+n,k+i+n))
faces.extend([tuple(reversed(range(n))),tuple(range(4*n,5*n))])
mesh=bpy.data.meshes.new("Aurora gem")
mesh.from_pydata(verts,[],faces)
obj=bpy.data.objects.new("Aurora gem",mesh)
bpy.context.collection.objects.link(obj)
mesh.materials.append(aqua)
rim("Celestial dial",24,.91,.695,.05,brass)
for angle in [-.7,.7]:
    bpy.ops.mesh.primitive_torus_add(major_radius=.66,minor_radius=.025,major_segments=48,minor_segments=8,rotation=(math.pi/2,0,angle))
    bpy.context.object.data.materials.append(enamel)
for i in range(8):
    a=math.tau*i/8
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.076,location=(.735*math.cos(a),-.069,.735*math.sin(a)))
    bpy.context.object.data.materials.append(aqua)
export("function-parameters")
