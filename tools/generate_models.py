"""Generate original prototype assets with Blender. Run with blender -b --python."""

import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector, noise


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTPUT = os.path.join(ROOT, "assets", "models")
os.makedirs(OUTPUT, exist_ok=True)


def material(name, color, metallic=0.0, roughness=0.5):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return mat


def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def finish(obj, name, mat):
    obj.name = name
    obj.data.materials.append(mat)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def cube(name, center, size, mat, bevel=0.03):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    obj = bpy.context.object
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        modifier = obj.modifiers.new("Rounded edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 3
        modifier.affect = "EDGES"
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    return finish(obj, name, mat)


def sphere(name, center, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, location=center)
    obj = bpy.context.object
    obj.scale = scale
    return finish(obj, name, mat)


def foliage(center, mat, rng):
    obj = sphere("Leaf cluster", center, (0.7, 0.65, 0.65), mat)
    for vertex in obj.data.vertices:
        vertex.co *= rng.uniform(0.82, 1.18)
    return obj


def cylinder(name, start, end, radius, mat, vertices=20):
    a, b = Vector(start), Vector(end)
    direction = b - a
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=direction.length, location=(a + b) / 2)
    obj = bpy.context.object
    obj.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    return finish(obj, name, mat)


def tire(center, major, minor, rubber, rim, axle):
    bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=12, location=center,
                                    major_radius=major, minor_radius=minor, rotation=(0, math.pi / 2, 0))
    finish(bpy.context.object, "Tire", rubber)
    x, y, z = center
    cylinder("Rim", (x - axle / 2, y, z), (x + axle / 2, y, z), major - minor * 0.6, rim, 32)
    cylinder("Hub", (x - axle * 0.55, y, z), (x + axle * 0.55, y, z), 0.08, rubber)


def shaped_mesh(name, vertices, faces, mat):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return finish(obj, name, mat)


def organic(name, parts, mat, voxel=0.016, smoothing=8, triangles=1800, folds=0.0):
    """Fuse overlapping primitives into one continuous, softly folded surface."""
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.data.materials.clear()
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    remesh = obj.modifiers.new("Fuse", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = voxel
    smooth = obj.modifiers.new("Smooth", "SMOOTH")
    smooth.iterations = smoothing
    for modifier in [remesh, smooth]:
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    if folds:
        for vertex in obj.data.vertices:
            crease = noise.noise(Vector((vertex.co.x * 9, vertex.co.y * 9, vertex.co.z * 17)))
            vertex.co += vertex.normal * crease * folds
    obj.data.calc_loop_triangles()
    decimate = obj.modifiers.new("Reduce", "DECIMATE")
    decimate.ratio = min(1.0, triangles / len(obj.data.loop_triangles))
    bpy.ops.object.modifier_apply(modifier=decimate.name)
    return finish(obj, name, mat)


def limb(points, mat):
    """Tapered limb from (position, radius) pairs, with rounded joints."""
    parts = [sphere("Joint", position, (radius,) * 3, mat) for position, radius in points]
    for (a, a_radius), (b, b_radius) in zip(points, points[1:]):
        start, end = Vector(a), Vector(b)
        bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=a_radius, radius2=b_radius,
                                        depth=(end - start).length, location=(start + end) / 2)
        obj = bpy.context.object
        obj.rotation_euler = (end - start).to_track_quat("Z", "Y").to_euler()
        parts.append(finish(obj, "Limb", mat))
    return parts


def loft(name, rings, mat):
    count = len(rings[0])
    vertices = [point for ring in rings for point in ring]
    faces = [tuple(reversed(range(count)))]
    for ring in range(len(rings) - 1):
        for i in range(count):
            j = (i + 1) % count
            faces.append((ring * count + i, ring * count + j, (ring + 1) * count + j, (ring + 1) * count + i))
    faces.append(tuple((len(rings) - 1) * count + i for i in range(count)))
    obj = shaped_mesh(name, vertices, faces, mat)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def boolean(obj, cutter, operation):
    modifier = obj.modifiers.new(operation, "BOOLEAN")
    modifier.operation = operation
    modifier.solver = "EXACT"
    modifier.object = cutter
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.data.objects.remove(cutter, do_unlink=True)


def patch(body, name, center, size, mat, raised=0.006):
    """Cut a lens, seam or trim panel that follows the body's surface exactly."""
    obj = body.copy()
    obj.data = body.data.copy()
    bpy.context.collection.objects.link(obj)
    for vertex in obj.data.vertices:
        vertex.co += vertex.normal * raised
    cutter = cube("Cutter", center, size, mat, 0)
    obj.data.materials.clear()
    boolean(obj, cutter, "INTERSECT")
    obj.data.materials.clear()
    return finish(obj, name, mat)


def smooth_by_angle(degrees=35):
    """Keep panel edges crisp while shading curved surfaces smoothly."""
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(degrees))


def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUTPUT, name + ".glb"),
                              export_format="GLB", export_apply=True)


def prism(name, polygon, axis, near, far, mat):
    """Extrude a 2D outline along X (points are y, z) or Y (points are x, z)."""
    place = (lambda p, at: (at, p[0], p[1])) if axis == "X" else (lambda p, at: (p[0], at, p[1]))
    return loft(name, [[place(p, near) for p in polygon], [place(p, far) for p in polygon]], mat)


def panel(body, name, polygon, axis, near, far, mat, raised=0.006):
    """Like patch, but cut with any outline."""
    obj = body.copy()
    obj.data = body.data.copy()
    bpy.context.collection.objects.link(obj)
    for vertex in obj.data.vertices:
        vertex.co += vertex.normal * raised
    cutter = prism("Cutter", polygon, axis, near, far, mat)
    obj.data.materials.clear()
    boolean(obj, cutter, "INTERSECT")
    obj.data.materials.clear()
    return finish(obj, name, mat)


def lettering(text, center, rotation, size, mat, mirrored=False, onto=None, gap=0.008):
    """Flat letters, or letters that follow the surface of `onto`."""
    bpy.ops.object.text_add(location=center, rotation=rotation)
    obj = bpy.context.object
    obj.data.body = text
    obj.data.size = size
    obj.data.align_x = "CENTER"
    obj.data.align_y = "CENTER"
    obj.data.resolution_u = 3
    obj.data.offset = size * 0.027
    obj.data.space_character = 1.12
    if mirrored:
        obj.scale.x = -1
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if mirrored:
        obj.data.flip_normals()
    if onto is not None:
        wrap = obj.modifiers.new("Follow surface", "SHRINKWRAP")
        wrap.target = onto
        wrap.offset = gap
        bpy.ops.object.modifier_apply(modifier=wrap.name)
    return finish(obj, "Lettering", mat)


def beacon_materials():
    """Separate materials, so that the game can flash them."""
    return (material("Beacon red", (0.70, 0.01, 0.01), 0.0, 0.1),
            material("Beacon blue", (0.01, 0.06, 0.75), 0.0, 0.1))


