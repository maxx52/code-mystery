import argparse
import ctypes
import hashlib
import json
import math
import os
from pathlib import Path
import struct
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree


ASSET_BUDGETS = {
    "tower": (5_000, 15_000, 10_000),
    "academy": (20_000, 50_000, 35_000),
    "tree": (2_000, 8_000, 5_000),
    "heroine": (15_000, 30_000, 22_500),
    "pixel": (8_000, 20_000, 14_000),
}


def arguments():
    parser = argparse.ArgumentParser(allow_abbrev=False)
    parser.add_argument("--input", type=str, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--height", type=float)
    parser.add_argument("--yaw", type=float, default=0)
    parser.add_argument("--ratio", type=float, default=1)
    parser.add_argument("--asset-type", choices=tuple(ASSET_BUDGETS))
    parser.add_argument("--target-triangles", type=int)
    parser.add_argument("--max-surface-error", type=float, default=0.01)
    parser.add_argument("--unwrap", action="store_true")
    parser.add_argument("--bake-resolution", type=int, choices=(512, 1024, 2048), default=1024)
    parser.add_argument("--compare", action="store_true")
    parser.add_argument("--no-clean", dest="clean", action="store_false")
    parser.set_defaults(clean=True)
    parser.add_argument("--roughness", type=float)
    parser.add_argument("--metallic", type=float)
    parser.add_argument("--normals", action="store_true")
    parser.add_argument("--strict", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if args.height is not None and (not math.isfinite(args.height) or args.height <= 0):
        parser.error("--height must be finite and positive")
    if not math.isfinite(args.yaw) or not 0.1 <= args.ratio <= 1:
        parser.error("Expected finite yaw and a ratio between 0.1 and 1")
    if args.target_triangles is not None and args.target_triangles < 4:
        parser.error("--target-triangles must be at least 4")
    if not math.isfinite(args.max_surface_error) or not 0 < args.max_surface_error <= 0.1:
        parser.error("--max-surface-error must be between 0 and 0.1 of the bounding-box diagonal")
    if any(value is not None and not 0 <= value <= 1
           for value in (args.roughness, args.metallic)):
        parser.error("PBR factors must be between 0 and 1")
    return args


def require_finished(result):
    if "FINISHED" not in result:
        raise RuntimeError(f"Blender operation failed: {result}")


def import_model(source):
    operators = {
        ".glb": bpy.ops.import_scene.gltf,
        ".gltf": bpy.ops.import_scene.gltf,
        ".fbx": bpy.ops.import_scene.fbx,
        ".obj": bpy.ops.wm.obj_import,
    }
    operator = operators.get(source.suffix.lower())
    if operator is None:
        raise ValueError(f"Unsupported format: {source.suffix}")
    require_finished(operator(filepath=str(source)))
    # TripoSR bakes a sibling texture.png and its MTL reference may be left
    # unloaded by Blender's OBJ importer when invoked in background mode.
    # Explicitly load and connect that image so the downstream GLB embeds it.
    baked_texture = source.with_name("texture.png")
    if source.suffix.lower() == ".obj" and baked_texture.is_file():
        image = bpy.data.images.load(str(baked_texture), check_existing=False)
        image.reload()
        image.pack()
        for obj in bpy.context.scene.objects:
            if obj.type != "MESH":
                continue
            for slot in obj.material_slots:
                mat = slot.material
                if not mat:
                    continue
                mat.use_nodes = True
                nodes = mat.node_tree.nodes
                for node in list(nodes):
                    if node.type == "TEX_IMAGE" and node.image and \
                            Path(bpy.path.abspath(node.image.filepath)).name.lower() == "texture.png":
                        nodes.remove(node)
                shader = next((node for node in nodes if node.type == "BSDF_PRINCIPLED"), None)
                if shader is None:
                    shader = nodes.new("ShaderNodeBsdfPrincipled")
                texture = nodes.new("ShaderNodeTexImage")
                texture.image = image
                mat.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
        for stale in list(bpy.data.images):
            if stale != image and stale.source == "FILE" and \
                    Path(stale.filepath).name.lower() == "texture.png" and not stale.users:
                bpy.data.images.remove(stale)


def material(name, color, metallic, roughness):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    shader = result.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return result


def demo_model():
    stone = material("Ivory ceramic", (0.73, 0.60, 0.44), 0.02, 0.38)
    brass = material("Brushed gold", (0.75, 0.42, 0.10), 0.72, 0.27)
    purple = material("Amethyst glaze", (0.24, 0.075, 0.44), 0.26, 0.24)
    teal = material("Turquoise enamel", (0.045, 0.45, 0.37), 0.35, 0.30)
    # Revolved profile with scalloped ribs and a continuous UV seam.
    profile = [
        (0.001, 0.00), (0.53, 0.00), (0.63, 0.07), (0.63, 0.13),
        (0.55, 0.19), (0.42, 0.23), (0.39, 0.30), (0.49, 0.42),
        (0.53, 0.68), (0.50, 0.96), (0.40, 1.18), (0.32, 1.28),
        (0.36, 1.34), (0.57, 1.40), (0.54, 1.47), (0.42, 1.53),
        (0.29, 1.64), (0.18, 1.76), (0.11, 1.90), (0.15, 1.96),
        (0.09, 2.03), (0.001, 2.11),
    ]
    sides = 96
    vertices, faces, coordinates = [], [], []
    for row, (radius, z) in enumerate(profile):
        for side in range(sides):
            angle = math.tau * side / sides
            flute = 0.035 * math.cos(angle * 8 + z * 1.8) if 7 <= row <= 10 else 0
            vertices.append(((radius + flute) * math.cos(angle),
                             (radius + flute) * math.sin(angle), z))
    for row in range(len(profile) - 1):
        for side in range(sides):
            start = row * sides
            next_side = (side + 1) % sides
            faces.append((start + side, start + next_side,
                          start + sides + next_side, start + sides + side))
            coordinates.append(((side / sides, 0.78 * row / (len(profile) - 1)),
                                ((side + 1) / sides, 0.78 * row / (len(profile) - 1)),
                                ((side + 1) / sides, 0.78 * (row + 1) / (len(profile) - 1)),
                                (side / sides, 0.78 * (row + 1) / (len(profile) - 1))))
    for cap, row in enumerate((0, len(profile) - 1)):
        ring = list(range(row * sides, (row + 1) * sides))
        if row == 0:
            ring.reverse()
        faces.append(ring)
        coordinates.append(tuple((0.12 + 0.24 * cap + 0.09 * math.cos(math.tau * i / sides),
                                  0.89 + 0.09 * math.sin(math.tau * i / sides))
                                 for i in range(sides)))
    mesh = bpy.data.meshes.new("Fluted profile")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    uv = mesh.uv_layers.new(name="UVMap")
    for mat in (stone, brass, purple, teal):
        mesh.materials.append(mat)
    for face, coords in zip(mesh.polygons, coordinates):
        row, side = divmod(face.index, sides)
        face.use_smooth = row < len(profile) - 1
        if row in (2, 5, 6, 11, 12, 14, 18, 19):
            face.material_index = 1
        elif 7 <= row <= 10:
            face.material_index = 1 if side % 12 in (0, 1) else 3
        elif 13 <= row <= 17:
            face.material_index = 2
        for loop_index, point in zip(face.loop_indices, coords):
            uv.data[loop_index].uv = point
    obj = bpy.data.objects.new("Academy Lantern", mesh)
    bpy.context.collection.objects.link(obj)


def meshes():
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def bounds(objects):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    points = []
    for obj in objects:
        evaluated = obj.evaluated_get(depsgraph)
        if evaluated.data.vertices:
            points.extend(evaluated.matrix_world @ Vector(p) for p in evaluated.bound_box)
    if not points or any(not math.isfinite(v) for point in points for v in point):
        raise ValueError("No finite mesh bounds")
    return tuple(Vector(fn(p[i] for p in points) for i in range(3)) for fn in (min, max))


def animation_data(obj):
    data = obj.animation_data
    return bool(data and (data.action or len(data.nla_tracks) or len(data.drivers)))


def normalize(objects, height, yaw):
    roots = [obj for obj in bpy.context.scene.objects if not obj.parent]
    pivot = bpy.data.objects.new("Asset normalization", None)
    bpy.context.collection.objects.link(pivot)
    for obj in roots:
        obj.parent = pivot
    pivot.rotation_euler.z = math.radians(yaw)
    bpy.context.view_layer.update()
    low, high = bounds(objects)
    if height is not None and high.z - low.z <= 1e-8:
        raise ValueError("Cannot normalize a model with zero height")
    factor = height / (high.z - low.z) if height is not None else 1
    pivot.scale = (factor,) * 3
    pivot.location = -factor * Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
    bpy.context.view_layer.update()


def triangles(mesh):
    mesh.calc_loop_triangles()
    return len(mesh.loop_triangles)


def topology_report(mesh):
    edit = bmesh.new()
    try:
        edit.from_mesh(mesh)
        boundary = sum(len(edge.link_faces) == 1 for edge in edit.edges)
        nonmanifold = sum(len(edge.link_faces) != 2 for edge in edit.edges)
        loose_edges = sum(not edge.link_faces for edge in edit.edges)
        loose_vertices = sum(not vertex.link_edges for vertex in edit.verts)
        unseen = set(edit.faces)
        components = 0
        while unseen:
            components += 1
            stack = [unseen.pop()]
            while stack:
                face = stack.pop()
                for edge in face.edges:
                    for neighbor in edge.link_faces:
                        if neighbor in unseen:
                            unseen.remove(neighbor)
                            stack.append(neighbor)
        return {"connected_face_components": components, "boundary_edges": boundary,
                "nonmanifold_edges": nonmanifold, "loose_edges": loose_edges,
                "loose_vertices": loose_vertices}
    finally:
        edit.free()


def uv_overlap_report(mesh):
    uv = mesh.uv_layers.active
    if not uv:
        return {"checked": True, "overlapping_triangle_pairs": None, "comparisons": 0}
    mesh.calc_loop_triangles()
    cells, triangles_uv = {}, []
    cell_size = 32
    skipped_large = 0
    for tri_index, tri in enumerate(mesh.loop_triangles):
        points = [tuple(uv.data[loop].uv) for loop in tri.loops]
        if any(not all(math.isfinite(value) for value in point) for point in points):
            continue
        min_x = math.floor(min(point[0] for point in points) * cell_size)
        max_x = math.floor(max(point[0] for point in points) * cell_size)
        min_y = math.floor(min(point[1] for point in points) * cell_size)
        max_y = math.floor(max(point[1] for point in points) * cell_size)
        occupied = (max_x - min_x + 1) * (max_y - min_y + 1)
        if occupied > 4096:
            skipped_large += 1
            continue
        triangles_uv.append((set(tri.vertices), points))
        record_index = len(triangles_uv) - 1
        for x in range(min_x, max_x + 1):
            for y in range(min_y, max_y + 1):
                cells.setdefault((x, y), []).append(record_index)

    def overlaps(a, b):
        for tri in (a, b):
            for index in range(3):
                p, q = tri[index], tri[(index + 1) % 3]
                axis = (-(q[1] - p[1]), q[0] - p[0])
                pa = [point[0] * axis[0] + point[1] * axis[1] for point in a]
                pb = [point[0] * axis[0] + point[1] * axis[1] for point in b]
                if min(max(pa), max(pb)) - max(min(pa), min(pb)) <= 1e-10:
                    return False
        return True

    pairs, count, overlap_count = set(), 0, 0
    truncated = False
    comparison_limit = 1_000_000
    for indices in cells.values():
        for left in range(len(indices)):
            for right in range(left + 1, len(indices)):
                a, b = indices[left], indices[right]
                if a == b:
                    continue
                pair = (a, b) if a < b else (b, a)
                if pair in pairs:
                    continue
                pairs.add(pair)
                if len(pairs) > comparison_limit:
                    truncated = True
                    break
                va, pa = triangles_uv[a]
                vb, pb = triangles_uv[b]
                if len(va & vb) >= 2:
                    continue
                count += 1
                if overlaps(pa, pb):
                    overlap_count += 1
            if truncated:
                break
        if truncated:
            break
    return {"checked": skipped_large == 0 and not truncated,
            "overlapping_triangle_pairs": overlap_count,
            "comparisons": count, "large_uv_triangles_skipped": skipped_large,
            "comparison_limit_reached": truncated}


def clean_mesh(obj):
    mesh = obj.data
    protected = bool(mesh.shape_keys or obj.vertex_groups or obj.find_armature() or
                     animation_data(obj))
    before = {"vertices": len(mesh.vertices), "triangles": triangles(mesh)}
    if protected:
        return {"before": before, "after": before.copy(), "removed_vertices": 0,
                "removed_triangles": 0, "normals_recalculated": False,
                "skipped_reason": "skinned, animated, or shape-key mesh; topology is protected"}
    diagonal = max(obj.dimensions.length, 1e-6)
    merge_distance = max(diagonal * 1e-6, 1e-8)
    degenerate_distance = max(diagonal * 1e-8, 1e-10)
    edit = bmesh.new()
    try:
        edit.from_mesh(mesh)
        bmesh.ops.remove_doubles(edit, verts=list(edit.verts), dist=merge_distance)
        bmesh.ops.dissolve_degenerate(edit, edges=list(edit.edges), dist=degenerate_distance)
        loose_edges = [edge for edge in edit.edges if not edge.link_faces]
        if loose_edges:
            bmesh.ops.delete(edit, geom=loose_edges, context="EDGES")
        loose_vertices = [vertex for vertex in edit.verts if not vertex.link_edges]
        if loose_vertices:
            bmesh.ops.delete(edit, geom=loose_vertices, context="VERTS")
        degenerate_faces = [face for face in edit.faces if face.calc_area() <= degenerate_distance ** 2]
        if degenerate_faces:
            bmesh.ops.delete(edit, geom=degenerate_faces, context="FACES")
        bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
        edit.normal_update()
        edit.to_mesh(mesh)
    finally:
        edit.free()
    mesh.update()
    after = {"vertices": len(mesh.vertices), "triangles": triangles(mesh)}
    return {"before": before, "after": after,
            "removed_vertices": max(0, before["vertices"] - after["vertices"]),
            "removed_triangles": max(0, before["triangles"] - after["triangles"]),
            "normals_recalculated": True, "merge_distance": merge_distance,
            "degenerate_distance": degenerate_distance}


def available_memory_bytes():
    if hasattr(ctypes, "windll"):
        class MemoryStatus(ctypes.Structure):
            _fields_ = [("dwLength", ctypes.c_ulong), ("dwMemoryLoad", ctypes.c_ulong),
                        ("ullTotalPhys", ctypes.c_ulonglong), ("ullAvailPhys", ctypes.c_ulonglong),
                        ("ullTotalPageFile", ctypes.c_ulonglong),
                        ("ullAvailPageFile", ctypes.c_ulonglong),
                        ("ullTotalVirtual", ctypes.c_ulonglong),
                        ("ullAvailVirtual", ctypes.c_ulonglong),
                        ("ullAvailExtendedVirtual", ctypes.c_ulonglong)]
        status = MemoryStatus()
        status.dwLength = ctypes.sizeof(status)
        if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):
            return int(status.ullAvailPhys)
    try:
        return int(os.sysconf("SC_AVPHYS_PAGES") * os.sysconf("SC_PAGE_SIZE"))
    except (ValueError, OSError, AttributeError):
        return None


def smart_unwrap_and_bake(objects, resolution, warnings):
    estimated = resolution * resolution * 4 * 32
    available = available_memory_bytes()
    reserve = 1 * 1024 ** 3
    if available is not None and available < estimated + reserve:
        raise MemoryError(f"UV bake needs about {estimated / 1024**2:.0f} MiB plus a 1 GiB reserve; "
                          f"only {available / 1024**2:.0f} MiB is available")
    results = []
    scene = bpy.context.scene
    previous_engine = scene.render.engine
    for obj in objects:
        if obj.data.shape_keys or obj.find_armature() or obj.vertex_groups or animation_data(obj):
            warnings.append(f"{obj.name}: unwrap/rebake skipped to protect skinning, animation, or shape keys")
            results.append({"object": obj.name, "status": "skipped_protected"})
            continue
        source = obj.copy()
        source.data = obj.data.copy()
        source.name = obj.name + " UV bake source"
        obj.users_collection[0].objects.link(source)
        original_data = obj.data.copy()
        obj.data = original_data
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(island_margin=0.005)
        bpy.ops.object.mode_set(mode="OBJECT")

        image = bpy.data.images.new(f"{obj.name} baked {resolution}", width=resolution,
                                    height=resolution, alpha=True)
        baked = bpy.data.materials.new(f"{obj.name} baked PBR")
        baked.use_nodes = True
        baked.node_tree.nodes.clear()
        shader = baked.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
        output = baked.node_tree.nodes.new("ShaderNodeOutputMaterial")
        baked.node_tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])
        target_texture = baked.node_tree.nodes.new("ShaderNodeTexImage")
        target_texture.image = image
        baked.node_tree.nodes.active = target_texture
        obj.data.materials.clear()
        obj.data.materials.append(baked)
        for polygon in obj.data.polygons:
            polygon.material_index = 0

        scene.render.engine = "CYCLES"
        scene.cycles.samples = 1
        scene.render.bake.use_pass_color = True
        scene.render.bake.use_pass_direct = False
        scene.render.bake.use_pass_indirect = False
        scene.render.bake.margin = 8
        scene.render.bake.use_selected_to_active = True
        scene.render.bake.cage_extrusion = max(obj.dimensions) * 0.01
        bpy.ops.object.select_all(action="DESELECT")
        source.select_set(True)
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        try:
            require_finished(bpy.ops.object.bake(type="DIFFUSE"))
            image.pack()
            baked.node_tree.links.new(target_texture.outputs["Color"],
                                      shader.inputs["Base Color"])
        except Exception:
            obj.data.materials.clear()
            obj.data.materials.append(baked)
            bpy.data.objects.remove(source, do_unlink=True)
            raise
        bpy.data.objects.remove(source, do_unlink=True)
        results.append({"object": obj.name, "status": "rebaked", "resolution": resolution,
                        "estimated_bake_buffer_bytes": estimated,
                        "available_memory_before_bake_bytes": available})
    scene.render.engine = previous_engine
    return results


