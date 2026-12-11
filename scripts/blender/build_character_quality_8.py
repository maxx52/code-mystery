"""Build standalone, rigged, original character candidates for CODE MYSTERY.

Outputs stay outside the live game model paths. Run with Blender 5.x:
  blender --background --python scripts/blender/build_character_quality_8.py
"""
from __future__ import annotations

import math
import random
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets" / "source" / "character-quality-8"
GODOT = ROOT / "godot" / "assets" / "models" / "character_candidates"
random.seed(80421)


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for data in (bpy.data.meshes, bpy.data.curves, bpy.data.armatures, bpy.data.materials, bpy.data.images, bpy.data.actions):
        for item in list(data):
            if item.users == 0:
                data.remove(item)


def paint_material(name, color, roughness=0.55, metallic=0.0, pattern="cloth"):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = (*color, 1)
    mat.roughness = roughness
    mat.metallic = metallic
    nodes = mat.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    img = bpy.data.images.new(name + " Albedo", width=128, height=128, alpha=True)
    pixels = []
    for y in range(128):
        for x in range(128):
            noise = (random.random() - 0.5) * (0.035 if pattern != "scales" else 0.02)
            if pattern == "scales":
                row = y // 9
                stagger = 5 if row % 2 else 0
                dx = (x + stagger) % 10 - 5
                dy = y % 9 - 4.5
                motif = 0.08 if dx * dx / 25 + dy * dy / 20 < 0.36 else -0.025
            elif pattern == "weave":
                motif = 0.028 if (x + y) % 8 == 0 else 0.0
            elif pattern == "velvet":
                motif = 0.025 * math.sin(y * 0.18) + 0.012 * math.cos(x * 0.11)
            else:
                motif = 0.0
            pixels.extend((max(0, min(1, color[0] + motif + noise)),
                           max(0, min(1, color[1] + motif + noise)),
                           max(0, min(1, color[2] + motif + noise)), 1.0))
    img.pixels.foreach_set(pixels)
    img.pack()
    tex = nodes.new("ShaderNodeTexImage")
    tex.name = name + " hand-painted detail"
    tex.image = img
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    return mat


