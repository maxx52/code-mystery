"""Build original, non-production Character Quality 8 candidates with Blender.

Outputs stay in .graphics/character-quality-8 so existing game assets and saves
are never replaced. Run with Blender 5.3 in background mode.
"""
from math import cos, sin, tau
from pathlib import Path
import random
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / ".graphics/character-quality-8"
OUT.mkdir(parents=True, exist_ok=True)


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for data in (bpy.data.meshes, bpy.data.curves, bpy.data.armatures, bpy.data.materials, bpy.data.actions):
        for item in list(data):
            if item.users == 0:
                data.remove(item)


def material(name, color, metallic=0.0, roughness=.48):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    # Small packed hand-authored color texture with subtle cloth/skin variation.
    image = bpy.data.images.new(name + " / painted texture", width=64, height=64, alpha=True)
    rng = random.Random(name)
    pixels = []
    for y in range(64):
        shade = 0.96 + 0.05*y/63
        for x in range(64):
            noise = rng.uniform(-0.025, 0.025)
            pixels.extend((max(0,min(1,color[0]*shade+noise)),
                           max(0,min(1,color[1]*shade+noise)),
                           max(0,min(1,color[2]*shade+noise)),1.0))
    image.pixels = pixels
    image.pack()
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.interpolation = "Linear"
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    return mat


def mesh_object(name, verts, faces, mat, smooth=False):
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if smooth:
        for poly in mesh.polygons:
            poly.use_smooth = True
    return obj


def ellipsoid(name, center, scale, mat, segments=20, rings=12):
    verts, faces = [], []
    cx, cy, cz = center
    sx, sy, sz = scale
    for j in range(rings + 1):
        phi = -1.57079632679 + 3.14159265359 * j / rings
        for i in range(segments):
            theta = tau * i / segments
            verts.append((cx + sx*cos(phi)*cos(theta), cy + sy*cos(phi)*sin(theta), cz + sz*sin(phi)))
    for j in range(rings):
        for i in range(segments):
            a = j*segments+i
            b = j*segments+(i+1)%segments
            faces.append((a, b, b+segments, a+segments))
    return mesh_object(name, verts, faces, mat, True)


def profile(name, levels, mat, segments=20, front_bias=0.0):
    """Closed quad surface through hand-drawn elliptical cross sections."""
    verts, faces = [], []
    for z, rx, ry, cx, cy in levels:
        for i in range(segments):
            a = tau*i/segments
            y = cy + ry*sin(a) + front_bias*max(0.0, -sin(a))
            verts.append((cx + rx*cos(a), y, z))
    for j in range(len(levels)-1):
        for i in range(segments):
            a=j*segments+i; b=j*segments+(i+1)%segments
            faces.append((a,b,b+segments,a+segments))
    faces.append(tuple(reversed(range(segments))))
    faces.append(tuple((len(levels)-1)*segments+i for i in range(segments)))
    return mesh_object(name, verts, faces, mat, True)


def ribbon(name, points, radius, mat, sides=8):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 12
    curve.bevel_depth = radius
    curve.bevel_resolution = 3
    spline = curve.splines.new("BEZIER")
    spline.bezier_points.add(len(points)-1)
    for p, co in zip(spline.bezier_points, points):
        p.co = co
        p.handle_left_type = p.handle_right_type = "AUTO"
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    curve.materials.append(mat)
    return obj