def police_car_markings(body, trim, lamp):
    """Generic police markings: a blue chequered band, lettering and a light bar."""
    blue = material("Blue marking", (0.012, 0.055, 0.42), 0.0, 0.35)
    white = material("White marking", (0.82, 0.84, 0.86), 0.0, 0.35)
    beacons = beacon_materials()
    width = 0.15
    for side in (-1, 1):
        for row in range(2):
            low = 0.715 + row * 0.08
            for i in range(20):
                if (i + row) % 2 == 0:
                    a = -1.83 + i * width
                    panel(body, "Chequer", [(a, low), (a + width, low), (a + width, low + 0.08), (a, low + 0.08)], "X",
                          side * 0.5, side * 1.2, blue, 0.004)
        lettering("POLICE", (side * 0.91, 0.05, 0.50), (math.pi / 2, 0, math.pi / 2 * side), 0.30, blue, onto=body)
        patch(body, "Headlight surround", (side * 0.66, 1.98, 0.615), (0.42, 0.40, 0.15), trim, 0.005)
        cube("Beacon", (side * 0.34, -0.42, 1.565), (0.40, 0.24, 0.085), beacons[0 if side < 0 else 1], 0.025)
    for i in range(10):
        if i % 2 == 0:
            patch(body, "Boot chequer", (-0.54 + i * 0.12, -2.10, 0.495), (0.12, 0.40, 0.09), blue, 0.005)
    lettering("POLICE", (0, -2.16, 0.825), (math.pi / 2, 0, 0), 0.17, blue, onto=body, gap=0.022)
    lettering("POLICE", (0, 1.50, 0.92), (0, 0, math.pi), 0.28, blue, onto=body)
    cube("Light bar base", (0, -0.42, 1.515), (1.12, 0.27, 0.05), trim, 0.02)
    cube("Light bar centre", (0, -0.42, 1.565), (0.26, 0.23, 0.08), white, 0.02)
    cylinder("Aerial", (0.25, -1.15, 1.46), (0.25, -1.28, 1.90), 0.006, trim, 8)


def police_motorcycle_kit(paint, plastic):
    """Touring equipment for the patrol bike: fairing, luggage, markings and beacons."""
    blue = material("Blue marking", (0.012, 0.055, 0.42), 0.0, 0.35)
    screen = material("Window glass", (0.05, 0.065, 0.075), 0.0, 0.05)
    beacons = beacon_materials()
    fairing = organic("Fairing", [
        sphere("Nose", (0, 0.60, 0.97), (0.20, 0.105, 0.15), paint),
        sphere("Left wing", (-0.17, 0.52, 0.93), (0.085, 0.13, 0.16), paint),
        sphere("Right wing", (0.17, 0.52, 0.93), (0.085, 0.13, 0.16), paint),
    ], paint, 0.013, 6, 1400)
    for side in (-1, 1):
        patch(fairing, "Fairing stripe", (side * 0.22, 0.52, 0.925), (0.16, 0.36, 0.055), blue, 0.004)
    bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=8, location=(0, 0.712, 0.93),
                                    major_radius=0.084, minor_radius=0.013, rotation=(math.pi / 2, 0, 0))
    finish(bpy.context.object, "Headlight rim", plastic)
    # A swept-back screen, curved across the bike.
    outer, inner = [], []
    for level in range(5):
        t = level / 4
        for points, depth in ((outer, 0.0), (inner, -0.008)):
            for i in range(9):
                across = -1 + i / 4
                half = 0.19 - 0.05 * t * t
                points.append((across * half, 0.66 - 0.20 * t - 0.075 * across * across + depth, 1.04 + 0.33 * t))
    count = len(outer)
    faces = []
    for level in range(4):
        for i in range(8):
            a = level * 9 + i
            faces.append((a + 1, a, a + 9, a + 10))
            faces.append((count + a, count + a + 1, count + a + 10, count + a + 9))
    shaped_mesh("Screen", outer + inner, faces, screen)
    for side in (-1, 1):
        box = (side * 0.325, -0.63, 0.745)
        cube("Pannier", box, (0.20, 0.48, 0.35), paint, 0.035)
        cube("Pannier lid seam", (box[0], box[1], 0.835), (0.204, 0.484, 0.008), plastic, 0.002)
        face = side * 0.4265
        for row in range(2):
            for i in range(6):
                if (i + row) % 2 == 0:
                    cube("Chequer", (face, -0.63 - 0.175 + i * 0.07, 0.665 + row * 0.055), (0.004, 0.07, 0.055), blue, 0)
                if i < 3 and (i + row) % 2 == 0:
                    cube("Chequer", (side * 0.275 + side * i * 0.05, -0.8715, 0.665 + row * 0.055), (0.05, 0.004, 0.055), blue, 0)
        lettering("POLICE", (face + side * 0.002, -0.63, 0.782), (math.pi / 2, 0, math.pi / 2 * side), 0.085, blue)
        colour = beacons[0 if side < 0 else 1]
        cube("Front beacon", (side * 0.135, 0.685, 1.005), (0.075, 0.045, 0.045), colour, 0.012)
        cube("Rear beacon", (side * 0.052, -0.82, 1.475), (0.095, 0.085, 0.085), colour, 0.022)
        cube("Box beacon", (side * 0.13, -0.932, 0.955), (0.07, 0.02, 0.03), colour, 0.006)
    cube("Top box", (0, -0.75, 1.03), (0.40, 0.35, 0.25), paint, 0.04)
    cube("Top box seam", (0, -0.75, 1.085), (0.404, 0.354, 0.008), plastic, 0.002)
    cube("Luggage rack", (0, -0.72, 0.898), (0.30, 0.34, 0.02), plastic, 0.006)
    lettering("POLICE", (0, -0.928, 1.022), (math.pi / 2, 0, 0), 0.095, blue)
    cylinder("Beacon pole", (0, -0.82, 1.14), (0, -0.82, 1.44), 0.013, plastic, 12)


def rider_materials(police=False):
    mats = {
        "jacket": material("Rider jacket", (0.030, 0.033, 0.038), 0.0, 0.62),
        "panel": material("Jacket panels", (0.16, 0.17, 0.18), 0.0, 0.7),
        "denim": material("Riding trousers", (0.030, 0.042, 0.065), 0.0, 0.88),
        "helmet": material("Helmet", (0.72, 0.73, 0.72), 0.0, 0.16),
        "stripe": material("Helmet stripe", (0.42, 0.015, 0.012), 0.0, 0.18),
        "visor": material("Smoked visor", (0.012, 0.014, 0.018), 0.3, 0.06),
        "leather": material("Gloves and boots", (0.014, 0.013, 0.013), 0.0, 0.5),
        "pack": material("Backpack", (0.045, 0.050, 0.055), 0.0, 0.85),
        "reflective": material("Reflective strip", (0.62, 0.64, 0.60), 0.2, 0.35),
    }
    if police:
        mats["jacket"] = material("High-visibility jacket", (0.52, 0.70, 0.02), 0.0, 0.7)
        mats["panel"] = material("Blue marking", (0.012, 0.055, 0.42), 0.0, 0.35)
        mats["stripe"] = mats["panel"]
    return mats


