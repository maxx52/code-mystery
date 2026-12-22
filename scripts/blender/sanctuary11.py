"""Original miniature garden and gilded codex. Run with Blender in background."""
import bpy as b
from pathlib import Path
from math import sin,cos,pi
from shutil import copyfile
root=Path(__file__).resolve().parents[2]
b.ops.wm.read_factory_settings(use_empty=True)
colors={}
def part(kind,x,y,z,w,d,h,color,angle=0):
    if kind=='ball':
        b.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=.5)
        b.ops.object.shade_smooth()
    elif kind=='box': b.ops.mesh.primitive_cube_add(size=1)
    else: b.ops.mesh.primitive_cone_add(vertices=16,radius1=.5,radius2=.5 if kind=='drum' else 0,depth=1)
    o=b.context.object
    o.location=x,y,z
    o.scale=w,d,h
    o.rotation_euler.y=angle
    if color not in colors:
        m=b.data.materials.new(color)
        m.diffuse_color=[(v/255)**2.2 for v in bytes.fromhex(color)]+[1]
        m.use_nodes=True
        m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=m.diffuse_color
        colors[color]=m
    o.data.materials.append(colors[color])
def export(name):
    b.ops.object.select_all(action='SELECT')
    b.ops.object.join()
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    p=root/'public/models'/f'{name}.glb'
    b.ops.export_scene.gltf(filepath=str(p),export_format='GLB',export_animations=False)
    copyfile(p,root/'godot/assets/models/lesson_artifacts'/p.name)
    b.ops.object.delete()
gold,cream,blue,wood,leaf='ffbf42','fff3cb','34518d','85452d','299e77'
for s in [-1,1]:
    for z,col,w in [(0,blue,.83),(.04,gold,.81),(.10,cream,.77)]:
        part('box',s*.39,0,z,w,1.14,.085,col,-s*.22)
    for i in range(5): part('box',s*.39,i*.15-.3,.15,.46,.025,.013,wood,-s*.22)
part('ball',0,0,.12,.17,.22,.17,gold)
export('creature-sanctuary')
part('drum',0,0,.45,1.1,1.1,.9,blue)
for z in [.18,.87]:part('drum',0,0,z,1.45,1.45,.14,gold)
part('ball',0,2.4,.09,3,1.9,.18,'37caca')
for i in range(6):part('box',0,-1-i*.55,.08,1.65,.5,.09,cream)
for s in [-1,1]:
    x=s*2.7
    part('drum',x,1.8,.65,1.65,1.65,1.3,cream)
    part('cone',x,1.8,1.85,2.3,2.3,1.6,blue)
    part('ball',x,1,.46,.74,.27,1.16,wood)
    part('drum',s*1.35,-3,1.45,.24,.24,2.9,blue)
    part('ball',s*1.35,-3,2.98,.44,.44,.44,gold)
    part('drum',s*3.6,-2,1,.31,.31,2,wood)
    for h in [1.7,2.35,2.95]:part('ball',s*3.6,-2,h,1.8-h*.2,1.4,1.25,leaf)
    for i in range(9):
        part('box',s*4,i*.65-2.6,.47,.13,.13,.94,wood)
        part('ball',s*3.65,i*.6-2.4,.24,.32,.32,.43,leaf)
        part('ball',s*3.65,i*.6-2.4,.5,.25,.25,.25,[gold,'ff67a6'][i%2])
    for h in [.33,.74]:part('box',s*4,0,h,.1,5.3,.09,wood)
    part('drum',s*1.72,-1.45,.24,.74,.74,.44,wood)
    part('ball',s*1.72,-1.45,.44,.7,.7,.21,gold)
for i in range(15):
    a=pi*i/14
    part('ball',1.35*cos(a),-3,2.9+sin(a),.34,.34,.34,gold if i%2 else '59f3dd')
export('sanctuary-garden')
for species,c in [('foal',cream),('drake','33b998'),('firebird','ee5031')]:
    part('ball',0,0,.72,.86,1.18,1,c)
    part('ball',0,-.43,1.31,.92,.87,.9,c)
    part('ball',0,-.82,1.17,.59,.56,.39,gold if species=='firebird' else 'ffb694')
    for s in [-1,1]:
        part('ball',s*.24,-.80,1.42,.156,.13,.21,'172039')
        part('ball',s*.24,-.86,1.46,.06,.04,.06,cream)
        for y in ([-.27,.28] if species!='firebird' else [0]):
            part('ball',s*.25,y,.31,.26,.29,.62,c)
            part('ball',s*.25,y-.06,.127,.29,.4,.21,gold)
        if species!='firebird':part('cone',s*.29,-.39,1.78,.24,.24,.54,c,s*.29)
        if species!='foal':
            for j in range(4):part('ball',s*(.55+j*.085),j*.16,1.04-j*.08,.32,.29,1.07,gold if j%2 else c,s*.82)
    if species=='foal':part('cone',0,-.63,1.92,.22,.22,.76,gold)
    for j in range(6):
        part('ball',0,.44+j*.12,.72+j*j*.018,.31-j*.03,.36,.33,'ae64cb' if species=='foal' else c)
        part('ball',0,-.42+j*.12,1.73-j*j*.027,.26,.29,.24,'ae64cb' if species=='foal' else gold)
    export('sanctuary-'+species)