def approximate_surface_error(source_mesh, candidate_mesh):
    def tree_from_mesh(mesh):
        edit = bmesh.new()
        try:
            edit.from_mesh(mesh)
            return BVHTree.FromBMesh(edit)
        finally:
            edit.free()

    source_bvh = tree_from_mesh(source_mesh)
    candidate_bvh = tree_from_mesh(candidate_mesh)
    if source_bvh is None or candidate_bvh is None:
        return {"mean": 0.0, "maximum": 0.0}

    def samples(mesh, limit=12000):
        step = max(1, math.ceil(len(mesh.vertices) / limit))
        return [mesh.vertices[index].co for index in range(0, len(mesh.vertices), step)]

    def distances(points, tree):
        found = [result[3] for point in points
                 if (result := tree.find_nearest(point)) is not None and result[3] is not None]
        return found or [0.0]

    deviations = distances(samples(source_mesh), candidate_bvh) + \
        distances(samples(candidate_mesh), source_bvh)
    diagonal = max(source_mesh.vertices[0].co.length if source_mesh.vertices else 0.0, 1e-6)
    min_co = Vector((min(v.co.x for v in source_mesh.vertices),
                     min(v.co.y for v in source_mesh.vertices),
                     min(v.co.z for v in source_mesh.vertices)))
    max_co = Vector((max(v.co.x for v in source_mesh.vertices),
                     max(v.co.y for v in source_mesh.vertices),
                     max(v.co.z for v in source_mesh.vertices)))
    diagonal = max((max_co - min_co).length, diagonal)
    return {"mean": sum(deviations) / len(deviations), "maximum": max(deviations),
            "mean_relative": (sum(deviations) / len(deviations)) / diagonal,
            "maximum_relative": max(deviations) / diagonal, "sample_count": len(deviations)}