def helmet(center, tilt, mats):
    x, y, z = center
    before = set(bpy.data.objects)
    organic("Helmet shell", [
        sphere("Shell", (x, y, z), (0.138, 0.165, 0.150), mats["helmet"]),
        sphere("Chin", (x, y + 0.07, z - 0.075), (0.105, 0.105, 0.070), mats["helmet"]),
        sphere("Rear", (x, y - 0.05, z - 0.05), (0.120, 0.115, 0.105), mats["helmet"]),
    ], mats["helmet"], 0.011, 6, 1500)
    sphere("Helmet visor", (x, y + 0.045, z + 0.012), (0.1365, 0.136, 0.068), mats["visor"])
    cube("Helmet stripe", (x, y - 0.012, z + 0.004), (0.035, 0.326, 0.292), mats["stripe"], 0.0)
    stripe = bpy.context.object
    shell = sphere("Stripe shape", (x, y - 0.002, z + 0.001), (0.1415, 0.1685, 0.1535), mats["stripe"])
    bpy.ops.object.select_all(action="DESELECT")
    boolean(stripe, shell, "INTERSECT")
    cube("Rear vent", (x, y - 0.155, z + 0.045), (0.07, 0.025, 0.014), mats["leather"], 0.005)
    parts = [obj for obj in bpy.data.objects if obj not in before]
    pivot = Vector(center)
    rotation = Matrix.Translation(pivot) @ Matrix.Rotation(tilt, 4, "X") @ Matrix.Translation(-pivot)
    bpy.context.view_layer.update()
    for obj in parts:
        obj.matrix_world = rotation @ obj.matrix_world