def plate(name, points, mat, thickness=.025):
    # Hand-shaped two-sided accessory panels, not recoloured stock meshes.
    n = len(points)
    verts = [(x,y-thickness/2,z) for x,y,z in points] + [(x,y+thickness/2,z) for x,y,z in points]
    faces = [tuple(reversed(range(n))), tuple(range(n,2*n))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh_object(name, verts, faces, mat)


def tail_tube(name, rings, mat, sides=14):
    """Custom ring loft along Pixel's tail, with x/z cross sections."""
    verts=[]; faces=[]
    for x,y,z,r in rings:
        for i in range(sides):
            a=tau*i/sides
            verts.append((x+r*cos(a),y,z+r*sin(a)))
    for j in range(len(rings)-1):
        for i in range(sides):
            a=j*sides+i; b=j*sides+(i+1)%sides
            faces.append((a,b,b+sides,a+sides))
    return mesh_object(name,verts,faces,mat,True)


def parent_rigid(obj, arm, bone):
    obj.parent = arm
    obj.parent_type = "BONE"
    obj.parent_bone = bone


def add_bone(arm_data, name, head, tail, parent=None, connected=False):
    bone = arm_data.edit_bones.new(name)
    bone.head, bone.tail = head, tail
    if parent:
        bone.parent = arm_data.edit_bones[parent]
        bone.use_connect = connected
    return bone


def create_kira():
    # Palette is authored for Kira's violet, warm ivory, and antique gold uniform.
    skin = material("Kira / warm skin", (.74,.43,.31))
    auburn = material("Kira / chestnut hair", (.20,.075,.055), .02, .38)
    hair_light = material("Kira / hair highlights", (.43,.19,.085), .05, .34)
    robe = material("Kira / academy violet", (.24,.105,.48), .12, .38)
    robe_light = material("Kira / mantle satin", (.39,.22,.68), .18, .32)
    gold = material("Kira / antique gold", (.83,.55,.16), .72, .29)
    ivory = material("Kira / blouse", (.93,.82,.63))
    leather = material("Kira / boots and satchel", (.25,.105,.065), .04, .56)
    eye = material("Kira / dark hazel eyes", (.085,.045,.025), .03, .18)
    glint = material("Kira / eye glints", (1.0,.88,.62), .1, .14)

    # Continuous sculpted silhouette profiles, then layered costume and features.
    profile("Kira / torso", [(0.92,.17,.12,0,0),(1.04,.205,.135,0,0),(1.2,.19,.13,0,0),(1.34,.235,.14,0,.005),(1.39,.21,.13,0,0)], skin)
    ellipsoid("Kira / face", (0,-.008,1.56), (.155,.132,.19), skin, 24, 16)
    profile("Kira / neck", [(1.34,.07,.07,0,0),(1.45,.07,.07,0,0)], skin, 16)
    # Wide A-line robe with softly faceted hem and layered gold piping.
    profile("Kira / tailored robe", [(.28,.35,.245,0,.005),(.33,.36,.25,0,.005),(.57,.285,.205,0,0),(.88,.205,.15,0,0),(1.08,.22,.15,0,0),(1.3,.25,.16,0,0),(1.36,.22,.145,0,0)], robe, 32, -.045)
    profile("Kira / ivory collar", [(1.29,.165,.132,0,-.005),(1.345,.205,.145,0,-.008),(1.37,.185,.135,0,-.005)], ivory, 24)
    profile("Kira / gold waist sash", [(0.88,.232,.195,0,-.005),(.92,.236,.198,0,-.005),(.96,.232,.195,0,-.005)], gold, 32)
    # Gold scalloped hem and front closure.
    for i in range(16):
        a = tau*i/16
        ellipsoid("Kira / hem embroidery", (.355*cos(a),.25*sin(a),.315+(.012 if i%2 else 0)), (.028,.018,.024), gold, 10, 6)
    ribbon("Kira / robe clasp", [(0,-.155,1.31),(0,-.17,1.13),(0,-.164,.95)], .018, gold)
    plate("Kira / mantle", [(-.22,.11,1.34),(-.28,.13,1.19),(-.31,.10,.98),(-.24,-.05,.83),(0,-.17,.91),(0,-.18,1.27)], robe_light, .035)
    # Legs and polished boots.
    for side, sign in (("L",-1),("R",1)):
        x=sign*.12
        profile(f"Kira / leg {side}", [(.2,.07,.075,x,0),(.46,.078,.075,x,0),(.78,.09,.08,x*.92,0),(.94,.085,.08,x*.7,0)], skin, 16)
        profile(f"Kira / boot {side}", [(.045,.088,.12,x,-.025),(.10,.092,.13,x,-.02),(.22,.075,.095,x,0),(.34,.074,.085,x,0)], leather, 16)
        profile(f"Kira / boot cuff {side}", [(.30,.078,.09,x,0),(.34,.08,.092,x,0),(.365,.075,.089,x,0)], gold, 16)
    # Shoulders, articulated sleeves and gloves.
    for side, sign in (("L",-1),("R",1)):
        ellipsoid(f"Kira / shoulder {side}",(sign*.225,0,1.31),(.098,.105,.105),robe_light)
        ribbon(f"Kira / upper sleeve {side}",[(sign*.24,0,1.31),(sign*.32,0,1.22),(sign*.39,0,1.13)],.09,robe)
        ribbon(f"Kira / fore sleeve {side}",[(sign*.39,0,1.13),(sign*.43,-.005,1.03),(sign*.49,-.035,.94)],.068,robe_light)
        ellipsoid(f"Kira / cuff {side}",(sign*.485,-.03,.96),(.071,.067,.035),gold,16,8)
        ellipsoid(f"Kira / hand {side}",(sign*.51,-.035,.89),(.065,.057,.085),skin,14,9)
    # Face with readable iris, brow, nose and small curved smile.
    for side, sign in (("L",-1),("R",1)):
        ellipsoid(f"Kira / eye white {side}",(sign*.067,-.142,1.59),(.043,.020,.052),ivory,16,12)
        ellipsoid(f"Kira / iris {side}",(sign*.067,-.161,1.59),(.023,.013,.031),eye,16,10)
        ellipsoid(f"Kira / eye sparkle {side}",(sign*.074,-.173,1.604),(.008,.006,.010),glint,10,7)
        ribbon(f"Kira / brow {side}",[(sign*.105,-.145,1.655),(sign*.07,-.158,1.663),(sign*.035,-.15,1.656)],.006,auburn)
    ribbon("Kira / nose",[(0,-.146,1.58),(0,-.168,1.54)],.012,skin)
    ribbon("Kira / smile",[(-.036,-.143,1.51),(0,-.157,1.502),(.036,-.143,1.51)],.008,auburn)
    # Sculpted cap plus layered locks frame the face and continue down the back.
    ellipsoid("Kira / hair crown",(0,.015,1.68),(.17,.145,.092),auburn,24,14)
    profile("Kira / back hair", [(1.15,.18,.09,0,.07),(1.28,.19,.10,0,.08),(1.45,.19,.13,0,.06),(1.61,.17,.13,0,.04),(1.70,.11,.07,0,.03)],auburn,24)
    ribbon("Kira / gold headband",[(-.15,-.095,1.69),(-.08,-.14,1.72),(0,-.15,1.73),(.08,-.14,1.72),(.15,-.095,1.69)],.012,gold)
    for s, sign in (("L",-1),("R",1)):
        ribbon(f"Kira / side lock {s}",[(sign*.15,-.065,1.72),(sign*.19,-.09,1.60),(sign*.175,-.06,1.44),(sign*.14,-.035,1.35)],.044,auburn)
        ribbon(f"Kira / fringe {s}",[(sign*.13,-.11,1.70),(sign*.09,-.151,1.672),(sign*.035,-.151,1.655)],.014,hair_light)
        ribbon(f"Kira / hair strand {s}",[(sign*.12,.02,1.76),(sign*.22,.08,1.60),(sign*.19,.12,1.4)],.018,hair_light)
    # Small overlapping hair locks and gold pins add readable detail without a flat cap silhouette.
    for i in range(5):
        x=-.12+i*.06
        ribbon(f"Kira / fringe lock {i}",[(x,-.12,1.70),(x*.78,-.155,1.675),(x*.62,-.153,1.65)],.008,auburn)
    ellipsoid("Kira / hair pin",(-.155,-.10,1.68),(.025,.012,.035),gold,12,8)
    # Fine golden vine embroidery and the Academy's eight-point star.
    for side,sign in (("L",-1),("R",1)):
        ribbon(f"Kira / robe vine {side}",[(sign*.08,-.207,.84),(sign*.055,-.215,.71),(sign*.11,-.215,.58),(sign*.08,-.245,.43)],.009,gold)
        for z in (.74,.61,.48):
            ellipsoid(f"Kira / vine leaf {side} {z}",(sign*.075,-.222,z),(.018,.009,.035),gold,10,7)
    plate("Kira / star brooch rays",[(0,-.188,1.355),(.014,-.188,1.32),(.045,-.188,1.305),(.014,-.188,1.29),(0,-.188,1.255),(-.014,-.188,1.29),(-.045,-.188,1.305),(-.014,-.188,1.32)],gold,.012)
    # Belt pouch, brass buckle and tiny arcane vial.
    profile("Kira / satchel",[(.48,.085,.052,.25,-.11),(.54,.09,.06,.25,-.12),(.67,.075,.055,.23,-.115),(.71,.055,.045,.22,-.1)],leather,16)
    plate("Kira / satchel flap",[(.18,-.171,.67),(.29,-.17,.68),(.31,-.17,.61),(.18,-.17,.60)],gold)
    ellipsoid("Kira / star brooch",(0,-.187,1.30),(.035,.015,.045),gold,12,8)
    ellipsoid("Kira / vial",(.31,-.145,.53),(.025,.025,.065),robe_light,12,8)

    # Smart UVs for all authored surfaces; material swatches are packed in each GLB.
    for obj in [o for o in bpy.context.scene.objects if o.type == "CURVE"]:
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
        bpy.ops.object.convert(target="MESH")
    for obj in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(island_margin=.025)
        bpy.ops.object.mode_set(mode="OBJECT")

    # Humanoid rig: distinct limb bones; candidate rig is intentionally kept out of game scenes.
    data=bpy.data.armatures.new("Kira_Rig")
    arm=bpy.data.objects.new("Kira_Rig",data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active=arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    add_bone(data,"Root",(0,0,.02),(0,0,.88))
    add_bone(data,"Hips",(0,0,.82),(0,0,1.01),"Root")
    add_bone(data,"Spine",(0,0,1.0),(0,0,1.25),"Hips")
    add_bone(data,"Chest",(0,0,1.25),(0,0,1.38),"Spine")
    add_bone(data,"Neck",(0,0,1.37),(0,0,1.46),"Chest")
    add_bone(data,"Head",(0,0,1.46),(0,0,1.70),"Neck")
    for s,sgn in (("L",-1),("R",1)):
        add_bone(data,f"UpperArm.{s}",(sgn*.20,0,1.34),(sgn*.37,0,1.17),"Chest")
        add_bone(data,f"LowerArm.{s}",(sgn*.37,0,1.17),(sgn*.49,0,.95),f"UpperArm.{s}")
        add_bone(data,f"Hand.{s}",(sgn*.49,0,.95),(sgn*.51,0,.86),f"LowerArm.{s}")
        add_bone(data,f"UpperLeg.{s}",(sgn*.10,0,.88),(sgn*.12,0,.48),"Hips")
        add_bone(data,f"LowerLeg.{s}",(sgn*.12,0,.48),(sgn*.12,0,.20),f"UpperLeg.{s}")
        add_bone(data,f"Foot.{s}",(sgn*.12,0,.20),(sgn*.12,-.16,.08),f"LowerLeg.{s}")
    bpy.ops.object.mode_set(mode="OBJECT")
    # Deterministic bone assignment by authored part, avoiding automatic-weight failures.
    for obj in list(bpy.context.scene.objects):
        if obj == arm or obj.type != "MESH":
            continue
        name=obj.name.lower()
        bone="Hips"
        if "face" in name or "hair" in name or "eye" in name or "iris" in name or "brow" in name or "nose" in name or "smile" in name:
            bone="Head"
        elif "leg l" in name or "boot l" in name:
            bone="LowerLeg.L" if "leg l" in name else "Foot.L"
        elif "leg r" in name or "boot r" in name:
            bone="LowerLeg.R" if "leg r" in name else "Foot.R"
        elif "sleeve l" in name or "shoulder l" in name or "cuff l" in name or "hand l" in name:
            bone="LowerArm.L" if "fore" in name or "cuff" in name or "hand" in name else "UpperArm.L"
        elif "sleeve r" in name or "shoulder r" in name or "cuff r" in name or "hand r" in name:
            bone="LowerArm.R" if "fore" in name or "cuff" in name or "hand" in name else "UpperArm.R"
        elif "satchel" in name or "vial" in name:
            bone="Hips"
        elif "robe" in name or "mantle" in name or "collar" in name or "embroidery" in name:
            bone="Hips" if "robe" in name else "Chest"
        elif "torso" in name or "neck" in name:
            bone="Chest"
        verts=obj.data.vertices
        if "leg l" in name or "leg r" in name:
            side="L" if "leg l" in name else "R"
            upper=obj.vertex_groups.new(name=f"UpperLeg.{side}")
            lower=obj.vertex_groups.new(name=f"LowerLeg.{side}")
            upper_ids=[]; lower_ids=[]; blend_upper=[]; blend_lower=[]
            for v in verts:
                z=v.co.z
                if z>=.56: upper_ids.append(v.index)
                elif z<=.43: lower_ids.append(v.index)
                else:
                    weight=(z-.43)/.13
                    blend_upper.append((v.index,weight)); blend_lower.append((v.index,1-weight))
            if upper_ids: upper.add(upper_ids,1.0,"REPLACE")
            if lower_ids: lower.add(lower_ids,1.0,"REPLACE")
            for idx,w in blend_upper: upper.add([idx],w,"REPLACE")
            for idx,w in blend_lower: lower.add([idx],w,"REPLACE")
        elif "tailored robe" in name:
            hips=obj.vertex_groups.new(name="Hips")
            left=obj.vertex_groups.new(name="UpperLeg.L")
            right=obj.vertex_groups.new(name="UpperLeg.R")
            for v in verts:
                swing=max(0.0,min(.28,(.82-v.co.z)*.55))
                hips.add([v.index],1.0-swing,"REPLACE")
                leg=left if v.co.x<0 else right
                leg.add([v.index],swing,"REPLACE")
        else:
            group=obj.vertex_groups.new(name=bone)
            group.add(list(range(len(verts))),1.0,"REPLACE")
        mod=obj.modifiers.new("Kira skin", "ARMATURE")
        mod.object=arm
        world=obj.matrix_world.copy()
        obj.parent=arm
        obj.matrix_world=world

    return arm


def create_pixel():
    teal=material("Pixel / lagoon scales",(.055,.54,.52),.08,.54)
    teal_light=material("Pixel / scale highlights",(.12,.78,.70),.05,.48)
    belly=material("Pixel / warm cream belly",(.94,.77,.50),0,.7)
    lilac=material("Pixel / lilac wing membrane",(.58,.34,.82),.12,.42)
    lilac_light=material("Pixel / wing ribs",(.84,.65,.98),.16,.33)
    gold=material("Pixel / horn tips",(.91,.67,.24),.4,.37)
    white=material("Pixel / eye whites",(.98,.95,.82),0,.18)
    iris=material("Pixel / blue violet iris",(.20,.12,.42),.05,.2)
    black=material("Pixel / nostrils",(.035,.12,.15),0,.36)

    # Rounded torso, neck and expressive head are lofted custom meshes.
    ellipsoid("Pixel / body",(0,.055,.43),(.235,.32,.205),teal,24,16)
    ellipsoid("Pixel / chest",(0,-.16,.45),(.185,.22,.175),belly,20,14)
    profile("Pixel / neck",[(.48,.13,.14,0,-.13),(.57,.14,.15,0,-.20),(.70,.17,.16,0,-.27),(.76,.15,.13,0,-.27)],teal,20)
    ellipsoid("Pixel / head",(0,-.30,.73),(.205,.18,.17),teal,24,16)
    ellipsoid("Pixel / muzzle",(0,-.445,.685),(.145,.105,.085),teal_light,20,12)
    # Jaw and belly plates create readable form at game camera distance.
    ellipsoid("Pixel / lower jaw",(0,-.43,.636),(.125,.075,.038),belly,16,10)
    for row in range(4):
        z=.31+row*.07
        ellipsoid(f"Pixel / belly scale {row}",(0,-.333+row*.018,z),(.125-row*.008,.028,.045),belly,16,9)
    # Bright eyes, eyelids, pupils, brows and a friendly smile.
    for side,sgn in (("L",-1),("R",1)):
        ellipsoid(f"Pixel / eye white {side}",(sgn*.09,-.442,.766),(.067,.030,.076),white,20,14)
        ellipsoid(f"Pixel / iris {side}",(sgn*.09,-.469,.761),(.033,.016,.043),iris,18,12)
        ellipsoid(f"Pixel / pupil {side}",(sgn*.09,-.482,.761),(.017,.010,.028),black,14,9)
        ellipsoid(f"Pixel / eye glint {side}",(sgn*.079,-.493,.783),(.010,.006,.013),white,10,7)
        ribbon(f"Pixel / brow {side}",[(sgn*.15,-.438,.835),(sgn*.10,-.457,.845),(sgn*.05,-.444,.838)],.012,teal)
        ribbon(f"Pixel / horn {side}",[(sgn*.11,-.28,.84),(sgn*.14,-.26,.94),(sgn*.21,-.24,1.00)],.034,gold)
        ellipsoid(f"Pixel / nostril {side}",(sgn*.054,-.536,.696),(.012,.008,.009),black,10,6)
    ribbon("Pixel / smile",[(-.075,-.524,.65),(0,-.538,.642),(.075,-.524,.65)],.008,black)
    # Crown crest and dorsal scales, alternating soft teal shades.
    for i in range(5):
        y=-.17+i*.105
        z=.86 if i<2 else .63-(i-2)*.035
        plate(f"Pixel / crest {i}",[( -.04,y,z-.025),(0,y-.045,z+.065),(.04,y,z-.025)],teal_light,.025)
    for i in range(7):
        y=.12+i*.105
        z=.54-.04*i
        ellipsoid(f"Pixel / back scale {i}",(0,y,z),(.065,.045,.045),teal_light,12,8)
    tail=tail_tube("Pixel / articulated tail",[(0,.27,.43,.115),(0,.48,.41,.095),(.015,.68,.39,.066),(.035,.86,.40,.038),(.065,1.0,.44,.009)],teal)
    ellipsoid("Pixel / tail star",(.065,1.0,.44),(.045,.07,.045),lilac,14,9)
    # Wing membrane silhouette with hand-laid curved ribs.
    wings=[]
    for side,sgn in (("L",-1),("R",1)):
        wing_pts=[(sgn*.13,.09,.59),(sgn*.40,.08,.72),(sgn*.70,.06,.81),
                  (sgn*.64,.075,.55),(sgn*.57,.09,.36),(sgn*.39,.10,.46),(sgn*.26,.10,.40)]
        wing=plate(f"Pixel / wing membrane {side}",wing_pts,lilac,.035)
        wings.append(wing)
        shoulder=(sgn*.14,.065,.59)
        tips=[(sgn*.40,.08,.72),(sgn*.70,.06,.81),(sgn*.64,.075,.55),(sgn*.57,.09,.36)]
        for i,tip in enumerate(tips):
            ribbon(f"Pixel / wing rib {side} {i}",[shoulder,(sgn*.30,.055,.62),tip],.012,lilac_light)
        # Small membrane scallop studs trace the curved trailing edge.
        for i,(x,z) in enumerate(((.64,.55),(.60,.46),(.57,.37))):
            ellipsoid(f"Pixel / wing scallop {side} {i}",(sgn*x,.08,z),(.023,.018,.023),lilac_light,10,6)
    # Short legs, curled claws and small forelimbs.
    for side,sgn in (("L",-1),("R",1)):
        profile(f"Pixel / hind leg {side}",[(.12,.062,.07,sgn*.14,.015),(.22,.067,.075,sgn*.14,.015),(.32,.08,.08,sgn*.13,.035)],teal,14)
        ellipsoid(f"Pixel / foot {side}",(sgn*.14,-.035,.10),(.085,.12,.065),teal_light,14,9)
        for claw in range(3):
            x=sgn*.14+(claw-1)*.036
            ribbon(f"Pixel / claw {side} {claw}",[(x,-.12,.11),(x,-.17,.085),(x,-.18,.06)],.012,gold)
        ribbon(f"Pixel / forelimb {side}",[(sgn*.15,-.08,.51),(sgn*.23,-.20,.43),(sgn*.24,-.25,.36)],.045,teal)
        ellipsoid(f"Pixel / paw {side}",(sgn*.24,-.25,.35),(.052,.05,.052),teal_light,12,8)

    for obj in [o for o in bpy.context.scene.objects if o.type == "CURVE"]:
        bpy.ops.object.select_all(action="DESELECT"); obj.select_set(True); bpy.context.view_layer.objects.active=obj
        bpy.ops.object.convert(target="MESH")
    for obj in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        bpy.ops.object.select_all(action="DESELECT"); obj.select_set(True); bpy.context.view_layer.objects.active=obj
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(island_margin=.025); bpy.ops.object.mode_set(mode="OBJECT")

    data=bpy.data.armatures.new("Pixel_Rig")
    arm=bpy.data.objects.new("Pixel_Rig",data); bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active=arm; arm.select_set(True); bpy.ops.object.mode_set(mode="EDIT")
    add_bone(data,"Root",(0,0,.03),(0,0,.30))
    add_bone(data,"Body",(0,0,.30),(0,0,.58),"Root")
    add_bone(data,"Neck",(0,-.06,.52),(0,-.20,.69),"Body")
    add_bone(data,"Head",(0,-.20,.68),(0,-.27,.85),"Neck")
    add_bone(data,"Jaw",(0,-.37,.66),(0,-.48,.63),"Head")
    add_bone(data,"Tail.01",(0,.24,.43),(0,.48,.41),"Body")
    add_bone(data,"Tail.02",(0,.48,.41),(.015,.68,.39),"Tail.01",True)
    add_bone(data,"Tail.03",(.015,.68,.39),(.065,1,.44),"Tail.02",True)
    for s,sgn in (("L",-1),("R",1)):
        add_bone(data,f"Wing.{s}",(sgn*.14,.08,.59),(sgn*.43,.06,.72),"Body")
        add_bone(data,f"WingTip.{s}",(sgn*.43,.06,.72),(sgn*.70,.06,.81),f"Wing.{s}")
        add_bone(data,f"Leg.{s}",(sgn*.13,.02,.30),(sgn*.14,.01,.14),"Body")
        add_bone(data,f"Foot.{s}",(sgn*.14,.01,.14),(sgn*.14,-.13,.09),f"Leg.{s}")
        add_bone(data,f"Arm.{s}",(sgn*.14,-.06,.51),(sgn*.23,-.21,.40),"Body")
    bpy.ops.object.mode_set(mode="OBJECT")
    for obj in [o for o in bpy.context.scene.objects if o.type=="MESH"]:
        n=obj.name.lower(); bone="Body"
        if "head" in n or "muzzle" in n or "eye" in n or "iris" in n or "pupil" in n or "brow" in n or "horn" in n or "nostril" in n or "smile" in n or "jaw" in n:
            bone="Head"
        elif "tail" in n or "back scale" in n:
            bone="Tail.02"
        elif "wing" in n:
            bone="Wing.L" if " l" in n else "Wing.R"
        elif "leg l" in n or "foot l" in n or "claw l" in n:
            bone="Foot.L" if "foot" in n or "claw" in n else "Leg.L"
        elif "leg r" in n or "foot r" in n or "claw r" in n:
            bone="Foot.R" if "foot" in n or "claw" in n else "Leg.R"
        elif "forelimb l" in n or "paw l" in n: bone="Arm.L"
        elif "forelimb r" in n or "paw r" in n: bone="Arm.R"
        elif "neck" in n or "crest" in n: bone="Neck"
        elif "belly" in n or "chest" in n: bone="Body"
        if "articulated tail" in n:
            a=obj.vertex_groups.new(name="Tail.01"); b=obj.vertex_groups.new(name="Tail.02"); c=obj.vertex_groups.new(name="Tail.03")
            for v in obj.data.vertices:
                y=v.co.y
                if y<=.45: a.add([v.index],1.0,"REPLACE")
                elif y<.70:
                    weight=(y-.45)/.25; a.add([v.index],1-weight,"REPLACE"); b.add([v.index],weight,"REPLACE")
                elif y<.88:
                    weight=(y-.70)/.18; b.add([v.index],1-weight,"REPLACE"); c.add([v.index],weight,"REPLACE")
                else: c.add([v.index],1.0,"REPLACE")
        else:
            group=obj.vertex_groups.new(name=bone)
            group.add(list(range(len(obj.data.vertices))),1.0,"REPLACE")
        mod=obj.modifiers.new("Pixel skin","ARMATURE"); mod.object=arm
        world=obj.matrix_world.copy(); obj.parent=arm; obj.matrix_world=world
    return arm


def add_actions(arm, names):
    """Create distinct short clips on a single humanoid rig for preview and retargeting tests."""
    poses={
        "Idle": {"Spine":(0,.025,0),"Head":(0,-.025,0)},
        "Walk": {"UpperLeg.L":(.38,0,0),"UpperLeg.R":(-.38,0,0),"UpperArm.L":(-.24,0,0),"UpperArm.R":(.24,0,0)},
        "Run": {"UpperLeg.L":(.72,0,0),"UpperLeg.R":(-.72,0,0),"UpperArm.L":(-.48,0,0),"UpperArm.R":(.48,0,0)},
        "Jump": {"UpperLeg.L":(-.28,0,0),"UpperLeg.R":(-.28,0,0),"UpperArm.L":(-.75,0,0),"UpperArm.R":(-.75,0,0)},
        "Fall": {"Spine":(.15,0,0),"UpperArm.L":(-.95,0,0),"UpperArm.R":(-.95,0,0)},
        "Land": {"Hips":(0,0,-.1),"UpperLeg.L":(.25,0,0),"UpperLeg.R":(.25,0,0)},
        "Interact": {"UpperArm.R":(-1.0,0,.12),"LowerArm.R":(-.5,0,0),"Head":(.08,0,0)},
        "Cast": {"UpperArm.R":(-1.15,0,-.22),"LowerArm.R":(-.7,0,0),"Spine":(-.12,0,0)},
        "Celebrate": {"UpperArm.L":(-1.7,0,0),"UpperArm.R":(-1.7,0,0),"Spine":(-.1,0,0)},
    }
    for name in names:
        action=bpy.data.actions.new(name)
        arm.animation_data_create()
        arm.animation_data.action=action
        locomotion=name in ("Walk","Run")
        frames=[(1,-1),(6,1),(11,-1),(16,1),(21,-1)] if locomotion else [(1,0),(10,1),(20,0)]
        for frame,factor in frames:
            for pb in arm.pose.bones:
                pb.rotation_mode="XYZ"
                pose=poses[name].get(pb.name,(0,0,0))
                pb.rotation_euler=tuple(value*factor for value in pose)
                pb.keyframe_insert("rotation_euler",frame=frame,group=pb.name)
                if name=="Jump" and pb.name=="Root":
                    pb.location=(0,0,.20*factor)
                    pb.keyframe_insert("location",frame=frame,group=pb.name)
                elif name!="Jump" and pb.name=="Root":
                    pb.location=(0,0,0)
                    pb.keyframe_insert("location",frame=frame,group=pb.name)
        action.frame_range=(1,20)
        track=arm.animation_data.nla_tracks.new()
        track.name=name
        strip=track.strips.new(name,1,action)
        strip.action_frame_start=1
        strip.action_frame_end=20
        arm.animation_data.action=None
    arm.animation_data.use_nla=True


def render_turntable(arm, name):
    scene=bpy.context.scene
    scene.render.engine="BLENDER_EEVEE"
    scene.render.resolution_x=720
    scene.render.resolution_y=900
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.world.color=(.17,.17,.17)
    # Neutral studio setup for readable front/side/back comparison renders.
    for name_light, loc, power, size, color in [
        ("Key",(3,-4,4),520,4,(1.0,.83,.68)),
        ("Fill",(-4,-2,2.4),360,3,(.69,.75,1.0)),
        ("Rim",(0,3,3.8),620,3,(.72,.63,1.0)),
    ]:
        data=bpy.data.lights.new(name_light,"AREA")
        data.energy=power; data.shape="DISK"; data.size=size; data.color=color
        light=bpy.data.objects.new(name_light,data)
        scene.collection.objects.link(light)
        light.location=loc
        light.rotation_euler=(Vector((0,0,.9))-light.location).to_track_quat("-Z","Y").to_euler()
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.015))
    bpy.context.object.name="Render only / floor"
    bpy.context.object.data.materials.append(material("Studio warm floor",(.11,.085,.16)))
    camera_data=bpy.data.cameras.new(name+"_ShowcaseCamera")
    camera=bpy.data.objects.new(name+"_ShowcaseCamera",camera_data)
    scene.collection.objects.link(camera)
    scene.camera=camera
    camera.data.type="ORTHO"; camera.data.ortho_scale=2.35
    target=Vector((0,0,0.87))
    views=[("front",(0,-5,1.4)),("side",(5,0,1.4)),("back",(0,5,1.4)),("perspective",(3,-4,2.4))]
    for label,pos in views:
        camera.location=pos
        camera.rotation_euler=(target-Vector(pos)).to_track_quat("-Z","Y").to_euler()
        scene.render.filepath=str(OUT/f"{name.lower()}-{label}.png")
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(camera,do_unlink=True)


