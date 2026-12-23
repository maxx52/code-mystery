"""Build the open-air archive, hinged folio and miniature flying volumes."""
import bpy, math, random, pathlib, shutil
from mathutils import Vector
root=pathlib.Path(__file__).resolve().parents[2]
rng=random.Random(12)
bpy.ops.wm.read_factory_settings(use_empty=True)
def material(key,color,shine=0):
    m=bpy.data.materials.new(key)
    m.use_nodes=True
    node=m.node_tree.nodes.get('Principled BSDF')
    rgba=[(int(color[i:i+2],16)/255)**2.2 for i in [0,2,4]]+[1]
    node.inputs['Base Color'].default_value=rgba
    if shine:
        node.inputs['Emission Color'].default_value=rgba
        node.inputs['Emission Strength'].default_value=shine
    return m
stone=material('Moonstone','a29bb6')
pale=material('Marble','e0d1b3')
wood=material('Rosewood','542743')
gold=material('Brass','efaf46')
paper=material('Parchment','ffe6b5')
aqua=material('Aether','46ffde',2)
lamp=material('Honey','ffac41',3)
inks=[material('Binding'+str(i),c) for i,c in enumerate(['126879','922c5a','393778','438765','cc593b'])]
def box(x,y,z,w,d,h,m,angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
    o=bpy.context.object
    o.scale=(w,d,h)
    o.rotation_euler.y=angle
    o.data.materials.append(m)
    return o
def cylinder(x,y,z,r,h,m):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=r,depth=h,location=(x,y,z))
    bpy.context.object.data.materials.append(m)
def merge(name):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj=bpy.context.object
    obj.name=name
    return obj
def export(name):
    path=root/'public/models'/f'{name}.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False)
    shutil.copyfile(path,root/'godot/assets/models/lesson_artifacts'/path.name)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
for side in [-1,1]:
    x=side*3.65
    box(x,-.45,1.53,.62,5.3,3.15,wood)
    for i in range(6):
        z=.25+.52*i
        box(x,-.45,z,.8,5.4,.07,gold)
        for j in range(26):
            h=rng.uniform(.31,.47)
            y=-3+j*.2
            box(x-side*.26,y,z+.04+h/2,.5,.18,h,rng.choice(inks))
            box(x-side*.52,y,z+h*.7,.028,.155,.035,gold)
    for y in [-3.35,2.7]:
        x1=side*2.85
        cylinder(x1,y,1.56,.24,3.5,stone)
        for z,r,h,m in [(.14,.41,.38,pale),(.42,.31,.12,gold),(3.22,.31,.13,gold),(3.45,.42,.3,pale)]:
            cylinder(x1,y,z,r,h,m)
        cylinder(x1,y,3.94,.19,.68,lamp)
        cylinder(x1,y,4.32,.29,.12,gold)
    x2=side*2.14
    box(x2,-.4,.92,1.25,2,.15,wood)
    for dx in [-.5,.5]:
        for y in [-1.22,.42]:
            box(x2+dx,y,.43,.12,.12,1,gold)
    for i in range(3):
        box(x2,-.8,1.06+i*.14,.55,.72,.135,inks[i])
    cylinder(x2,.22,1.32,.07,.63,gold)
    cylinder(x2,.22,1.72,.17,.34,lamp)
for y in [-3.35,2.7]:
    for j in range(19):
        a=(j+.5)*math.pi/19
        box(math.cos(a)*2.85,y,3.52+math.sin(a)*2.85,.506,.49,.44,gold if j==9 else pale,math.pi/2-a)
for z,r,h,m in [(.13,.88,.34,stone),(.34,.71,.12,gold),(.75,.49,.8,wood),(1.2,.72,.16,pale),(1.32,.68,.08,aqua)]:
    cylinder(0,0,z,r,h,m)
merge('Gallery')
export('library-gallery')
for side in [1,-1]:
    box(side*.41,0,0,.82,1.04,.075,inks[2])
    box(side*.41,0,.08,.77,.99,.1,paper)
    for i in range(6):
        box(side*.4,-.33+i*.126,.135,.53,.024,.01,gold)
    for y in [-.48,.48]:
        box(side*.41,y,-.04,.82,.07,.025,gold)
    box(side*.4,0,-.055,.23,.23,.03,aqua)
    if side==1:
        right=merge('RightLeaf')
        right.hide_set(True)
merge('LeftLeaf')
right.hide_set(False)
export('magic-library')