def motorcycle(include_rider=True, police=False):
    reset()
    paint = material("Police paint", (0.80, 0.82, 0.84), 0.05, 0.2) if police else material("Motorcycle red paint", (0.30, 0.008, 0.007), 0.25, 0.16)
    rubber = material("Tyre rubber", (0.014, 0.014, 0.015), 0.0, 0.85)
    plastic = material("Black plastic", (0.020, 0.021, 0.023), 0.0, 0.5)
    seat = material("Seat vinyl", (0.018, 0.018, 0.019), 0.0, 0.62)
    metal = material("Brushed aluminium", (0.50, 0.51, 0.52), 0.9, 0.30)
    engine = material("Engine castings", (0.095, 0.098, 0.102), 0.75, 0.42)
    steel = material("Exhaust steel", (0.40, 0.38, 0.35), 1.0, 0.22)
    plate = material("Number plate", (0.75, 0.75, 0.72), 0.0, 0.4)
    maroon = material("Plate characters", (0.22, 0.01, 0.03), 0.0, 0.5)
    lamp = material("Lamps", (0.85, 0.80, 0.68), 0.1, 0.1)
    red_lamp = material("Tail light", (0.60, 0.010, 0.005), 0.0, 0.12)
    amber = material("Indicators", (0.75, 0.22, 0.01), 0.0, 0.2)
    mirror = material("Mirror glass", (0.6, 0.65, 0.7), 1.0, 0.04)

    for y, width in ((-0.74, 0.092), (0.76, 0.064)):
        bpy.ops.mesh.primitive_torus_add(major_segments=40, minor_segments=14, location=(0, y, 0.315),
                                        major_radius=0.245, minor_radius=0.07, rotation=(0, math.pi / 2, 0))
        tyre = finish(bpy.context.object, "Tyre", rubber)
        tyre.scale.z = width / 0.07
        bpy.ops.mesh.primitive_torus_add(major_segments=36, minor_segments=8, location=(0, y, 0.315),
                                        major_radius=0.192, minor_radius=0.022, rotation=(0, math.pi / 2, 0))
        rim = finish(bpy.context.object, "Rim", plastic)
        rim.scale.z = 2.0
        cylinder("Hub", (-0.07, y, 0.315), (0.07, y, 0.315), 0.04, engine)
        for i in range(5):
            angle = 2 * math.pi * i / 5
            for spread in (-0.14, 0.14):
                cylinder("Spoke", (0, y, 0.315), (0, y + 0.19 * math.cos(angle + spread),
                         0.315 + 0.19 * math.sin(angle + spread)), 0.012, plastic, 8)
        for side in ((-1, 1) if y > 0 else (1,)):
            cylinder("Brake disc", (side * 0.075, y, 0.315), (side * 0.080, y, 0.315), 0.145, metal, 36)
            cube("Brake caliper", (side * 0.085, y - 0.11, 0.39), (0.05, 0.07, 0.10), engine, 0.012)
    for side in (-1, 1):
        cylinder("Swingarm", (side * 0.125, -0.76, 0.315), (side * 0.12, -0.16, 0.43), 0.032, engine)
        cylinder("Fork lower", (side * 0.105, 0.76, 0.315), (side * 0.105, 0.66, 0.62), 0.030, engine)
        cylinder("Fork upper", (side * 0.105, 0.66, 0.62), (side * 0.105, 0.53, 1.00), 0.022, metal)
        cylinder("Frame spar", (side * 0.10, 0.48, 0.92), (side * 0.17, -0.12, 0.50), 0.034, engine)
        cylinder("Subframe", (side * 0.13, -0.12, 0.66), (side * 0.07, -0.78, 0.82), 0.016, engine, 10)
        cylinder("Footpeg", (side * 0.15, -0.20, 0.40), (side * 0.30, -0.20, 0.40), 0.014, metal, 10)
        cylinder("Handlebar", (side * 0.06, 0.50, 1.03), (side * 0.24, 0.49, 1.08), 0.014, plastic, 12)
        cylinder("Bar end", (side * 0.24, 0.49, 1.08), (side * 0.42, 0.42, 1.07), 0.014, plastic, 12)
        cylinder("Grip", (side * 0.31, 0.46, 1.075), (side * 0.43, 0.415, 1.07), 0.020, rubber, 14)
        cylinder("Lever", (side * 0.25, 0.53, 1.07), (side * 0.42, 0.49, 1.05), 0.006, metal, 8)
        cylinder("Mirror stem", (side * 0.27, 0.48, 1.08), (side * 0.36, 0.46, 1.25), 0.007, plastic, 8)
        sphere("Mirror", (side * 0.39, 0.46, 1.27), (0.075, 0.022, 0.042), plastic)
        sphere("Mirror glass", (side * 0.39, 0.450, 1.27), (0.066, 0.016, 0.035), mirror)
        for y, z in ((-0.86, 0.72), (0.66, 0.84)):
            cylinder("Indicator stem", (side * 0.05, y, z), (side * 0.15, y, z), 0.008, plastic, 8)
            sphere("Indicator", (side * 0.165, y, z), (0.032, 0.020, 0.018), amber)
    # Parallel-twin engine with fins, covers, radiator and exhaust.
    cube("Crankcase", (0, 0.02, 0.42), (0.34, 0.46, 0.24), engine, 0.05)
    for i in range(6):
        cube("Cylinder fin", (0, 0.13 + i * 0.008, 0.56 + i * 0.028), (0.30, 0.24, 0.012), engine, 0.003)
    cube("Cylinder", (0, 0.15, 0.63), (0.26, 0.20, 0.20), engine, 0.02)
    cube("Radiator", (0, 0.40, 0.62), (0.32, 0.045, 0.26), plastic, 0.01)
    for side in (-1, 1):
        cylinder("Engine cover", (side * 0.16, -0.02, 0.42), (side * 0.205, -0.02, 0.42), 0.105, metal, 32)
        cylinder("Cover centre", (side * 0.205, -0.02, 0.42), (side * 0.215, -0.02, 0.42), 0.06, engine, 24)
        cylinder("Header pipe", (side * 0.07, 0.28, 0.60), (side * 0.07, 0.40, 0.36), 0.021, steel, 14)
        cylinder("Down pipe", (side * 0.07, 0.40, 0.36), (0.06, 0.20, 0.24), 0.021, steel, 14)
    cylinder("Link pipe", (0.06, 0.22, 0.24), (0.17, -0.30, 0.30), 0.026, steel, 14)
    cylinder("Muffler", (0.17, -0.28, 0.30), (0.215, -0.82, 0.50), 0.056, steel, 28)
    cylinder("Muffler cap", (0.215, -0.82, 0.50), (0.217, -0.845, 0.509), 0.052, plastic, 28)
    cylinder("Tailpipe", (0.217, -0.84, 0.508), (0.219, -0.865, 0.517), 0.026, engine, 20)
    for z in (0.375, 0.262):
        cylinder("Chain", (-0.10, -0.74, z), (-0.10, -0.08, z + 0.085), 0.010, engine, 8)
    cylinder("Sprocket", (-0.098, -0.74, 0.315), (-0.104, -0.74, 0.315), 0.095, metal, 32)
    cylinder("Shock absorber", (0, -0.34, 0.46), (0, -0.22, 0.74), 0.034, amber, 14)

    organic("Fuel tank", [
        sphere("Tank", (0, 0.24, 0.87), (0.175, 0.30, 0.125), paint),
        sphere("Left shoulder", (-0.085, 0.33, 0.88), (0.11, 0.19, 0.095), paint),
        sphere("Right shoulder", (0.085, 0.33, 0.88), (0.11, 0.19, 0.095), paint),
        sphere("Knee recess", (0, 0.02, 0.83), (0.115, 0.17, 0.09), paint),
    ], paint, 0.014, 10, 1600)
    for side in (-1, 1):
        organic("Radiator shroud", [
            sphere("Shroud", (side * 0.165, 0.36, 0.76), (0.030, 0.17, 0.085), paint),
            sphere("Shroud nose", (side * 0.175, 0.46, 0.70), (0.024, 0.10, 0.05), paint),
        ], paint, 0.010, 4, 500)
    cylinder("Fuel cap", (0, 0.27, 0.985), (0, 0.27, 1.000), 0.04, metal, 24)
    organic("Seat", [
        sphere("Rider seat", (0, -0.16, 0.815), (0.150, 0.24, 0.055), seat),
        sphere("Seat step", (0, -0.38, 0.865), (0.125, 0.10, 0.055), seat),
        sphere("Pillion seat", (0, -0.56, 0.885), (0.115, 0.20, 0.042), seat),
    ], seat, 0.012, 8, 1000)
    organic("Tail fairing", [
        sphere("Tail", (0, -0.58, 0.825), (0.125, 0.30, 0.050), paint),
        sphere("Tail tip", (0, -0.80, 0.850), (0.085, 0.12, 0.036), paint),
    ], paint, 0.012, 6, 800)
    cube("Rear light", (0, -0.905, 0.850), (0.135, 0.030, 0.036), red_lamp, 0.012)
    organic("Rear mudguard", [
        sphere("Hugger", (0, -0.80, 0.755), (0.060, 0.13, 0.028), plastic),
        cube("Plate arm", (0, -0.90, 0.66), (0.05, 0.02, 0.20), plastic, 0.005),
    ], plastic, 0.011, 3, 400)
    cube("Number plate", (0, -0.925, 0.60), (0.20, 0.008, 0.115), plate, 0.003)
    for i in range(6):
        if i != 3:
            cube("Plate character", (-0.070 + i * 0.028, -0.931, 0.602), (0.017, 0.004, 0.050), maroon, 0)
    cube("Front mudguard", (0, 0.76, 0.585), (0.11, 0.24, 0.018), paint, 0.008)
    organic("Headlight shell", [
        sphere("Shell", (0, 0.63, 0.93), (0.105, 0.10, 0.10), plastic),
        sphere("Cowl", (0, 0.60, 1.02), (0.095, 0.07, 0.06), plastic),
    ], plastic, 0.012, 4, 500)
    sphere("Headlight", (0, 0.705, 0.93), (0.085, 0.035, 0.078), lamp)
    cube("Instruments", (0, 0.50, 1.10), (0.15, 0.03, 0.085), plastic, 0.012)
    if not include_rider:
        smooth_by_angle(40)
        export("wreck_bike")
        return

    if police:
        police_motorcycle_kit(paint, plastic)
    mats = rider_materials(police)
    jacket = mats["jacket"]
    parts = [
        sphere("Hips", (0, -0.20, 0.93), (0.165, 0.125, 0.12), jacket),
        sphere("Waist", (0, -0.17, 1.06), (0.150, 0.110, 0.14), jacket),
        sphere("Chest", (0, -0.09, 1.25), (0.180, 0.125, 0.17), jacket),
        sphere("Upper back", (0, -0.06, 1.36), (0.185, 0.110, 0.10), jacket),
        sphere("Collar", (0, 0.015, 1.46), (0.075, 0.075, 0.055), jacket),
    ]
    for side in (-1, 1):
        parts += limb([((side * 0.185, -0.03, 1.38), 0.078), ((side * 0.315, 0.12, 1.19), 0.060),
                       ((side * 0.335, 0.17, 1.15), 0.056), ((side * 0.365, 0.37, 1.09), 0.044)], jacket)
    torso = organic("Rider jacket", parts, jacket, 0.015, 7, 3600, 0.010)
    for side in (-1, 1):
        sphere("Shoulder armour", (side * 0.215, -0.045, 1.405), (0.058, 0.065, 0.045), mats["panel"])
        sphere("Elbow armour", (side * 0.345, 0.13, 1.155), (0.045, 0.055, 0.045), mats["panel"])
        organic("Glove", [
            sphere("Cuff", (side * 0.365, 0.375, 1.088), (0.048, 0.050, 0.046), mats["leather"]),
            sphere("Hand", (side * 0.370, 0.43, 1.085), (0.052, 0.050, 0.036), mats["leather"]),
        ], mats["leather"], 0.010, 3, 400)
        leg = limb([((side * 0.085, -0.20, 0.89), 0.112), ((side * 0.215, 0.14, 0.80), 0.078),
                    ((side * 0.225, 0.15, 0.76), 0.072), ((side * 0.225, -0.12, 0.49), 0.058)], mats["denim"])
        leg.append(sphere("Seat of trousers", (side * 0.07, -0.25, 0.895), (0.115, 0.125, 0.095), mats["denim"]))
        organic("Riding trousers", leg, mats["denim"], 0.014, 6, 1500, 0.009)
        organic("Boot", limb([((side * 0.225, -0.10, 0.52), 0.062), ((side * 0.225, -0.20, 0.42), 0.052),
                              ((side * 0.225, -0.05, 0.395), 0.042)], mats["leather"]),
                mats["leather"], 0.012, 4, 600)
    if police:
        lettering("POLICE", (0, -0.30, 1.30), (math.pi / 2, 0, 0), 0.085, mats["panel"], onto=torso, gap=0.020)
        for z in (1.21, 1.09):
            patch(torso, "Reflective band", (0, -0.12, z), (0.42, 0.40, 0.035), mats["reflective"], 0.005)
    else:
        organic("Backpack", [
            cube("Pack", (0, -0.265, 1.22), (0.27, 0.15, 0.40), mats["pack"], 0.05),
            cube("Pocket", (0, -0.345, 1.13), (0.21, 0.07, 0.19), mats["pack"], 0.03),
        ], mats["pack"], 0.013, 5, 1500, 0.006)
        cube("Reflective strip", (0, -0.349, 1.275), (0.20, 0.012, 0.022), mats["reflective"], 0.003)
        cube("Pack zip", (0, -0.384, 1.19), (0.17, 0.008, 0.008), mats["reflective"], 0.002)
        for side in (-1, 1):
            cylinder("Pack strap", (side * 0.10, -0.17, 1.42), (side * 0.12, 0.045, 1.36), 0.018, mats["pack"], 10)
    cylinder("Neck", (0, 0.02, 1.46), (0, 0.05, 1.57), 0.058, mats["leather"])
    helmet((0, 0.065, 1.655), math.radians(-8), mats)
    smooth_by_angle(50)
    export("police_motorcycle" if police else "motorcycle")