def decimate_preserving_shape(obj, source_mesh, target, max_error):
    start = triangles(obj.data)
    if target is None or target >= start:
        return {"before": start, "target": target, "after": start,
                "surface_error": {"mean_relative": 0.0, "maximum_relative": 0.0},
                "target_met": target is None or start <= target, "status": "not_needed"}
    if obj.data.shape_keys or obj.vertex_groups or obj.find_armature() or animation_data(obj):
        return {"before": start, "target": target, "after": start, "target_met": False,
                "status": "skipped_protected"}
    low, high = max(0.01, target / start), 1.0
    best_ratio, best_error = None, None
    for _ in range(7):
        ratio = (low + high) / 2 if best_ratio is None else (low + high) / 2
        modifier = obj.modifiers.new("Silhouette-safe LOD candidate", "DECIMATE")
        modifier.ratio = ratio
        modifier.delimit = {"SEAM", "MATERIAL"}
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        candidate = evaluated.to_mesh()
        try:
            error = approximate_surface_error(source_mesh, candidate)
            count = triangles(candidate)
        finally:
            evaluated.to_mesh_clear()
            obj.modifiers.remove(modifier)
        if error.get("maximum_relative", 0.0) <= max_error:
            best_ratio, best_error = ratio, error
            high = ratio
        else:
            low = ratio
    if best_ratio is None:
        return {"before": start, "target": target, "after": start, "target_met": False,
                "status": "preserved_original_no_safe_ratio", "max_surface_error_limit": max_error}
    modifier = obj.modifiers.new("Silhouette-safe LOD", "DECIMATE")
    modifier.ratio = best_ratio
    modifier.delimit = {"SEAM", "MATERIAL"}
    bpy.context.view_layer.objects.active = obj
    require_finished(bpy.ops.object.modifier_apply(modifier=modifier.name))
    after = triangles(obj.data)
    return {"before": start, "target": target, "after": after, "ratio": best_ratio,
            "surface_error": best_error, "max_surface_error_limit": max_error,
            "target_met": after <= target, "status": "optimized" if after < start else "unchanged"}


