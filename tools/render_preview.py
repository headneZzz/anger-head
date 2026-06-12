# Контрольный рендер моделей в Blender: импорт GLB и кадр в EEVEE.
import bpy
import math
import os

MODELS = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models"))
OUT = os.path.join(os.path.dirname(__file__), "preview.png")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()

# Расставляем персонажей и реквизит в ряд
layout = [
    ("peasant.glb", (-1.6, 0, 0), 1.0),
    ("knight.glb", (-0.5, 0, 0), 1.0),
    ("poop.glb", (0.35, -0.3, 0.3), 2.2),
    ("barrel.glb", (1.0, 0, 0), 1.0),
    ("table_wood.glb", (2.2, 0, 0), 1.0),
]
for fname, loc, scale in layout:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, fname))
    for obj in set(bpy.data.objects) - before:
        if obj.parent is None:
            obj.location = loc
            obj.scale = (scale, scale, scale)

# Персонажи: части лежат в куче у origin; разнесём по местам как в игре
PIVOTS = {
    "Torso": (0, 0, 1.14), "Head": (0, 0, 1.63),
    "ArmL": (-0.33, 0, 1.36), "ArmR": (0.33, 0, 1.36),
    "LegL": (-0.13, 0, 0.85), "LegR": (0.13, 0, 0.85),
}
for obj in bpy.data.objects:
    base = obj.name.split(".")[0]
    if base in PIVOTS:
        px, py, pz = PIVOTS[base]
        obj.location = (obj.location.x + px, obj.location.y + py, obj.location.z + pz)

# Свет и камера
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", type="SUN"))
sun.data.energy = 3.0
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
bpy.context.collection.objects.link(sun)

fill = bpy.data.objects.new("Fill", bpy.data.lights.new("Fill", type="AREA"))
fill.data.energy = 300
fill.location = (-2, -4, 2.5)
bpy.context.collection.objects.link(fill)

cam_data = bpy.data.cameras.new("Cam")
cam = bpy.data.objects.new("Cam", cam_data)
cam.location = (0.3, -5.2, 1.6)
cam.rotation_euler = (math.radians(83), 0, 0)
bpy.context.collection.objects.link(cam)
bpy.context.scene.camera = cam

world = bpy.data.worlds["World"] if "World" in bpy.data.worlds else bpy.data.worlds.new("World")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.04, 0.02, 0.08, 1)
bpy.context.scene.world = world

scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("RENDERED ->", OUT)