def fallen_rider():
    reset()
    mats = rider_materials()
    jacket = mats["jacket"]
    parts = [sphere("Hips", (0, -0.16, 0.16), (0.165, 0.12, 0.12), jacket),
             sphere("Waist", (0, 0.0, 0.17), (0.150, 0.14, 0.115), jacket),
             sphere("Chest", (0, 0.20, 0.18), (0.185, 0.19, 0.125), jacket),
             sphere("Collar", (0, 0.42, 0.17), (0.075, 0.07, 0.07), jacket)]
    for side, bend in ((-1, 0.0), (1, 0.16)):
        parts += limb([((side * 0.185, 0.32, 0.17), 0.078), ((side * 0.40, 0.20 + bend, 0.10), 0.058),
                       ((side * 0.50, -0.02 + bend * 2, 0.07), 0.044)], jacket)
        sphere("Glove", (side * 0.515, -0.09 + bend * 2.2, 0.06), (0.05, 0.065, 0.036), mats["leather"])
        organic("Riding trousers", limb([((side * 0.085, -0.22, 0.15), 0.112),
                ((side * (0.20 + bend), -0.62, 0.12), 0.076), ((side * 0.24, -1.0 + bend, 0.08), 0.056)],
                mats["denim"]), mats["denim"], 0.014, 6, 1300, 0.009)
        organic("Boot", limb([((side * 0.24, -0.98 + bend, 0.085), 0.060), ((side * 0.26, -1.10 + bend, 0.07), 0.054),
                ((side * 0.33, -1.15 + bend, 0.055), 0.042)], mats["leather"]), mats["leather"], 0.012, 4, 600)
    organic("Rider jacket", parts, jacket, 0.015, 7, 3000, 0.010)
    helmet((0, 0.60, 0.175), math.radians(-80), mats)
    smooth_by_angle(50)
    export("fallen_rider")


def walking_rider():
    """Standing rider whose limbs are separate, so that the game can swing them."""
    reset()
    mats = rider_materials()
    jacket, denim, leather = mats["jacket"], mats["denim"], mats["leather"]

    def part(name, pivot, build):
        before = set(bpy.data.objects)
        build()
        pieces = [obj for obj in bpy.data.objects if obj not in before]
        bpy.ops.object.select_all(action="DESELECT")
        for obj in pieces:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = pieces[0]
        bpy.ops.object.convert(target="MESH")
        bpy.ops.object.join()
        obj = bpy.context.object
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
        bpy.ops.object.convert(target="MESH")
        bpy.context.scene.cursor.location = pivot
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        obj.name = name
        return obj

    def attach(child, parent):
        bpy.context.view_layer.update()
        child.parent = parent
        child.matrix_parent_inverse = parent.matrix_world.inverted()

    def torso():
        organic("Rider jacket", [
            sphere("Hips", (0, -0.01, 0.97), (0.165, 0.120, 0.11), jacket),
            sphere("Waist", (0, -0.01, 1.10), (0.155, 0.110, 0.14), jacket),
            sphere("Chest", (0, 0.0, 1.29), (0.185, 0.125, 0.17), jacket),
            sphere("Upper back", (0, -0.02, 1.41), (0.190, 0.105, 0.09), jacket),
            sphere("Collar", (0, 0.01, 1.51), (0.078, 0.078, 0.05), jacket),
        ], jacket, 0.015, 7, 2600, 0.010)
        organic("Seat of trousers", [
            sphere("Seat", (0, -0.015, 0.91), (0.168, 0.122, 0.09), denim),
        ], denim, 0.015, 3, 500, 0.006)
        organic("Backpack", [
            cube("Pack", (0, -0.19, 1.27), (0.27, 0.15, 0.40), mats["pack"], 0.05),
            cube("Pocket", (0, -0.27, 1.18), (0.21, 0.07, 0.19), mats["pack"], 0.03),
        ], mats["pack"], 0.013, 5, 1300, 0.006)
        cube("Reflective strip", (0, -0.274, 1.325), (0.20, 0.012, 0.022), mats["reflective"], 0.003)
        for side in (-1, 1):
            cylinder("Pack strap", (side * 0.10, -0.12, 1.47), (side * 0.12, 0.115, 1.38), 0.018, mats["pack"], 10)
        cylinder("Neck", (0, 0.01, 1.50), (0, 0.015, 1.60), 0.058, leather)
        helmet((0, 0.03, 1.70), 0.0, mats)

    body = part("Body", (0, 0, 0.92), torso)
    for side, label in ((-1, "Left"), (1, "Right")):
        x = side * 0.095
        shoulder = side * 0.215

        def thigh():
            organic("Thigh", limb([((x, 0, 0.91), 0.095), ((x, 0.005, 0.50), 0.066)], denim), denim, 0.014, 5, 700, 0.008)

        def shin():
            organic("Shin", limb([((x, 0.005, 0.51), 0.066), ((x, -0.005, 0.20), 0.058)], denim), denim, 0.014, 5, 600, 0.008)
            organic("Boot", limb([((x, -0.005, 0.26), 0.060), ((x, -0.015, 0.075), 0.052), ((x, 0.11, 0.050), 0.044)], leather),
                    leather, 0.012, 4, 600)

        def upper_arm():
            organic("Upper arm", limb([((shoulder, -0.01, 1.43), 0.076), ((side * 0.265, -0.015, 1.17), 0.056)], jacket),
                    jacket, 0.014, 5, 700, 0.008)
            sphere("Shoulder armour", (side * 0.250, -0.01, 1.455), (0.050, 0.062, 0.045), mats["panel"])

        def forearm():
            organic("Forearm", limb([((side * 0.265, -0.015, 1.18), 0.056), ((side * 0.275, 0.0, 0.95), 0.043)], jacket),
                    jacket, 0.014, 5, 600, 0.008)
            organic("Glove", [
                sphere("Cuff", (side * 0.275, 0.0, 0.94), (0.046, 0.048, 0.048), leather),
                sphere("Hand", (side * 0.272, 0.012, 0.875), (0.036, 0.050, 0.060), leather),
            ], leather, 0.010, 3, 400)

        upper_leg = part("Thigh" + label, (x, 0, 0.92), thigh)
        attach(part("Shin" + label, (x, 0.005, 0.50), shin), upper_leg)
        attach(upper_leg, body)
        arm = part("UpperArm" + label, (shoulder, -0.01, 1.44), upper_arm)
        attach(part("Forearm" + label, (side * 0.265, -0.015, 1.17), forearm), arm)
        attach(arm, body)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUTPUT, "walking_rider.glb"), export_format="GLB", export_apply=True)