def process_meshes(objects, args, warnings, source_meshes, targets):
    fallback = None
    cleanup = {}
    decimation = {}
    for obj in objects:
        if obj.data.users > 1:
            obj.data = obj.data.copy()
        mesh = obj.data
        if not mesh.materials or any(slot.material is None for slot in obj.material_slots):
            fallback = fallback or material("Default PBR", (0.50, 0.48, 0.44), 0, 0.55)
            if not mesh.materials:
                mesh.materials.append(fallback)
            for slot in obj.material_slots:
                if slot.material is None:
                    slot.material = fallback
            warnings.append(f"{obj.name}: assigned missing material")
        deformed = bool(mesh.shape_keys or obj.vertex_groups or obj.constraints or
                        animation_data(obj) or obj.modifiers or obj.find_armature())
        if args.clean:
            cleanup[obj.name] = clean_mesh(obj)
        if args.normals:
            if mesh.has_custom_normals or mesh.shape_keys:
                warnings.append(f"{obj.name}: preserved custom normals or shape keys")
            else:
                edit = bmesh.new()
                try:
                    edit.from_mesh(mesh)
                    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
                    edit.to_mesh(mesh)
                    mesh.update()
                finally:
                    edit.free()
        target = targets.get(obj.as_pointer())
        if target is not None:
            if deformed:
                decimation[obj.name] = {"target": target, "before": triangles(mesh),
                                        "after": triangles(mesh), "target_met": False,
                                        "status": "skipped_protected"}
                warnings.append(f"{obj.name}: optimization skipped to protect deformation data")
            else:
                decimation[obj.name] = decimate_preserving_shape(
                    obj, source_meshes[obj.as_pointer()], target, args.max_surface_error)
    return cleanup, decimation


