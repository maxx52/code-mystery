"""Build the alchemy lesson artifact with Blender in background mode."""
from math import cos, sin, tau
from pathlib import Path
import bpy

OUT = Path(__file__).resolve().parents[2] / "assets/source/lesson_artifacts"
OUT.mkdir(parents=True, exist_ok=True)


def mat(name, rgb, metal=0, rough=.42, glow=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*rgb, 1)
    p.inputs['Metallic'].default_value = metal
    p.inputs['Roughness'].default_value = rough
    p.inputs['Emission Color'].default_value = (*rgb, 1)
    p.inputs['Emission Strength'].default_value = glow
    return m


def finish(name, material, bevel=0):
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(material)
    if bevel:
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        mod = obj.modifiers.new('Rounded edges', 'BEVEL')
        mod.width, mod.segments = bevel, 3
        obj.modifiers.new('Weighted normals', 'WEIGHTED_NORMAL')
    return obj


bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

iron = mat('Blackened iron', (.08, .075, .11), .78, .34)
gold = mat('Warm brass rim', (.66, .40, .10), .82, .28)
brew = mat('Alchemical brew', (.16, .92, .54), .08, .18, 1.9)
violet = mat('Arcane amethyst', (.55, .18, .95), .18, .22, 1.5)
paper = mat('Vellum pages', (.92, .74, .43), 0, .66)
wood = mat('Walnut table', (.25, .10, .04), 0, .55)

# Squashed cauldron body.
bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=.56, location=(0, 0, .34))
body = finish('Cauldron body', iron)
body.scale = (.92, .92, .74)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

# Heavy rim and glowing surface.
bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=8, location=(0, 0, .67),
                                 major_radius=.47, minor_radius=.065)
finish('Cauldron rim', gold)
bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=.43, depth=.035, location=(0, 0, .62))
finish('Glowing brew', brew)
for i, (x, z, s) in enumerate([(-.16, .68, .055), (.10, .70, .045), (.02, .66, .035)]):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=s, location=(x, 0, z))
    finish('Bubble %d' % (i + 1), brew)

# Three sturdy legs.
for i in range(3):
    a = i * tau / 3
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=.055, depth=.30,
                                        location=(cos(a) * .25, sin(a) * .25, .13))
    leg = finish('Cauldron leg %d' % (i + 1), iron)
    leg.rotation_euler.z = a

# Handle and two mount points.
bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=8, location=(0, 0, .48),
                                 major_radius=.61, minor_radius=.035, rotation=(0, 1.5708, 0))
finish('Iron handle', iron)
for side in (-1, 1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=.06,
                                         location=(0, side * .58, .55))
    finish('Handle mount', gold)

# Rune ring under the cauldron.
bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=8, location=(0, 0, .035),
                                 major_radius=.72, minor_radius=.025)
finish('Rune circle', violet)
for i in range(6):
    a = i * tau / 6
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=.055,
                                          location=(cos(a) * .60, sin(a) * .60, .05))
    finish('Rune shard %d' % (i + 1), violet)

# A small recipe book leaning on the base.
bpy.ops.mesh.primitive_cube_add(size=1, location=(.66, .12, .10))
book = finish('Recipe book', wood, .02)
book.scale = (.30, .22, .045)
book.rotation_euler.z = -.45
bpy.ops.mesh.primitive_cube_add(size=1, location=(.66, .12, .145))
pages = finish('Recipe pages', paper, .015)
pages.scale = (.27, .19, .028)
pages.rotation_euler.z = -.45

bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.context.scene.objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = bpy.context.scene.objects[0]
bpy.ops.export_scene.gltf(filepath=str(OUT / 'alchemy.glb'), export_format='GLB', export_apply=True)
print('ALCHEMY_ARTIFACT_EXPORTED', OUT / 'alchemy.glb')