def car_wheel(x, y, rubber, alloy, dark):
    side = 1 if x > 0 else -1
    bpy.ops.mesh.primitive_cylinder_add(vertices=36, radius=0.325, depth=0.20, location=(x, y, 0.325),
                                        rotation=(0, math.pi / 2, 0))
    tyre = finish(bpy.context.object, "Tyre", rubber)
    bevel = tyre.modifiers.new("Shoulder", "BEVEL")
    bevel.width = 0.03
    bevel.segments = 3
    face = x + side * 0.098
    cylinder("Wheel recess", (x, y, 0.325), (face + side * 0.004, y, 0.325), 0.225, dark, 32)
    bpy.ops.mesh.primitive_torus_add(major_segments=36, minor_segments=8, location=(face, y, 0.325),
                                    major_radius=0.222, minor_radius=0.014, rotation=(0, math.pi / 2, 0))
    finish(bpy.context.object, "Rim lip", alloy)
    cylinder("Hub cap", (face, y, 0.325), (face + side * 0.018, y, 0.325), 0.05, alloy, 20)
    for i in range(5):
        angle = 2 * math.pi * i / 5 + 0.3
        for spread in (-0.13, 0.13):
            cylinder("Alloy spoke", (face + side * 0.008, y + 0.03 * math.cos(angle), 0.325 + 0.03 * math.sin(angle)),
                     (face + side * 0.004, y + 0.215 * math.cos(angle + spread), 0.325 + 0.215 * math.sin(angle + spread)),
                     0.014, alloy, 8)


def car(police=False):
    reset()
    paint = material("Police paint", (0.80, 0.82, 0.84), 0.05, 0.2) if police else material("Car paint", (0.19, 0.27, 0.32), 0.35, 0.14)
    glass = material("Window glass", (0.012, 0.016, 0.018), 0.0, 0.04)
    tire_mat = material("Tires", (0.014, 0.014, 0.015), 0.0, 0.85)
    trim = material("Black trim", (0.016, 0.017, 0.018), 0.0, 0.5)
    rim = material("Alloy", (0.50, 0.51, 0.53), 0.9, 0.24)
    red = material("Rear lenses", (0.42, 0.008, 0.006), 0.0, 0.08)
    white = material("Number plate", (0.76, 0.76, 0.72), 0.0, 0.4)
    maroon = material("Plate characters", (0.22, 0.01, 0.03), 0.0, 0.5)
    lamp = material("Headlights", (0.75, 0.76, 0.74), 0.3, 0.06)

    # Lofted lower body: (length, half width, sill, shoulder, bonnet height).
    stations = [(-2.15, 0.70, 0.40, 0.60, 0.74), (-2.10, 0.80, 0.30, 0.65, 0.88), (-1.95, 0.85, 0.23, 0.70, 0.95),
                (-1.25, 0.885, 0.19, 0.72, 0.96), (0.0, 0.895, 0.18, 0.70, 0.94), (0.95, 0.89, 0.18, 0.68, 0.92),
                (1.50, 0.87, 0.19, 0.64, 0.86), (1.90, 0.82, 0.22, 0.58, 0.77), (2.08, 0.73, 0.26, 0.53, 0.68),
                (2.16, 0.60, 0.33, 0.48, 0.58)]
    rings = []
    samples = 44
    for step in range(samples + 1):
        y = -2.15 + 4.31 * step / samples
        values = []
        for column in range(1, 5):
            total = 0.0
            for offset in (-0.06, 0.0, 0.06):
                at = min(max(y + offset, -2.15), 2.16)
                for a, b in zip(stations, stations[1:]):
                    if a[0] <= at <= b[0] + 1e-6:
                        total += a[column] + (b[column] - a[column]) * (at - a[0]) / (b[0] - a[0])
                        break
            values.append(total / 3)
        w, low, shoulder, top = values
        half = [(0.0, low), (w * 0.82, low), (w * 0.95, low + 0.05), (w * 0.985, low + 0.16), (w * 0.975, shoulder - 0.10),
                (w, shoulder), (w * 0.975, shoulder + 0.07), (w * 0.90, top - 0.02), (w * 0.80, top + 0.004),
                (w * 0.45, top + 0.022), (0.0, top + 0.028)]
        rings.append([(x, y, z) for x, z in half] + [(-x, y, z) for x, z in reversed(half[1:-1])])
    body = loft("Sculpted body", rings, paint)
    wheels = [(side * 0.79, y) for side in (-1, 1) for y in (-1.28, 1.30)]
    for x, y in wheels:
        side = 1 if x > 0 else -1
        cutter = cylinder("Arch cutter", (side * 0.56, y, 0.335), (side * 1.1, y, 0.335), 0.375, trim, 40)
        boolean(body, cutter, "DIFFERENCE")
        cylinder("Wheel well", (side * 0.52, y, 0.34), (side * 0.60, y, 0.34), 0.385, trim, 32)
        car_wheel(x, y, tire_mat, rim, trim)
    # Lamps, seams and bumpers are cut from the body so they follow its curves.
    for side in (-1, 1):
        patch(body, "Tail light", (side * 0.71, -2.02, 0.775), (0.40, 0.34, 0.15), red, 0.008)
        patch(body, "Headlight", (side * 0.66, 1.98, 0.615), (0.36, 0.36, 0.11), lamp, 0.008)
        for y in (-0.80, 0.08, 0.90):
            patch(body, "Door seam", (side * 0.88, y, 0.58), (0.20, 0.012, 0.66), trim, 0.002)
        patch(body, "Sill", (side * 0.85, 0.0, 0.235), (0.22, 1.80, 0.09), trim, 0.004)
        for y in (-0.62, 0.26):
            cube("Door handle", (side * 0.885, y, 0.765), (0.03, 0.17, 0.024), trim if police else paint, 0.008)
        sphere("Mirror", (side * 0.93, 0.70, 0.985), (0.095, 0.055, 0.060), paint)
        cylinder("Mirror arm", (side * 0.78, 0.72, 0.93), (side * 0.90, 0.71, 0.96), 0.022, trim, 10)
    patch(body, "Rear bumper trim", (0, -2.06, 0.36), (1.50, 0.40, 0.14), trim, 0.006)
    patch(body, "Boot seam", (0, -2.10, 0.555), (1.16, 0.30, 0.010), trim, 0.003)
    patch(body, "Grille", (0, 2.10, 0.40), (0.95, 0.40, 0.15), trim, 0.006)
    patch(body, "Upper grille", (0, 2.10, 0.585), (0.80, 0.30, 0.045), trim, 0.006)
    patch(body, "Bonnet seam", (0, 1.06, 0.93), (1.40, 0.012, 0.10), trim, 0.002)

    # Glasshouse: rounded plan rings narrowing from the belt line to the roof.
    def glasshouse(angle, t, outward=0.0):
        bulge = math.sin(t * math.pi / 2)
        half_width = 0.80 + (0.585 - 0.80) * t ** 1.15 + outward
        rear = -1.92 + (-1.34 + 1.92) * t ** 1.1 - outward
        front = 1.13 + (0.16 - 1.13) * t ** 1.05 + outward
        c, s = math.cos(angle), math.sin(angle)
        power = 0.36
        x = math.copysign(abs(s) ** power, s) * half_width
        y = (front + rear) / 2 + math.copysign(abs(c) ** power, c) * (front - rear) / 2
        # Screens bow outwards slightly across the car.
        y += math.copysign(0.07 * (1 - (x / half_width) ** 2), c) * min(1.0, abs(c) * 3)
        return (x, y, 0.91 + 0.50 * bulge * 0.35 + 0.50 * t * 0.65)
    steps = 56
    ring = lambda t, out=0.0: [glasshouse(2 * math.pi * i / steps, t, out) for i in range(steps)]
    loft("Cabin glazing", [ring(t / 8) for t in range(9)], glass)
    edge = ring(1.0, 0.012)
    middle_y = (min(p[1] for p in edge) + max(p[1] for p in edge)) / 2
    roof = [ring(0.955, 0.012)]
    for scale, rise in ((1.0, 0.012), (0.97, 0.035), (0.88, 0.055), (0.65, 0.072), (0.3, 0.082), (0.05, 0.084)):
        roof.append([(p[0] * scale, middle_y + (p[1] - middle_y) * scale, p[2] + rise) for p in edge])
    loft("Roof", roof, paint)
    # Painted pillars follow the same curved surface just outside the glass.
    def pillar(name, start, end, mat):
        vertices, faces = [], []
        for level in range(9):
            for i in range(5):
                angle = math.radians(start + (end - start) * i / 4)
                vertices.append(glasshouse(angle, level / 8, 0.010))
        for level in range(8):
            for i in range(4):
                a = level * 5 + i
                face = (a, a + 1, a + 6, a + 5)
                faces.append(face if (end > start) else tuple(reversed(face)))
        obj = shaped_mesh(name, vertices, faces, mat)
        solid = obj.modifiers.new("Thickness", "SOLIDIFY")
        solid.thickness = 0.016
        solid.offset = 0.0
    for side in (-1, 1):
        pillar("Front pillar", side * 20, side * 52, paint)
        pillar("Centre pillar", side * 89.985, side * 90.015, trim)
        pillar("Rear pillar", side * 132, side * 160, paint)
    cube("Rear wiper", (0.10, -1.90, 1.00), (0.42, 0.014, 0.014), trim, 0.004)
    cube("Rear spoiler", (0, -1.43, 1.455), (1.06, 0.20, 0.026), paint, 0.011)
    cube("High brake light", (0, -1.532, 1.452), (0.26, 0.012, 0.014), red, 0)
    cube("Plate", (0, -2.158, 0.66), (0.37, 0.016, 0.13), white, 0.004)
    cube("Front plate", (0, 2.185, 0.41), (0.37, 0.016, 0.11), white, 0.004)
    for i in range(7):
        if i != 3:
            cube("Plate character", (-0.135 + i * 0.045, -2.168, 0.662), (0.028, 0.006, 0.065), maroon, 0)
    cylinder("Exhaust tip", (0.52, -2.17, 0.27), (0.52, -1.95, 0.27), 0.032, rim, 18)
    cube("Underbody", (0, 0, 0.23), (1.10, 3.80, 0.10), trim, 0)
    if police:
        police_car_markings(body, trim, lamp)
    smooth_by_angle(38)
    export("police_car" if police else "car")


