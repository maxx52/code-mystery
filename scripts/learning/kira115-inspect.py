"""Blender 5.3 --background --python scripts/learning/kira115-inspect.py"""
import bpy
from pathlib import Path
from collections import Counter
import subprocess
from tempfile import TemporaryDirectory


def inspect(source):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
    mesh = next(x for x in bpy.context.scene.objects if x.type == "MESH" and x.vertex_groups)
    arm = mesh.find_armature()
    print(source.name, len(arm.data.bones), len(mesh.data.vertices))
    for bone in arm.data.bones:
        if bone.name.endswith(("Thigh", "Shin", "Boot", "Toe", "Hips")):
            print(bone.name, bone.parent and bone.parent.name, bone.head_local)
    for level in range(10):
        vs = [v for v in mesh.data.vertices if v.co.x > 0 and level <= v.co.z * 10 < level + 1]
        weights = Counter()
        for v in vs:
            for g in v.groups:
                weights[mesh.vertex_groups[g.group].name] += g.weight
        if vs:
            print(level, len(vs), [round(f(v.co[i] for v in vs), 3) for i in range(3) for f in (min,max)],
                  {k:round(w/len(vs),3) for k,w in weights.items() if w > 0.01})
    for action in bpy.data.actions:
        curves = action.layers[0].strips[0].channelbags[0].fcurves
        moving = set()
        for c in curves:
            values = [p.co.y for p in c.keyframe_points]
            if max(values)-min(values)>0.0001:
                moving.add(c.data_path.split('"')[1] if '"' in c.data_path else c.data_path)
        print(action.name, action.frame_range, sorted(moving))


with TemporaryDirectory() as temp:
    current = Path("godot/assets/models/kira_star.glb")
    head = Path(temp)/"head.glb"
    head.write_bytes(subprocess.check_output(["git","show","e955e65:"+current.as_posix()]))
    for source in (current, head, Path("assets/source/kira-11.4.1/kira_star_114_working.glb")):
        inspect(source)