def configure_pbr(objects, args, warnings):
    materials = {slot.material for obj in objects for slot in obj.material_slots}
    for shader_input, value in (("Roughness", args.roughness), ("Metallic", args.metallic)):
        if value is None:
            continue
        for mat in materials:
            nodes = mat.node_tree.nodes if mat and mat.node_tree else ()
            for node in nodes:
                if node.type == "BSDF_PRINCIPLED":
                    socket = node.inputs[shader_input]
                    if socket.is_linked:
                        warnings.append(f"{mat.name}: preserved connected {shader_input} map")
                    else:
                        socket.default_value = value


def inspect(objects, warnings):
    rows = []
    for obj in objects:
        mesh = obj.data
        triangles_count = triangles(mesh)
        if not triangles_count:
            warnings.append(f"{obj.name}: no triangles")
        if any(not all(map(math.isfinite, vertex.co)) for vertex in mesh.vertices):
            raise ValueError(f"{obj.name}: non-finite vertex coordinates")
        degenerate = sum(t.area <= 1e-12 for t in mesh.loop_triangles)
        if degenerate:
            warnings.append(f"{obj.name}: {degenerate} degenerate triangles")
        uv = mesh.uv_layers.active
        if not uv:
            warnings.append(f"{obj.name}: missing active UV")
        else:
            coords = [item.uv.copy() for item in uv.data]
            invalid = sum(not all(map(math.isfinite, point)) for point in coords)
            if invalid:
                warnings.append(f"{obj.name}: {invalid} non-finite UV coordinates")
            collapsed = 0
            for tri in mesh.loop_triangles:
                a, b, c = (coords[i] for i in tri.loops)
                collapsed += abs((b - a).cross(c - a)) <= 1e-12
            if collapsed:
                warnings.append(f"{obj.name}: {collapsed} collapsed UV triangles")
        for slot in obj.material_slots:
            mat = slot.material
            if not mat or not mat.node_tree or not any(
                n.type == "BSDF_PRINCIPLED" for n in mat.node_tree.nodes
            ):
                warnings.append(f"{obj.name}: material without Principled BSDF")
        topology = topology_report(mesh)
        interior_nonmanifold = max(0, topology["nonmanifold_edges"] - topology["boundary_edges"])
        if interior_nonmanifold:
            warnings.append(f"{obj.name}: {interior_nonmanifold} non-manifold interior edges")
        uv_overlap = uv_overlap_report(mesh)
        if uv_overlap["overlapping_triangle_pairs"]:
            warnings.append(f"{obj.name}: {uv_overlap['overlapping_triangle_pairs']} overlapping UV triangle pairs")
        rows.append({"name": obj.name, "vertices": len(mesh.vertices),
                     "triangles": triangles_count, "uv_layers": len(mesh.uv_layers),
                     "materials": [s.material.name for s in obj.material_slots if s.material],
                     "topology": topology, "uv_overlap": uv_overlap})
    for image in bpy.data.images:
        if image.source == "FILE" and not image.packed_file and not image.has_data:
            warnings.append(f"Texture may be missing or unloaded: {image.name}")
    return rows