def ambulance():
    """A high-roofed van with generic markings. The beacons are separate materials
    so that the game can flash them."""
    reset()
    paint = material("Ambulance paint", (0.86, 0.87, 0.86), 0.05, 0.22)
    glass = material("Window glass", (0.012, 0.016, 0.018), 0.0, 0.04)
    rubber = material("Tires", (0.014, 0.014, 0.015), 0.0, 0.85)
    trim = material("Black trim", (0.016, 0.017, 0.018), 0.0, 0.5)
    alloy = material("Alloy", (0.50, 0.51, 0.53), 0.9, 0.24)
    red = material("Red marking", (0.62, 0.012, 0.015), 0.0, 0.35)
    yellow = material("Yellow marking", (0.80, 0.78, 0.03), 0.0, 0.35)
    lens = material("Rear lenses", (0.42, 0.008, 0.006), 0.0, 0.08)
    amber = material("Indicators", (0.75, 0.22, 0.01), 0.0, 0.1)
    plate = material("Number plate", (0.76, 0.76, 0.72), 0.0, 0.4)
    maroon = material("Plate characters", (0.22, 0.01, 0.03), 0.0, 0.5)
    lamp = material("Headlights", (0.75, 0.76, 0.74), 0.3, 0.06)
    beacon_red, beacon_blue = beacon_materials()

    # Body stations: (length, half width, sill, roof or bonnet height).
    stations = [(-3.00, 0.955, 0.42, 2.52), (-2.95, 0.985, 0.38, 2.57), (-2.80, 0.99, 0.36, 2.60), (0.55, 0.99, 0.34, 2.60),
                (0.95, 0.99, 0.34, 2.54), (1.20, 0.985, 0.34, 2.38), (2.12, 0.975, 0.34, 1.36), (2.68, 0.955, 0.34, 1.17),
                (2.90, 0.91, 0.34, 1.02), (3.00, 0.83, 0.38, 0.84), (3.04, 0.74, 0.44, 0.70)]
    lean = 0.085

    def side_at(half_width, z):
        return half_width - lean * max(0.0, z - 1.15)
    lengths = sorted({station[0] for station in stations} | {round(-2.6 + 0.2 * i, 2) for i in range(28)})
    rings = []
    for y in lengths:
        for a, b in zip(stations, stations[1:]):
            if a[0] <= y <= b[0]:
                t = (y - a[0]) / (b[0] - a[0])
                w, low, top = (a[i] + (b[i] - a[i]) * t for i in (1, 2, 3))
                break
        radius = 0.15 if top > 1.0 else 0.08
        half = [(0.0, low), (w * 0.84, low), (w * 0.965, low + 0.04), (w, low + 0.14)]
        for i in range(1, 7):
            z = low + 0.14 + (top - radius - low - 0.14) * i / 6
            half.append((side_at(w, z), z))
        edge = half[-1][0]
        for degrees in (22.5, 45, 67.5, 90):
            angle = math.radians(degrees)
            half.append((edge - radius * (1 - math.cos(angle)), top - radius + radius * math.sin(angle)))
        half += [(edge * 0.45, top + 0.02), (0.0, top + 0.028)]
        rings.append([(x, y, z) for x, z in half] + [(-x, y, z) for x, z in reversed(half[1:-1])])
    body = loft("Van body", rings, paint)

    for side in (-1, 1):
        for y in (-1.85, 2.02):
            cutter = cylinder("Arch cutter", (side * 0.60, y, 0.40), (side * 1.2, y, 0.40), 0.43, trim, 40)
            boolean(body, cutter, "DIFFERENCE")
            cylinder("Wheel well", (side * 0.56, y, 0.40), (side * 0.64, y, 0.40), 0.44, trim, 32)
            before = set(bpy.data.objects)
            car_wheel(side * 0.86, y, rubber, alloy, trim)
            bpy.context.view_layer.update()
            # The car's wheel, enlarged about the point where it meets the road.
            contact = Matrix.Translation((side * 0.86, y, 0))
            grow = contact @ Matrix.Scale(1.15, 4) @ contact.inverted()
            for obj in set(bpy.data.objects) - before:
                obj.matrix_world = grow @ obj.matrix_world

    # Windows, in outlines that follow the slope of the windscreen.
    panel(body, "Windscreen", [(-0.80, 1.43), (0.80, 1.43), (0.75, 2.30), (-0.75, 2.30)], "Y", 1.0, 2.14, glass, 0.008)
    for side in (-1, 1):
        near, far = side * 0.70, side * 1.2
        panel(body, "Cab window", [(0.30, 1.42), (1.80, 1.42), (1.17, 2.12), (0.30, 2.12)], "X", near, far, glass, 0.008)
        panel(body, "Side window", [(-1.35, 1.52), (-0.35, 1.52), (-0.35, 2.02), (-1.35, 2.02)], "X", near, far, glass, 0.008)
        # A chequered band along the side, with a solid line above and below it.
        start, width = -2.93, 0.36
        for row, (bottom, height) in enumerate(((0.90, 0.17), (1.07, 0.17))):
            for i in range(13):
                a, b = start + i * width, start + (i + 1) * width
                panel(body, "Chequer", [(a, bottom), (b, bottom), (b, bottom + height), (a, bottom + height)], "X", near, far,
                      red if (i + row) % 2 else yellow, 0.004)
        panel(body, "Upper line", [(-2.93, 1.27), (1.75, 1.27), (1.75, 1.31), (-2.93, 1.31)], "X", near, far, red, 0.004)
        for y in (0.16, 1.62):
            panel(body, "Door seam", [(y, 0.48), (y + 0.012, 0.48), (y + 0.012, 1.40 if y > 1 else 2.30), (y, 1.40 if y > 1 else 2.30)],
                  "X", near, far, trim, 0.007)
        for y in (-1.45, -0.22):
            panel(body, "Side door seam", [(y, 0.48), (y + 0.012, 0.48), (y + 0.012, 2.07), (y, 2.07)], "X", near, far, trim, 0.007)
        panel(body, "Sill", [(-1.40, 0.30), (1.58, 0.30), (1.58, 0.47), (-1.40, 0.47)], "X", near, far, trim, 0.008)
        for y in (0.32, -0.40):
            cube("Door handle", (side * 1.0, y, 1.36), (0.035, 0.20, 0.035), trim, 0.01)
        cube("Door mirror", (side * 1.15, 1.56, 1.58), (0.17, 0.10, 0.32), trim, 0.035)
        cylinder("Mirror arm", (side * 0.93, 1.56, 1.50), (side * 1.12, 1.56, 1.52), 0.025, trim, 10)
        turn = math.pi / 2 * side
        lettering("AMBULANCE", (side * (side_at(0.99, 2.20) + 0.012), -1.35, 2.225), (math.pi / 2 - math.atan(lean), 0, turn), 0.30, red)
        patch(body, "Headlight surround", (side * 0.74, 2.90, 0.84), (0.44, 0.5, 0.25), trim, 0.006)
        patch(body, "Headlight", (side * 0.72, 2.90, 0.84), (0.36, 0.5, 0.20), lamp, 0.010)
        patch(body, "Front indicator", (side * 0.88, 2.80, 0.84), (0.10, 0.3, 0.20), amber, 0.012)
    patch(body, "Grille", (0, 3.0, 0.83), (0.92, 0.5, 0.17), trim, 0.008)
    patch(body, "Front bumper", (0, 3.0, 0.52), (2.2, 0.62, 0.24), trim, 0.016)
    lettering("AMBULANCE", (0, 2.42, 1.300), (math.atan(0.34), 0, math.pi), 0.22, red, mirrored=True)
    for x in (-0.36, 0.34):
        cylinder("Wiper", (x, 2.12, 1.40), (x + 0.42, 1.98, 1.555), 0.012, trim, 8)

    # The rear: two doors, chevrons, lamps and a step.
    back = -3.0
    door = [(-0.86, 0.60), (0.86, 0.60), (0.80, 2.38), (-0.80, 2.38)]
    prism("Rear doors", door, "Y", back - 0.012, back + 0.05, paint)
    for side in (-1, 1):
        window = [(side * 0.12, 1.52), (side * 0.70, 1.52), (side * 0.68, 2.02), (side * 0.12, 2.02)]
        prism("Rear window", window, "Y", back - 0.020, back, glass)
        # The same chequers as the sides, below the windows.
        step = 0.215
        for i in range(4):
            x0, x1 = i * step + 0.012, (i + 1) * step + 0.012
            for row in range(4):
                low = 0.63 + row * 0.215
                prism("Chequer", [(side * x0, low), (side * x1, low), (side * x1, low + step), (side * x0, low + step)],
                      "Y", back - 0.016, back, red if (i + row) % 2 else yellow)
        cube("Door handle", (side * 0.09, back - 0.035, 1.49), (0.045, 0.04, 0.16), trim, 0.01)
        for z in (0.72, 1.46, 2.22):
            cube("Hinge", (side * 0.875, back - 0.015, z), (0.05, 0.05, 0.10), trim, 0.01)
        cube("Tail light", (side * 0.915, back - 0.008, 1.02), (0.085, 0.05, 0.34), lens, 0.012)
        cube("Rear indicator", (side * 0.915, back - 0.008, 1.265), (0.085, 0.05, 0.13), amber, 0.012)
        cube("Rear beacon", (side * 0.60, back - 0.005, 2.465), (0.30, 0.06, 0.09), beacon_red if side < 0 else beacon_blue, 0.02)
    cube("Door gap", (0, back - 0.014, 1.49), (0.014, 0.012, 1.78), trim, 0)
    lettering("AMBULANCE", (0, back - 0.0145, 2.20), (math.pi / 2, 0, 0), 0.24, red)
    cube("Step bumper", (0, back - 0.07, 0.46), (1.90, 0.30, 0.16), trim, 0.03)
    cube("Step tread", (0, back - 0.08, 0.545), (1.10, 0.22, 0.012), alloy, 0.004)
    cube("Plate", (0.0, back - 0.225, 0.46), (0.37, 0.016, 0.12), plate, 0.004)
    for i in range(7):
        if i != 3:
            cube("Plate character", (-0.135 + i * 0.045, back - 0.235, 0.462), (0.028, 0.006, 0.065), maroon, 0)

    # A light bar over the cab, and an air unit on the roof behind it.
    cube("Light bar base", (0, 0.55, 2.655), (1.50, 0.34, 0.06), trim, 0.02)
    for side in (-1, 1):
        cube("Beacon", (side * 0.46, 0.55, 2.735), (0.56, 0.30, 0.12), beacon_red if side < 0 else beacon_blue, 0.035)
    cube("Light bar centre", (0, 0.55, 2.73), (0.30, 0.28, 0.10), paint, 0.03)
    cube("Roof unit", (0, -1.30, 2.69), (0.90, 1.10, 0.16), paint, 0.05)
    cube("Underbody", (0, -0.1, 0.40), (1.15, 5.4, 0.16), trim, 0)
    smooth_by_angle(38)
    export("ambulance")