def export_glb(arm, name, clips):
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for obj in bpy.context.scene.objects:
        if obj.type=="MESH" and obj.name.startswith(name + " /"):
            obj.select_set(True)
    bpy.context.view_layer.objects.active=arm
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
        use_selection=True,export_animations=True,export_nla_strips=True,
        export_force_sampling=True,export_yup=True,export_apply=True)


def main():
    clear()
    kira=create_kira()
    clips=["Idle","Walk","Run","Jump","Fall","Land","Interact","Cast","Celebrate"]
    add_actions(kira,clips)
    bpy.context.scene.frame_set(1)
    render_turntable(kira,"Kira")
    export_glb(kira,"Kira",clips)
    (OUT/"kira-candidate.txt").write_text("Original Blender character candidate; separate from gameplay.\n"
        f"Bones: {len(kira.data.bones)}\nClips: {', '.join(clips)}\n",encoding="utf-8")
    clear()
    pixel=create_pixel()
    pixel_clips=["Idle","Walk","Run","Jump","Fall","Land","Interact","Cast","Celebrate"]
    # The dragon's nine emotional/locomotion clips have separate names for later scene routing.
    pixel_poses={
        "Idle":{"Body":(0,0,.025),"Head":(.03,0,0),"Tail.02":(0,.06,0)},
        "Walk":{"Leg.L":(.3,0,0),"Leg.R":(-.3,0,0),"Tail.02":(0,.12,0),"Wing.L":(0,.72,0),"Wing.R":(0,-.72,0)},
        "Run":{"Leg.L":(.6,0,0),"Leg.R":(-.6,0,0),"Tail.02":(0,.2,0),"Wing.L":(0,.42,0),"Wing.R":(0,-.42,0)},
        "Jump":{"Leg.L":(-.35,0,0),"Leg.R":(-.35,0,0),"Wing.L":(0,.55,0),"Wing.R":(0,-.55,0)},
        "Fall":{"Head":(.12,0,0),"Wing.L":(0,-.45,0),"Wing.R":(0,.45,0)},
        "Land":{"Body":(0,0,-.10),"Leg.L":(.3,0,0),"Leg.R":(.3,0,0),"Wing.L":(0,-.35,0),"Wing.R":(0,.35,0)},
        "Interact":{"Head":(-.08,0,0),"Arm.R":(.35,0,0),"Wing.R":(0,-.18,0)},
        "Cast":{"Head":(-.12,0,0),"Wing.L":(0,.72,0),"Wing.R":(0,-.72,0),"Tail.02":(0,-.2,0)},
        "Celebrate":{"Head":(-.12,0,0),"Wing.L":(0,1.1,0),"Wing.R":(0,-1.1,0),"Tail.02":(0,.35,0)},
    }
    # Transfer authored pose clips to Pixel's rig, which uses semantic names for companion behavior.
    pixel_names={"Idle":"Idle","Walk":"Fly","Run":"Hover","Jump":"Land","Fall":"Talk","Land":"Surprised","Interact":"Joy","Cast":"Thoughtful","Celebrate":"Support"}
    # Create animation tracks directly, with a returning pose to keep transitions blendable.
    for src,dst in pixel_names.items():
        action=bpy.data.actions.new(dst); pixel.animation_data_create(); pixel.animation_data.action=action
        flap=dst in ("Fly","Hover")
        frames=[(1,-1),(6,1),(11,-1),(16,1),(21,-1)] if flap else [(1,0),(10,1),(20,0)]
        for frame,factor in frames:
            for pb in pixel.pose.bones:
                pb.rotation_mode="XYZ"
                rot=pixel_poses[src].get(pb.name,(0,0,0))
                pb.rotation_euler=tuple(value*factor for value in rot)
                pb.keyframe_insert("rotation_euler",frame=frame,group=pb.name)
                if dst in ("Fly","Hover") and pb.name=="Root":
                    pb.location=(0,0,.025*factor)
                    pb.keyframe_insert("location",frame=frame,group=pb.name)
        track=pixel.animation_data.nla_tracks.new(); track.name=dst
        strip=track.strips.new(dst,1,action); strip.action_frame_start=1; strip.action_frame_end=20
        pixel.animation_data.action=None
    pixel.animation_data.use_nla=True
    bpy.context.scene.frame_set(1)
    render_turntable(pixel,"Pixel")
    export_glb(pixel,"Pixel",pixel_names.values())
    (OUT/"pixel-candidate.txt").write_text("Original Blender companion candidate; separate from gameplay.\n"
        f"Bones: {len(pixel.data.bones)}\nClips: {', '.join(pixel_names.values())}\n",encoding="utf-8")
    print("Kira and Pixel candidates:", OUT)


if __name__=="__main__":
    main()