def inspect_glb(path, warnings):
    with path.open("rb") as stream:
        magic, version, length, size, kind = struct.unpack("<4sIII4s", stream.read(20))
        if (magic, version, length, kind) != (b"glTF", 2, path.stat().st_size, b"JSON"):
            raise ValueError("Invalid exported GLB header")
        doc = json.loads(stream.read(size))
    if not doc.get("meshes"):
        raise ValueError("GLB has no meshes")
    clips = []
    for clip in doc.get("animations", []):
        inputs = [doc["accessors"][s["input"]] for s in clip["samplers"]]
        start = min((a["min"][0] for a in inputs), default=0)
        end = max((a["max"][0] for a in inputs), default=0)
        name = clip.get("name", "")
        if not clip["channels"] or not math.isfinite(end - start) or end <= start:
            warnings.append(f"Animation {name!r}: empty or invalid time range")
        clips.append({"name": name, "channels": len(clip["channels"]),
                      "duration_seconds": round(end - start, 4)})
    image_bytes = sum(doc.get("bufferViews", [])[image["bufferView"]]["byteLength"]
                      for image in doc.get("images", [])
                      if "bufferView" in image and image["bufferView"] < len(doc.get("bufferViews", [])))
    return {"bytes": length, "gltf_version": doc.get("asset", {}).get("version"),
            "meshes": len(doc["meshes"]), "skins": len(doc.get("skins", [])),
            "materials": len(doc.get("materials", [])), "textures": len(doc.get("textures", [])),
            "images": len(doc.get("images", [])), "embedded_image_bytes": image_bytes,
            "animations": clips}