def tree():
    reset()
    rng = random.Random(28)
    bark = material("Bark", (0.19, 0.14, 0.1), 0, 0.96)
    leaves = [material("Foliage %d" % i, color, 0, 0.93) for i, color in enumerate(
        [(0.08, 0.19, 0.075), (0.12, 0.25, 0.09), (0.16, 0.29, 0.1)])]
    cylinder("Trunk", (0, 0, 0), (0, 0, 3.2), 0.18, bark)
    for i in range(12):
        angle = i * 2.4
        radius = rng.uniform(0.55, 1.35)
        height = rng.uniform(2.5, 4.4)
        end = (math.cos(angle) * radius, math.sin(angle) * radius, height)
        cylinder("Branch", (0, 0, 1.8), end, 0.055, bark, 12)
        foliage(end, leaves[i % 3], rng)
    foliage((0, 0, 4.1), leaves[1], rng)
    export("tree")


if "--crash-models" in sys.argv:
    motorcycle(False)
    fallen_rider()
elif "--ambulance-model" in sys.argv:
    ambulance()
elif "--police-models" in sys.argv:
    car(police=True)
    motorcycle(police=True)
elif "--walking-model" in sys.argv:
    walking_rider()
else:
    walking_rider()
    motorcycle()
    car()
    ambulance()
    car(police=True)
    motorcycle(police=True)
    tree()
    motorcycle(False)
    fallen_rider()
