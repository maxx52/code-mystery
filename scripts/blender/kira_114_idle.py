"""Run in Blender background with --factory-startup --python-exit-code 1.
Bake only Idle rotation samples. Keep all other GLB data, materials, skin
bindings and clips verbatim instead of round-tripping unrelated data.
"""
import json
import math
from pathlib import Path
import struct
import bpy
from mathutils import Euler, Quaternion

ROOT = Path(__file__).resolve().parents[2]
src = ROOT / "godot/assets/models/kira_star.glb"
dst = ROOT / "assets/source/kira-11.4.1/kira_star_114_working.glb"
dst.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src))
rig = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
assert len(rig.pose.bones) == 29
raw = src.read_bytes()
size = struct.unpack_from("<I", raw, 12)[0]
doc = json.loads(raw[20:20+size])
data = bytearray(raw[28+size:])
idle = next(a for a in doc["animations"] if a["name"] == "Idle")
frames = 144


def append(rows, kind):
    start = len(data)
    for row in rows:
        data.extend(struct.pack("<" + "f" * len(row), *row))
    view = len(doc["bufferViews"])
    doc["bufferViews"].append(dict(buffer=0, byteLength=len(data)-start, byteOffset=start))
    entry = dict(bufferView=view, componentType=5126, count=len(rows), type=kind)
    if kind == "SCALAR":
        entry.update(min=[0], max=[6])
    doc["accessors"].append(entry)
    return len(doc["accessors"]) - 1


def angles(name, phase):
    side = -1 if name.startswith("Left") else 1
    breath = math.sin(phase * 2)
    if name == "Head":
        return (1.6 * breath, 3 * math.sin(phase), 0)
    if name == "Hips":
        return (0, 0, 0.8 * math.sin(phase))
    if name.endswith("Arm"):
        return (-5, 0, -side * (35 + 0.7 * breath))
    if name.endswith("Forearm"):
        return (-32 + breath, 0, side * 0.5)
    if name.endswith(("Thumb", "Index", "Middle", "Ring", "Pinky")):
        return (6 + breath, 0, 0)
    return None


clock = append([(i / 24,) for i in range(frames + 1)], "SCALAR")
changed = set()
for channel in idle["channels"]:
    target = channel["target"]
    bone = doc["nodes"][target["node"]]["name"]
    if target["path"] != "rotation" or angles(bone, 0) is None:
        continue
    pb = rig.pose.bones[bone]
    sampler = idle["samplers"][channel["sampler"]]
    entry = doc["accessors"][sampler["output"]]
    view = doc["bufferViews"][entry["bufferView"]]
    x, y, z, w = struct.unpack_from("<4f", data, view.get("byteOffset", 0) + entry.get("byteOffset", 0))
    rest = Quaternion((w, x, y, z))
    keys = []
    for frame in range(frames):
        degrees = angles(bone, math.tau * frame / frames)
        pb.rotation_quaternion = Euler(tuple(map(math.radians, degrees)), "YXZ").to_quaternion()
        q = (rest @ pb.rotation_quaternion).normalized()
        keys.append((q.x, q.y, q.z, q.w))
    keys.append(keys[0])
    sampler.update(input=clock, output=append(keys, "VEC4"), interpolation="LINEAR")
    changed.add(bone)
assert len(changed) == 16, changed
doc["buffers"][0]["byteLength"] = len(data)
header = json.dumps(doc, separators=(",", ":")).encode()
header += b" " * (-len(header) % 4)
dst.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 28+len(header)+len(data), len(header), b"JSON")
                + header + struct.pack("<I4s", len(data), b"BIN\0") + data)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(dst))
assert len(bpy.data.actions) == len(doc["animations"])
print("PASS", dst, sorted(changed))