def babylon_fitness(exported, rows, warnings, asset_type, target):
    total_triangles = sum(row["triangles"] for row in rows)
    total_vertices = sum(row["vertices"] for row in rows)
    budget = None
    budget_status = "not_assessed"
    if asset_type:
        minimum, maximum, preferred = ASSET_BUDGETS[asset_type]
        budget = {"asset_type": asset_type, "minimum": minimum, "maximum": maximum,
                  "preferred": preferred, "requested_target": target}
        budget_status = "within_range" if minimum <= total_triangles <= maximum else "outside_guidance"
    issues = list(warnings)
    if exported.get("gltf_version") != "2.0":
        issues.append("glTF asset version is not 2.0")
    if exported.get("textures", 0) == 0:
        issues.append("no embedded textures found")
    if any(row["uv_layers"] == 0 for row in rows):
        issues.append("one or more meshes have no UV layer")
    if total_triangles > 100_000:
        issues.append("high triangle count may reduce mobile rendering performance")
    return {
        "loader_compatibility": "glTF 2.0 GLB; suitable for Babylon.js import",
        "glb_valid": exported.get("gltf_version") == "2.0" and exported.get("meshes", 0) > 0,
        "babylon_runtime_tested": False,
        "asset_type_budget": budget, "triangle_budget_status": budget_status,
        "triangles": total_triangles, "vertices": total_vertices,
        "geometry_memory_estimate_bytes": total_vertices * 32 + total_triangles * 12,
        "embedded_texture_bytes": exported.get("embedded_image_bytes", 0),
        "textures": exported.get("textures", 0), "materials": exported.get("materials", 0),
        "skins": exported.get("skins", 0), "animations": exported.get("animations", []),
        "readiness": "needs_art_review" if issues else "ready",
        "issues": issues,
    }


def render_views(model_path, output, prefix=""):
    # Reload the exported representation so previews reflect the actual delivery.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import_model(model_path)
    low, high = bounds(meshes())
    scene = bpy.context.scene
    center = (low + high) / 2
    size = max(high - low)
    if size <= 1e-8:
        raise ValueError("Model has no renderable extent")
    bpy.ops.mesh.primitive_plane_add(size=200 * size, location=(center.x, center.y, low.z - size * 0.002))
    bpy.context.object.data.materials.append(material("Preview floor", (0.09, 0.11, 0.16), 0, 0.8))
    world = bpy.data.worlds.new("Preview world")
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.37, 0.53, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.35
    scene.world = world
    for name, direction, power, color in (
        ("Key", (2, -3, 4), 550, (1, 0.82, 0.65)),
        ("Fill", (-3, -1, 2), 310, (0.62, 0.77, 1)),
        ("Rim", (1, 3, 3), 650, (0.77, 0.66, 1)),
    ):
        light = bpy.data.lights.new(name, "AREA")
        light.energy = power * size ** 2
        light.color = color
        light.shape = "DISK"
        light.size = 2 * size
        obj = bpy.data.objects.new(name, light)
        scene.collection.objects.link(obj)
        obj.location = center + Vector(direction) * size
        obj.rotation_euler = (center - obj.location).to_track_quat("-Z", "Y").to_euler()
    camera = bpy.data.cameras.new("Preview camera")
    camera.type = "ORTHO"
    camera.ortho_scale = 1.48 * (high - low).length
    camera.clip_start = max(size * 0.001, 0.000001)
    camera.clip_end = max(size * 200, 1)
    obj = bpy.data.objects.new("Preview camera", camera)
    scene.collection.objects.link(obj)
    scene.camera = obj
    scene.render.engine = "CYCLES"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 8
    scene.cycles.device = "CPU"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    names = ("front", "front-right", "right", "back", "back-left", "left")
    for index, name in enumerate(names):
        angle = math.radians(index * 60)
        direction = Vector((math.sin(angle), -math.cos(angle), 0.34))
        obj.location = center + direction.normalized() * (4 * size)
        obj.rotation_euler = (center - obj.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(output / f"{prefix}{name}.png")
        require_finished(bpy.ops.render.render(write_still=True))
    return [f"{prefix}{name}.png" for name in names]


def create_comparison(output):
    source = bpy.data.images.load(str(output / "source-front.png"), check_existing=False)
    optimized = bpy.data.images.load(str(output / "front.png"), check_existing=False)
    width, height = source.size
    result = bpy.data.images.new("Source vs optimized", width=width * 2, height=height, alpha=True)
    left = [0.0] * (width * height * 4)
    right = [0.0] * (width * height * 4)
    source.pixels.foreach_get(left)
    optimized.pixels.foreach_get(right)
    combined = [0.0] * (width * height * 8)
    for row in range(height):
        row_offset = row * width * 4
        out_offset = row * width * 8
        combined[out_offset:out_offset + width * 4] = left[row_offset:row_offset + width * 4]
        combined[out_offset + width * 4:out_offset + width * 8] = right[row_offset:row_offset + width * 4]
    result.pixels.foreach_set(combined)
    result.filepath_raw = str(output / "comparison.png")
    result.file_format = "PNG"
    result.save()
    mean_delta = sum(abs(a - b) for a, b in zip(left, right)) / max(1, len(left))
    return {"image": "comparison.png", "front_mean_absolute_pixel_difference": mean_delta,
            "pixel_scale": "linear RGBA 0..1"}


def export_glb(path):
    require_finished(bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB",
                                                export_cameras=False, export_lights=False))