def mesh_object(name, verts, faces, material, uvs=None):
    mesh = bpy.data.meshes.new(name + " quad mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material)
    if uvs:
        layer = mesh.uv_layers.new(name="UVMap")
        for poly, face_uv in zip(mesh.polygons, uvs):
            for li, uv in zip(poly.loop_indices, face_uv):
                layer.data[li].uv = uv
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for poly in mesh.polygons:
        poly.use_smooth = True
    return obj


def loft(name, rings, material, sides=32, phase=0.0, bone=None):
    verts, faces, uvs = [], [], []
    for row, (cx, cy, z, rx, ry, flare) in enumerate(rings):
        for side in range(sides):
            a = math.tau * side / sides
            fold = 1.0 + flare * math.cos(8 * a + phase)
            verts.append((cx + rx * fold * math.cos(a), cy + ry * fold * math.sin(a), z))
    for row in range(len(rings) - 1):
        for side in range(sides):
            a, b = row * sides + side, row * sides + (side + 1) % sides
            c, d = (row + 1) * sides + (side + 1) % sides, (row + 1) * sides + side
            faces.append((a, b, c, d))
            uvs.append(((side / sides, row / (len(rings) - 1)),
                        ((side + 1) / sides, row / (len(rings) - 1)),
                        ((side + 1) / sides, (row + 1) / (len(rings) - 1)),
                        (side / sides, (row + 1) / (len(rings) - 1))))
    faces.extend((tuple(reversed(range(sides))), tuple((len(rings) - 1) * sides + i for i in range(sides))))
    uvs.extend((tuple((0.5 + 0.48 * math.cos(math.tau * i / sides), 0.5 + 0.48 * math.sin(math.tau * i / sides)) for i in reversed(range(sides))),
                tuple((0.5 + 0.48 * math.cos(math.tau * i / sides), 0.5 + 0.48 * math.sin(math.tau * i / sides)) for i in range(sides))))
    return mesh_object(name, verts, faces, material, uvs)


def tube(name, points, material, sides=10, bone=None):
    # Each point is (x,y,z,radius); a transported frame keeps the strand rounded.
    path = [Vector(p[:3]) for p in points]
    verts, faces, uvs = [], [], []
    for i, point in enumerate(path):
        tangent = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        ref = Vector((0, 0, 1)) if abs(tangent.z) < 0.92 else Vector((0, 1, 0))
        u = tangent.cross(ref).normalized()
        v = tangent.cross(u).normalized()
        radius = points[i][3]
        for side in range(sides):
            a = math.tau * side / sides
            pos = point + radius * (math.cos(a) * u + math.sin(a) * v)
            verts.append(tuple(pos))
    for row in range(len(path) - 1):
        for side in range(sides):
            a, b = row * sides + side, row * sides + (side + 1) % sides
            c, d = (row + 1) * sides + (side + 1) % sides, (row + 1) * sides + side
            faces.append((a, b, c, d))
            uvs.append(((side / sides, row / (len(path) - 1)),
                        ((side + 1) / sides, row / (len(path) - 1)),
                        ((side + 1) / sides, (row + 1) / (len(path) - 1)),
                        (side / sides, (row + 1) / (len(path) - 1))))
    return mesh_object(name, verts, faces, material, uvs)


def sphere(name, loc, scale, material, seg=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def create_armature(name, bones):
    arm_data = bpy.data.armatures.new(name + " skeleton")
    arm = bpy.data.objects.new(name + " Rig", arm_data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for bone_name, head, tail, parent in bones:
        b = arm_data.edit_bones.new(bone_name)
        b.head, b.tail = head, tail
        if parent:
            b.parent = arm_data.edit_bones[parent]
            b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.select_set(False)
    return arm


def bind(objects, arm, bone_weights):
    for obj, weights in zip(objects, bone_weights):
        if obj.type != "MESH":
            continue
        modifier = obj.modifiers.new("Deformation Skeleton", "ARMATURE")
        modifier.object = arm
        modifier.use_vertex_groups = True
        for bone_name, weight in weights.items():
            if weight <= 0:
                continue
            group = obj.vertex_groups.get(bone_name) or obj.vertex_groups.new(name=bone_name)
            group.add(list(range(len(obj.data.vertices))), float(weight), "REPLACE")
        obj.parent = arm
        obj.matrix_parent_inverse = arm.matrix_world.inverted()


def make_action(arm, name, frames):
    bpy.context.view_layer.objects.active = arm
    arm.animation_data_create()
    arm.animation_data.action = bpy.data.actions.new(name)
    # Key neutral values for every animated channel on every action frame.
    # Without these keys glTF holds the first non-zero pose across an entire
    # clip (notably Jump/Interact and the expressive Pixel clips).
    channels = {channel for _, poses in frames for channel in poses}
    for frame, poses in frames:
        for channel in channels:
            value = poses.get(channel)
            if channel.startswith("scale:"):
                bone_name = channel.split(":", 1)[1]
                bone = arm.pose.bones.get(bone_name)
                if bone is None:
                    continue
                bone.scale = value if value is not None else Vector((1, 1, 1))
                bone.keyframe_insert("scale", frame=frame, group=bone_name)
                continue
            bone_name, rotation = channel, value
            bone = arm.pose.bones.get(bone_name)
            if bone is None:
                continue
            bone.rotation_mode = "XYZ"
            bone.rotation_euler = rotation if rotation is not None else (0, 0, 0)
            bone.keyframe_insert("rotation_euler", frame=frame, group=bone_name)
    return arm.animation_data.action


def merge_by_material(arm):
    groups={}
    for obj in arm.children_recursive:
        if obj.type == "MESH" and obj.data.materials:
            groups.setdefault(obj.data.materials[0].name, []).append(obj)
    for material_name, objects in groups.items():
        if len(objects) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active=objects[0]
        bpy.ops.object.join()
        objects[0].name=material_name + " mesh"


def build_heroine():
    mats = {
        "skin": paint_material("Kira • warm peach", (.72, .42, .29), .62),
        "blush": paint_material("Kira • rose blush", (.72, .27, .23), .68),
        "hair": paint_material("Kira • chestnut satin", (.20, .066, .035), .42, pattern="velvet"),
        "robe": paint_material("Kira • amethyst velvet", (.24, .10, .48), .66, pattern="velvet"),
        "robe2": paint_material("Kira • lilac lining", (.55, .34, .78), .62, pattern="weave"),
        "gold": paint_material("Kira • warm gold thread", (.86, .54, .12), .28, .62, "weave"),
        "leather": paint_material("Kira • plum leather", (.17, .055, .20), .48, .05),
        "white": paint_material("Kira • eye ivory", (.96, .91, .80), .3),
        "iris": paint_material("Kira • hazel iris", (.35, .15, .06), .32),
        "pupil": paint_material("Kira • deep pupil", (.018, .012, .023), .22),
        "gem": paint_material("Kira • moonstone", (.20, .82, .93), .18, .38),
    }
    o, w = [], []
    def add(obj, *weights):
        o.append(obj); w.append(dict(weights) if weights else {"Hips": 1})
        return obj
    # Anatomy under the tailored robe: ring-built, smooth quad surfaces.
    add(loft("Kira • fitted tunic", [(0,0,.78,.18,.12,0),(0,0,.88,.25,.145,0),(0,0,1.02,.20,.13,0),(0,0,1.16,.22,.14,0),(0,0,1.31,.32,.16,0),(0,0,1.39,.26,.14,0)], mats["robe"], 40), ("Hips",.35), ("Spine",.4), ("Chest",.25))
    add(loft("Kira • pleated travelling skirt", [(0,0,.39,.45,.32,.11),(0,0,.43,.48,.34,.10),(0,0,.60,.37,.27,.08),(0,0,.78,.27,.20,.03),(0,0,.88,.25,.18,0)], mats["robe"], 48, .6), ("Hips",.7), ("Skirt.L",.15), ("Skirt.R",.15))
    add(loft("Kira • gold hem piping", [(0,0,.405,.479,.341,.11),(0,0,.425,.482,.343,.11)], mats["gold"], 48, .6), ("Hips",.7), ("Skirt.L",.15), ("Skirt.R",.15))
    add(loft("Kira • collar", [(0,0,1.35,.17,.13,0),(0,0,1.44,.14,.12,0)], mats["gold"], 32), ("Chest",.7), ("Neck",.3))
    add(loft("Kira • neck", [(0,0,1.39,.085,.075,0),(0,0,1.53,.08,.07,0)], mats["skin"], 24), ("Neck",1))
    add(loft("Kira • face", [(0,-.015,1.49,.07,.07,0),(0,-.01,1.53,.13,.115,0),(0,0,1.61,.17,.15,0),(0,.005,1.72,.17,.15,0),(0,.015,1.83,.12,.12,0),(0,.02,1.87,.03,.04,0)], mats["skin"], 36), ("Head",1))
    # Long swept hair crown, back fall, side locks and fine strands.
    add(loft("Kira • swept hair cap", [(0,.02,1.72,.18,.16,.03),(0,.025,1.78,.19,.16,.04),(0,.02,1.84,.17,.145,.05),(0,.02,1.89,.12,.11,.04),(0,.02,1.92,.025,.025,0)], mats["hair"], 36), ("Head",1))
    add(loft("Kira • hair mantle", [(0,.105,1.12,.22,.12,.03),(0,.10,1.32,.19,.12,.04),(0,.075,1.52,.17,.13,.02),(0,.035,1.69,.13,.12,.02)], mats["hair"], 32), ("Head",.55), ("Chest",.25), ("Spine",.2))
    for side in (-1,1):
        add(tube(f"Kira • curled lock {side}", [(side*.13,-.005,1.76,.075),(side*.19,-.015,1.64,.065),(side*.22,-.045,1.48,.052),(side*.18,-.07,1.39,.035),(side*.13,-.075,1.42,.012)], mats["hair"], 12), ("Head",1))
        # ears, layered eyes, iris, pupil, two soft catchlights and brows.
        add(sphere(f"Kira • ear {side}",(side*.17,-.005,1.63),(.045,.035,.075),mats["skin"]), ("Head",1))
        add(sphere(f"Kira • eye white {side}",(side*.071,-.142,1.665),(.050,.027,.067),mats["white"]), ("Head",1))
        add(sphere(f"Kira • iris {side}",(side*.071,-.166,1.666),(.027,.014,.042),mats["iris"]), ("Head",1))
        add(sphere(f"Kira • pupil {side}",(side*.071,-.178,1.667),(.014,.010,.030),mats["pupil"]), ("Head",1))
        add(sphere(f"Kira • eye sparkle {side}",(side*.062,-.188,1.69),(.009,.006,.012),mats["white"],12,8), ("Head",1))
        add(tube(f"Kira • brow {side}",[(side*.025,-.155,1.744,.016),(side*.07,-.16,1.755,.019),(side*.12,-.145,1.743,.012)],mats["hair"],8), ("Head",1))
        add(sphere(f"Kira • soft cheek {side}",(side*.105,-.145,1.59),(.028,.009,.014),mats["blush"],16,10), ("Head",1))
    add(sphere("Kira • nose",(0,-.169,1.615),(.024,.022,.030),mats["skin"],16,12), ("Head",1))
    add(tube("Kira • smile",[(-.033,-.152,1.565,.008),(0,-.163,1.55,.010),(.034,-.152,1.565,.008)],mats["leather"],8), ("Head",1))
    # Articulated sleeves, cuffs and hands; independent elbow segments prevent robe shear.
    for side, suffix in [(-1,"L"),(1,"R")]:
        add(tube(f"Kira • upper sleeve {suffix}",[(side*.23,0,1.33,.115),(side*.30,-.015,1.24,.105),(side*.34,-.03,1.13,.09)],mats["robe2"],20), (f"UpperArm.{suffix}",1))
        add(tube(f"Kira • lower sleeve {suffix}",[(side*.34,-.03,1.13,.09),(side*.37,-.06,1.02,.085),(side*.38,-.085,.94,.068)],mats["robe"],20), (f"Forearm.{suffix}",1))
        add(tube(f"Kira • cuff braid {suffix}",[(side*.378,-.082,.95,.072),(side*.385,-.087,.93,.073)],mats["gold"],20), (f"Hand.{suffix}",1))
        add(sphere(f"Kira • hand {suffix}",(side*.39,-.10,.88),(.075,.052,.095),mats["skin"]), (f"Hand.{suffix}",1))
        for finger in range(4):
            fx=side*(.35+finger*.025)
            add(tube(f"Kira • finger {suffix}{finger}",[(fx,-.12,.86,.021),(fx+side*.008,-.15,.815,.017),(fx+side*.009,-.15,.795,.008)],mats["skin"],8), (f"Hand.{suffix}",1))
        # Trouser leg, boot shaft, toe and raised gold welt.
        x=side*.12
        add(loft(f"Kira • legging {suffix}",[(x,0,.18,.095,.105,0),(x,0,.34,.095,.10,0),(x,0,.52,.11,.11,0),(x,0,.78,.115,.12,0)],mats["leather"],20), (f"Shin.{suffix}",.35),(f"Thigh.{suffix}",.65))
        add(loft(f"Kira • riding boot {suffix}",[(x,-.045,.06,.105,.17,0),(x,-.045,.12,.12,.18,0),(x,0,.28,.10,.11,0),(x,0,.35,.095,.11,0)],mats["leather"],24), (f"Foot.{suffix}",.25),(f"Shin.{suffix}",.75))
        add(tube(f"Kira • boot welt {suffix}",[(x-.1,-.13,.11,.018),(x,-.20,.105,.018),(x+.1,-.13,.11,.018)],mats["gold"],8), (f"Foot.{suffix}",1))
        add(tube(f"Kira • boot seam {suffix}",[(x,-.11,.16,.008),(x,-.113,.24,.008),(x,-.103,.31,.008)],mats["gold"],6), (f"Shin.{suffix}",1))
    # Double-layer mantle and fine gilded edge, flowing behind the shoulders.
    cape_v=[]; cape_f=[]; cape_uv=[]; nx,nz=12,14
    for iz in range(nz+1):
        t=iz/nz
        for ix in range(nx+1):
            s=ix/nx; x=(s-.5)*.62
            z=1.38-t*.78 + .045*math.cos(s*math.tau*3)*t
            y=.12+t*.28 + .035*math.cos(s*math.tau*4)*t
            cape_v.append((x,y,z))
    for iz in range(nz):
        for ix in range(nx):
            a=iz*(nx+1)+ix; cape_f.append((a,a+1,a+nx+2,a+nx+1))
            cape_uv.append(((ix/nx,iz/nz),((ix+1)/nx,iz/nz),((ix+1)/nx,(iz+1)/nz),(ix/nx,(iz+1)/nz)))
    cape=mesh_object("Kira • scalloped mantle",cape_v,cape_f,mats["robe2"],cape_uv)
    cape.modifiers.new("Soft cloth thickness","SOLIDIFY").thickness=.018
    add(cape,("Cape",.75),("Chest",.25))
    for side in (-1,1):
        add(tube(f"Kira • mantle gold piping {side}",[(side*.29,.16,1.36,.018),(side*.27,.26,1.14,.015),(side*.23,.37,.82,.014),(side*.19,.40,.61,.020)],mats["gold"],8),("Cape",1))
    # Sculpted sash, segmented belt, moon clasp, potion satchel and scroll loops.
    add(loft("Kira • waist sash",[(0,0,.83,.265,.19,.02),(0,0,.92,.26,.18,.02)],mats["gold"],40), ("Hips",1))
    add(sphere("Kira • moon clasp",(0,-.198,.875),(.07,.025,.08),mats["gem"]),("Hips",1))
    add(sphere("Kira • clasp bezel",(0,-.202,.875),(.086,.015,.096),mats["gold"]),("Hips",1))
    add(loft("Kira • satchel body",[(.31,-.08,.72,.095,.07,0),(.31,-.08,.84,.105,.075,0),(.31,-.08,.92,.08,.06,0)],mats["leather"],20),("Hips",1))
    add(tube("Kira • satchel flap",[(.23,-.145,.84,.012),(.31,-.158,.86,.02),(.39,-.145,.84,.012)],mats["gold"],8),("Hips",1))
    # Tiny embroidered star constellations on the robe front.
    for i in range(7):
        z=.53+i*.055; x=(.12 if i%2 else -.12)
        add(sphere(f"Kira • robe star {i}",(x,-.27+(z-.62)*.05,z),(.016,.008,.016),mats["gold"],12,8),("Hips",1))
    bones=[
      ("Root",(0,0,0),(0,0,.16),None),("Hips",(0,0,.72),(0,0,1.02),"Root"),
      ("Spine",(0,0,.98),(0,0,1.25),"Hips"),("Chest",(0,0,1.24),(0,0,1.39),"Spine"),
      ("Neck",(0,0,1.37),(0,0,1.52),"Chest"),("Head",(0,0,1.49),(0,0,1.82),"Neck"),
      ("Cape",(0,.1,1.32),(0,.42,.65),"Chest"),("Skirt.L",(0,0,.78),(-.28,0,.44),"Hips"),("Skirt.R",(0,0,.78),(.28,0,.44),"Hips")]
    for side,s in [(-1,"L"),(1,"R")]:
      bones += [(f"UpperArm.{s}",(side*.2,0,1.33),(side*.33,-.03,1.12),"Chest"),
                (f"Forearm.{s}",(side*.33,-.03,1.12),(side*.38,-.08,.95),f"UpperArm.{s}"),
                (f"Hand.{s}",(side*.38,-.08,.95),(side*.39,-.1,.84),f"Forearm.{s}"),
                (f"Thigh.{s}",(side*.12,0,.82),(side*.12,0,.49),"Hips"),
                (f"Shin.{s}",(side*.12,0,.49),(side*.12,0,.20),f"Thigh.{s}"),
                (f"Foot.{s}",(side*.12,0,.20),(side*.12,-.17,.08),f"Shin.{s}")]
    arm=create_armature("Kira",bones); bind(o,arm,w)
    pi=math.pi
    walk=[]; run=[]
    for f,phase in ((1,-1),(4,0),(7,1),(10,0),(13,-1)):
      walk.append((f,{"UpperArm.L":(phase*.42,0,0),"UpperArm.R":(-phase*.42,0,0),"Thigh.L":(-phase*.48,0,0),"Thigh.R":(phase*.48,0,0),"Chest":(0,0,phase*.025),"Head":(0,0,-phase*.018)}))
      run.append((f,{"UpperArm.L":(phase*.62,0,0),"UpperArm.R":(-phase*.62,0,0),"Thigh.L":(-phase*.74,0,0),"Thigh.R":(phase*.74,0,0),"Chest":(0,0,phase*.045)}))
    actions=[
      ("Idle",[(1,{"Chest":(0,0,0)}),(16,{"Chest":(.025,0,0),"Head":(0,.012,0)}),(32,{"Chest":(0,0,0)}),(48,{"Chest":(-.018,0,0),"Head":(0,-.01,0)}),(64,{"Chest":(0,0,0)})]),
      ("Walk",walk),("Run",run),
      ("Jump",[(1,{}),(6,{"Thigh.L":(-.4,0,0),"Thigh.R":(-.4,0,0),"UpperArm.L":(.6,0,0),"UpperArm.R":(.6,0,0)}),(12,{"Thigh.L":(-.55,0,0),"Thigh.R":(-.55,0,0)})]),
      ("Fall",[(1,{"UpperArm.L":(.45,0,-.15),"UpperArm.R":(.45,0,.15),"Head":(.08,0,0)}),(24,{"UpperArm.L":(.5,0,-.15),"UpperArm.R":(.5,0,.15)})]),
      ("Land",[(1,{"Thigh.L":(-.35,0,0),"Thigh.R":(-.35,0,0),"Spine":(-.12,0,0)}),(8,{"Spine":(.03,0,0)}),(16,{})]),
      ("Interact",[(1,{}),(8,{"UpperArm.R":(-.9,0,-.45),"Forearm.R":(-.35,0,0),"Head":(-.1,0,0)}),(16,{"UpperArm.R":(-.9,0,-.45),"Forearm.R":(-.35,0,0)}),(24,{})]),
      ("Cast",[(1,{}),(10,{"UpperArm.L":(-.9,0,.25),"UpperArm.R":(-.9,0,-.25),"Forearm.L":(-.55,0,0),"Forearm.R":(-.55,0,0)}),(22,{"UpperArm.L":(-1.0,0,.28),"UpperArm.R":(-1.0,0,-.28),"Head":(.06,0,0)}),(34,{})]),
      ("Celebrate",[(1,{}),(10,{"UpperArm.L":(-2.2,0,.18),"UpperArm.R":(-2.2,0,-.18),"Head":(-.08,0,0)}),(18,{"UpperArm.L":(-2.35,0,.2),"UpperArm.R":(-2.35,0,-.2),"Chest":(.05,0,0)}),(28,{})])]
    for name,frames in actions: make_action(arm,name,frames)
    merge_by_material(arm)
    export_character(arm,"kira_candidate.glb")
    save_source("kira_candidate.blend")


def wing(side, mats, add):
    root=Vector((side*.14,.06,.77))
    tips=[Vector((side*.42,.10,1.02)),Vector((side*.72,.16,.92)),Vector((side*.92,.20,.65)),Vector((side*.72,.13,.42)),Vector((side*.40,.05,.48))]
    verts=[tuple(root)]+[tuple(p) for p in tips]
    faces=[(0,i+1,(i+1)%len(tips)+1) for i in range(len(tips))]
    obj=mesh_object(f"Pixel • fan wing membrane {side}",verts,faces,mats["wing"],[( (.5,.5),((i)/len(tips),1),((i+1)/len(tips),1) ) for i in range(len(tips))])
    obj.modifiers.new("Fine membrane","SOLIDIFY").thickness=.012
    add(obj,(f"WingRoot.{side}",.75),(f"WingTip.{side}",.25))
    for i,p in enumerate(tips):
        mid=root.lerp(p,.53)+Vector((0,.03,.04 if i%2==0 else -.04))
        add(tube(f"Pixel • wing spar {side}.{i}",[(*root,.025),(*mid,.017),(*p,.009)],mats["rib"],8),(f"WingRoot.{side}",.4),(f"WingTip.{side}",.6))


def build_pixel():
    mats={
      "teal":paint_material("Pixel • lagoon scales",(.08,.69,.66),.48,pattern="scales"),
      "belly":paint_material("Pixel • vanilla belly",(.94,.77,.50),.64,pattern="weave"),
      "wing":paint_material("Pixel • lilac wing silk",(.58,.36,.83),.42,pattern="weave"),
      "rib":paint_material("Pixel • pale wing bones",(.87,.64,.95),.36,.16),
      "gold":paint_material("Pixel • tiny gold horns",(.97,.61,.17),.3,.52),
      "white":paint_material("Pixel • eye white",(.98,.94,.83),.25),
      "iris":paint_material("Pixel • sky eyes",(.06,.32,.66),.25,.1),
      "pupil":paint_material("Pixel • pupil",(.015,.02,.055),.2),
      "mint":paint_material("Pixel • muzzle",(.27,.83,.73),.52),
    }
    o=[];w=[]
    def add(obj,*weights): o.append(obj);w.append(dict(weights) if weights else {"Body":1});return obj
    # Dragon axis is forward -Y. Continuous lofted body, segmented tail and soft muzzle.
    add(tube("Pixel • scaled body",[(0,.55,.72,.24),(0,.32,.70,.32),(0,.03,.70,.36),(0,-.23,.74,.30),(0,-.42,.78,.22)],mats["teal"],32),("Body",1))
    add(tube("Pixel • cream belly bib",[(0,.30,.48,.12),(0,.05,.42,.19),(0,-.18,.48,.16),(0,-.33,.60,.11)],mats["belly"],24),("Body",1))
    add(sphere("Pixel • broad friendly head",(0,-.47,.91),(.34,.28,.29),mats["teal"],32,20),("Head",1))
    add(sphere("Pixel • soft muzzle",(0,-.69,.83),(.25,.19,.16),mats["mint"],28,18),("Head",1))
    for side in (-1,1):
      eye_bone=f"Eye.{side}"
      add(sphere(f"Pixel • eye white {side}",(side*.15,-.68,1.02),(.105,.058,.115),mats["white"]),(eye_bone,1))
      add(sphere(f"Pixel • iris {side}",(side*.15,-.731,1.02),(.056,.026,.072),mats["iris"]),(eye_bone,1))
      add(sphere(f"Pixel • pupil {side}",(side*.15,-.753,1.02),(.030,.016,.047),mats["pupil"]),(eye_bone,1))
      add(sphere(f"Pixel • eye glint {side}",(side*.13,-.766,1.056),(.014,.008,.017),mats["white"],12,8),(eye_bone,1))
      add(tube(f"Pixel • swept horn {side}",[(side*.17,-.44,1.13,.065),(side*.20,-.41,1.25,.05),(side*.25,-.36,1.34,.028),(side*.29,-.32,1.37,.006)],mats["gold"],12),("Head",1))
      add(sphere(f"Pixel • nostril {side}",(side*.09,-.842,.86),(.022,.012,.014),mats["teal"],12,8),("Head",1))
      # Four expressive legs with articulated toes.
      for y,suffix in [(-.15,"front"),(.30,"back")]:
        x=side*.19
        add(tube(f"Pixel • {suffix} leg {side}",[(x,y,.61,.10),(x,y-.015,.49,.085),(x,y-.06,.42,.075)],mats["teal"],16),(f"Leg.{suffix}.{side}",1))
        add(sphere(f"Pixel • {suffix} paw {side}",(x,y-.10,.40),(.115,.13,.07),mats["mint"]),(f"Leg.{suffix}.{side}",1))
      wing(side,mats,add)
    # Five-joint tapered tail with dorsal teardrop spines.
    add(tube("Pixel • long expressive tail",[(0,.42,.73,.19),(0,.68,.71,.17),(0,.94,.67,.13),(0,1.18,.61,.085),(0,1.38,.54,.04),(0,1.48,.48,.006)],mats["teal"],20),("Tail1",.35),("Tail2",.35),("Tail3",.3))
    for i in range(6):
      y=.32+i*.17; z=.92-i*.045; h=.12-i*.011
      add(tube(f"Pixel • dorsal sail {i}",[(0,y,z,.055),(0,y+.045,z+h,.032),(0,y+.09,z+h*.45,.004)],mats["teal"],8),("Body",.5),("Tail1",.5))
    # Scaled cheeks and two short neck frills.
    for side in (-1,1):
      for i in range(3):
        add(sphere(f"Pixel • cheek scale {side}.{i}",(side*(.28+i*.015),-.51+i*.055,.84+i*.055),(.045,.025,.032),mats["mint"],12,8),("Head",1))
    bones=[("Root",(0,0,0),(0,0,.12),None),("Body",(0,.28,.68),(0,-.24,.75),"Root"),
      ("Neck",(0,-.20,.75),(0,-.39,.83),"Body"),("Head",(0,-.38,.82),(0,-.58,.99),"Neck"),
      ("Tail1",(0,.3,.70),(0,.72,.69),"Body"),("Tail2",(0,.72,.69),(0,1.08,.63),"Tail1"),("Tail3",(0,1.08,.63),(0,1.45,.49),"Tail2")]
    for side in (-1,1):
      bones += [(f"WingRoot.{side}",(side*.12,.04,.76),(side*.52,.1,.79),"Body"),(f"WingTip.{side}",(side*.52,.1,.79),(side*.89,.2,.65),f"WingRoot.{side}")]
      bones.append((f"Eye.{side}",(side*.15,-.68,1.02),(side*.15,-.68,1.12),"Head"))
      for y,s in [(-.15,"front"),(.30,"back")]:
        x=side*.19
        bones.append((f"Leg.{s}.{side}",(x,y,.62),(x,y-.08,.4),"Body"))
    arm=create_armature("Pixel",bones);bind(o,arm,w)
    actions=[
      ("Fly",[(1,{"WingRoot.-1":(0,-.7,0),"WingRoot.1":(0,.7,0),"Tail1":(.05,0,0)}),(5,{"WingRoot.-1":(0,.55,0),"WingRoot.1":(0,-.55,0),"Tail1":(-.06,0,0)}),(9,{"WingRoot.-1":(0,-.7,0),"WingRoot.1":(0,.7,0),"Tail1":(.05,0,0)})]),
      ("Hover",[(1,{"WingRoot.-1":(0,-.38,0),"WingRoot.1":(0,.38,0),"Body":(.025,0,0)}),(16,{"WingRoot.-1":(0,-.46,0),"WingRoot.1":(0,.46,0),"Body":(-.025,0,0)}),(32,{"WingRoot.-1":(0,-.38,0),"WingRoot.1":(0,.38,0)})]),
      ("Land",[(1,{"Body":(-.32,0,0),"WingRoot.-1":(0,-.25,0),"WingRoot.1":(0,.25,0)}),(8,{"Body":(.08,0,0),"WingRoot.-1":(0,.1,0),"WingRoot.1":(0,-.1,0)}),(16,{})]),
      ("Idle",[(1,{"Head":(0,0,0),"Tail2":(0,0,0)}),(16,{"Head":(0,.06,0),"Tail2":(.04,0,0)}),(32,{"Head":(0,0,0),"Tail2":(0,0,0)})]),
      ("Talk",[(1,{}),(6,{"Head":(.06,0,0),"WingRoot.-1":(0,-.2,0),"WingRoot.1":(0,.2,0)}),(12,{"Head":(-.04,0,0)}),(18,{})]),
      ("Surprise",[(1,{}),(5,{"Head":(-.22,0,0),"WingRoot.-1":(0,-.9,0),"WingRoot.1":(0,.9,0)}),(13,{"Head":(-.18,0,0)}),(22,{})]),
      ("Joy",[(1,{}),(6,{"Head":(-.12,0,0),"Tail1":(.22,0,0),"Tail2":(-.22,0,0)}),(12,{"Head":(.08,0,0),"Tail1":(-.20,0,0),"Tail2":(.20,0,0)}),(20,{})]),
      ("Think",[(1,{}),(9,{"Head":(.08,0,.16),"Tail2":(.08,0,0)}),(24,{"Head":(.08,0,.16),"Tail2":(-.08,0,0)}),(32,{})]),
      ("Support",[(1,{}),(10,{"Head":(.12,0,0),"WingRoot.-1":(0,-.18,0),"WingRoot.1":(0,.18,0)}),(22,{"Head":(.12,0,0)}),(34,{})])]
    actions.append(("Blink",[(1,{"scale:Eye.-1":Vector((1,1,1)),"scale:Eye.1":Vector((1,1,1))}),
      (8,{"scale:Eye.-1":Vector((1,1,.08)),"scale:Eye.1":Vector((1,1,.08))}),
      (10,{"scale:Eye.-1":Vector((1,1,.08)),"scale:Eye.1":Vector((1,1,.08))}),
      (12,{"scale:Eye.-1":Vector((1,1,1)),"scale:Eye.1":Vector((1,1,1))}),
      (42,{"scale:Eye.-1":Vector((1,1,1)),"scale:Eye.1":Vector((1,1,1))})]))
    for name,frames in actions: make_action(arm,name,frames)
    merge_by_material(arm)
    export_character(arm,"pixel_candidate.glb")
    save_source("pixel_candidate.blend")


def save_source(name):
    # Save the editable source while selecting only the current character's armature tree.
    SOURCE.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/name))


def export_character(arm, filename):
    GODOT.mkdir(parents=True,exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for child in arm.children_recursive:
        child.select_set(True)
    bpy.context.view_layer.objects.active=arm
    target=GODOT/filename
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",use_selection=True,
        export_animations=True,export_animation_mode="ACTIONS",export_skins=True,
        export_yup=True,export_apply=True,export_texcoords=True,export_normals=True,
        export_materials="EXPORT",export_image_format="AUTO",export_cameras=False,export_lights=False)
    bpy.ops.object.select_all(action="DESELECT")
    print("EXPORTED",target,"bytes",target.stat().st_size)


def main():
    SOURCE.mkdir(parents=True,exist_ok=True)
    GODOT.mkdir(parents=True,exist_ok=True)
    clear_scene()
    build_heroine()
    # Each source .blend is standalone. Reset before authoring the second character.
    clear_scene()
    build_pixel()


if __name__ == "__main__":
    main()