def main():
    args = arguments()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    source = None if args.input == "--demo" else Path(args.input)
    digest = None
    if source:
        with source.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        import_model(source)
    else:
        demo_model()
    objects = meshes()
    if not objects or not sum(triangles(obj.data) for obj in objects):
        raise ValueError("The scene contains no triangulable mesh")
    normalize(objects, args.height, args.yaw)
    source_meshes = {obj.as_pointer(): obj.data.copy() for obj in objects}
    raw_triangles = sum(triangles(obj.data) for obj in objects)
    if args.compare:
        export_glb(args.output / "source.glb")

    warnings = []
    target_total = args.target_triangles
    if target_total is None and args.asset_type:
        target_total = ASSET_BUDGETS[args.asset_type][2]
    if target_total is None and args.ratio < 1:
        target_total = max(4, int(raw_triangles * args.ratio))
    targets = {}
    budget_limits = {}
    if target_total is not None:
        for obj in objects:
            share = triangles(obj.data) / raw_triangles
            targets[obj.as_pointer()] = max(4, round(target_total * share))
            maximum = ASSET_BUDGETS[args.asset_type][1] if args.asset_type else target_total
            budget_limits[obj.as_pointer()] = max(4, round(maximum * share))
    cleanup, decimation = process_meshes(objects, args, warnings, source_meshes, targets)
    for obj in objects:
        if obj.as_pointer() in decimation:
            result = decimation[obj.name]
            limit = budget_limits.get(obj.as_pointer())
            result["asset_budget_max"] = limit
            result["within_asset_budget"] = limit is None or result["after"] <= limit
            if not result["within_asset_budget"]:
                warnings.append(f"{obj.name}: could not meet the asset triangle ceiling within the silhouette error limit")
    uv_bake = smart_unwrap_and_bake(objects, args.bake_resolution, warnings) if args.unwrap else []
    configure_pbr(objects, args, warnings)
    low, high = bounds(objects)
    rows = inspect(objects, warnings)
    if not sum(row["triangles"] for row in rows):
        raise ValueError("Processing removed all triangles")
    actions = [action.name for action in bpy.data.actions if action.users]
    glb = args.output / "model.glb"
    export_glb(glb)
    exported = inspect_glb(glb, warnings)
    if any(obj.find_armature() for obj in objects) and not exported["skins"]:
        warnings.append("Source armature exists but the GLB has no skin")
    if actions and not exported["animations"]:
        warnings.append("Source actions exist but the GLB has no animation clips")
    source_views = []
    comparison = None
    if args.compare:
        source_views = render_views(args.output / "source.glb", args.output, "source-")
    views = render_views(glb, args.output)
    if args.compare:
        comparison = create_comparison(args.output)
    if source:
        with source.open("rb") as stream:
            if hashlib.file_digest(stream, "sha256").hexdigest() != digest:
                raise RuntimeError("Source changed during processing")
    babylon = babylon_fitness(exported, rows, warnings, args.asset_type, target_total)
    report = {"blender": bpy.app.version_string, "source": source.name if source else "demo",
              "source_sha256": digest, "triangles_before": raw_triangles,
              "triangles_after": sum(row["triangles"] for row in rows), "objects": rows,
              "dimensions_m": list(high - low), "height": args.height, "yaw_degrees": args.yaw,
              "asset_type": args.asset_type, "target_triangles": target_total,
              "asset_triangle_maximum": ASSET_BUDGETS[args.asset_type][1] if args.asset_type else None,
              "max_surface_error_relative": args.max_surface_error,
              "geometry_cleanup": cleanup, "optimization": decimation,
              "source_glb_bytes": (args.output / "source.glb").stat().st_size if args.compare else None,
              "comparison_triangles": {"source": raw_triangles,
                                       "optimized": sum(row["triangles"] for row in rows)},
              "decimate_ratio_legacy": args.ratio,
              "recalculate_normals": any(item.get("normals_recalculated", False)
                                          for item in cleanup.values()) or args.normals,
              "uv_reunwrap_and_bake": uv_bake,
              "pbr_overrides": {"roughness": args.roughness, "metallic": args.metallic},
              "source_actions": actions, "glb": exported, "babylonjs": babylon,
              "renders": views, "source_renders": source_views,
              "comparison_image": comparison, "warnings": warnings}
    (args.output / "report.json").write_text(json.dumps(report, indent=2, allow_nan=False),
                                            encoding="utf-8")
    print(f"Report: {args.output / 'report.json'}", flush=True)
    if args.strict and warnings:
        raise RuntimeError(f"Quality check reported {len(warnings)} warnings")


if __name__ == "__main__":
    main()
