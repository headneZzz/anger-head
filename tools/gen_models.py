# Генератор lowpoly-моделей для ANGER HEAD (средневековье + щепотка стимпанка).
# Запуск: blender.exe --background --python gen_models.py
# Экспорт GLB в ../assets/models/. Контракт для персонажей: объекты
# Torso/Head/ArmL/ArmR/LegL/LegR, геометрия каждого относительно его пивота.
import bpy
import bmesh
import math
import os
import random
from mathutils import Matrix, Vector, Euler

random.seed(7)
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "assets", "models"))
os.makedirs(OUT, exist_ok=True)

# Помимо GLB сохраняем общий .blend с галереей всех моделей
BLEND_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "blender"))
os.makedirs(BLEND_DIR, exist_ok=True)
with open(os.path.join(BLEND_DIR, ".gdignore"), "w") as f:
    f.write("")  # чтобы Godot не пытался импортировать .blend

# Позиции моделей в галерее .blend
GALLERY_SLOTS = {
    "peasant.glb": (0, 0, 0),
    "knight.glb": (2, 0, 0),
    "poop.glb": (3.6, 0, 0.4),
    "table_wood.glb": (5.5, 0, 0),
    "barrel.glb": (7.5, 0, 0),
    "cart.glb": (10, 0, 0),
    "hut.glb": (16, 0, 0),
    "pine.glb": (22, 0, 0),
    "oak.glb": (26, 0, 0),
    "house1.glb": (32, 0, 0),
    "house2.glb": (40, 0, 0),
    "stall.glb": (46, 0, 0),
    "well.glb": (50, 0, 0),
    "pennants.glb": (54, 0, 2),
    "megastructure.glb": (0, 250, 0),
}
# Сборка персонажа в галерее: части по их игровым пивотам
PART_PIVOTS = {
    "Torso": (0, 0, 1.14), "Head": (0, 0, 1.63),
    "ArmL": (-0.33, 0, 1.36), "ArmR": (0.33, 0, 1.36),
    "LegL": (-0.13, 0, 0.85), "LegR": (0.13, 0, 0.85),
}

# Цвета
TUNIC = (0.45, 0.35, 0.20)
TUNIC_DARK = (0.30, 0.22, 0.12)
SKIN = (0.85, 0.62, 0.42)
SKIN_DARK = (0.72, 0.50, 0.34)
STRAW = (0.78, 0.66, 0.28)
PANTS = (0.32, 0.32, 0.42)
STEEL = (0.72, 0.76, 0.85)
STEEL_DARK = (0.45, 0.48, 0.56)
BRASS = (0.78, 0.58, 0.22)
COPPER = (0.65, 0.38, 0.22)
CRIMSON = (0.75, 0.10, 0.14)
WOOD = (0.48, 0.32, 0.16)
WOOD_DARK = (0.33, 0.21, 0.10)
BRICK = (0.48, 0.24, 0.16)
BRICK2 = (0.42, 0.20, 0.14)
STONE = (0.42, 0.40, 0.38)
STONE_DARK = (0.30, 0.28, 0.27)
POOP = (0.36, 0.21, 0.08)
POOP_LIGHT = (0.44, 0.27, 0.11)
WHITE = (0.95, 0.95, 0.95)
BLACK = (0.05, 0.05, 0.05)
TEETH = (0.92, 0.88, 0.62)
PINE = (0.12, 0.32, 0.16)
PINE_DARK = (0.08, 0.24, 0.12)
LEAF = (0.22, 0.45, 0.16)

# Индексы материалов
M_VCOL = 0
M_METAL = 1
M_GLOW_WARM = 2    # тёплый свет окон и фонарей
M_GLOW_FIRE = 3    # огонь, кузня


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()


def make_materials():
    mats = []

    def base(name):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        return m, m.node_tree.nodes["Principled BSDF"], m.node_tree

    m, bsdf, tree = base("VCol")
    vc = tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    tree.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    mats.append(m)

    m, bsdf, tree = base("Metal")
    vc = tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    tree.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Metallic"].default_value = 0.9
    bsdf.inputs["Roughness"].default_value = 0.4
    mats.append(m)

    for name, col, strength in [
        ("GlowWarm", (1.0, 0.78, 0.35), 0.9),
        ("GlowFire", (1.0, 0.42, 0.08), 1.4),
    ]:
        m, bsdf, tree = base(name)
        bsdf.inputs["Base Color"].default_value = (*[c * 0.25 for c in col], 1.0)
        bsdf.inputs["Emission Color"].default_value = (*col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = strength
        mats.append(m)
    return mats


MATS = None


class B:
    """Сборщик одного объекта из примитивов."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.float_color.new("Col")

    def _apply(self, ret, color, mat, loc, rot, scale):
        verts = [v for v in ret["verts"]]
        m = Matrix.LocRotScale(Vector(loc), Euler(rot), Vector(scale))
        bmesh.ops.transform(self.bm, matrix=m, verts=verts)
        faces = {f for v in verts for f in v.link_faces}
        for f in faces:
            f.material_index = mat
            for loop in f.loops:
                loop[self.col] = (*color, 1.0)

    def cube(self, color, mat=M_VCOL, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
        ret = bmesh.ops.create_cube(self.bm, size=1.0)
        self._apply(ret, color, mat, loc, rot, scale)

    def cyl(self, color, mat=M_VCOL, loc=(0, 0, 0), rot=(0, 0, 0), r=0.5, depth=1.0, seg=10):
        ret = bmesh.ops.create_cone(self.bm, cap_ends=True, segments=seg,
                                    radius1=r, radius2=r, depth=depth)
        self._apply(ret, color, mat, loc, rot, (1, 1, 1))

    def cone(self, color, mat=M_VCOL, loc=(0, 0, 0), rot=(0, 0, 0), r1=0.5, r2=0.05, depth=1.0, seg=10):
        ret = bmesh.ops.create_cone(self.bm, cap_ends=True, segments=seg,
                                    radius1=r1, radius2=r2, depth=depth)
        self._apply(ret, color, mat, loc, rot, (1, 1, 1))

    def ico(self, color, mat=M_VCOL, loc=(0, 0, 0), rot=(0, 0, 0), r=0.5, scale=(1, 1, 1), sub=1):
        ret = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=r)
        self._apply(ret, color, mat, loc, rot, scale)

    def gear(self, color, mat=M_METAL, loc=(0, 0, 0), rot=(0, 0, 0), r=1.0, depth=0.3, teeth=10):
        """Шестерня: диск + зубья по кругу (стимпанк как в Warcraft)."""
        self.cyl(color, mat, loc=loc, rot=rot, r=r, depth=depth, seg=14)
        hub = [c * 0.7 for c in color]
        self.cyl(hub, mat, loc=loc, rot=rot, r=r * 0.25, depth=depth * 1.6, seg=8)
        rot_m = Euler(rot).to_matrix()
        for i in range(teeth):
            a = i / teeth * 2 * math.pi
            local = Vector((math.cos(a) * r * 1.08, math.sin(a) * r * 1.08, 0))
            world = rot_m @ local + Vector(loc)
            tooth_rot = (Euler(rot).to_quaternion() @ Euler((0, 0, a)).to_quaternion()).to_euler()
            self.cube(color, mat, loc=world, rot=tooth_rot,
                      scale=(r * 0.22, r * 0.16, depth * 0.9))

    def done(self):
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for m in MATS:
            mesh.materials.append(m)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def export_glb(objects, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, filename),
        export_format="GLB",
        use_selection=True,
    )
    print("EXPORTED", filename)
    # В галерею .blend идут КОПИИ с префиксом модели, оригиналы удаляем:
    # иначе одинаковые имена частей (Torso и т.п.) получают суффиксы .001
    # и ломают поиск частей в Godot
    model_name = filename.replace(".glb", "")
    slot = Vector(GALLERY_SLOTS.get(filename, (0, -10, 0)))
    col = bpy.data.collections.new(model_name)
    bpy.context.scene.collection.children.link(col)
    for o in objects:
        base = o.name.split(".")[0]
        dup = o.copy()
        dup.name = "%s_%s" % (model_name, base)
        dup.location = slot + Vector(PART_PIVOTS.get(base, (0, 0, 0)))
        col.objects.link(dup)
        bpy.data.objects.remove(o, do_unlink=True)


# ============ КРЕСТЬЯНИН (кидает говном) ============
def build_peasant():
    objs = []

    t = B("Torso")
    t.cube(TUNIC, loc=(0, 0, -0.10), scale=(0.54, 0.36, 0.40))       # рубаха навыпуск
    t.cube(TUNIC, loc=(0, 0, 0.16), scale=(0.46, 0.31, 0.28))
    t.cube(TUNIC_DARK, loc=(0, 0, -0.04), scale=(0.56, 0.38, 0.06))  # пояс-верёвка
    t.cube(WOOD_DARK, loc=(0.12, -0.17, 0.02), scale=(0.14, 0.05, 0.18))  # заплатка
    objs.append(t.done())

    h = B("Head")
    h.ico(SKIN, loc=(0.005, 0, 0.01), r=1.0, scale=(0.165, 0.19, 0.175), sub=2)  # картофелина
    h.ico(SKIN_DARK, loc=(0, -0.175, -0.01), r=0.05)                              # нос картошкой
    h.cube((0.15, 0.03, 0.03), loc=(0, -0.155, -0.095), scale=(0.15, 0.06, 0.075))  # открытый рот
    # КРИВЫЕ ЗУБЫ
    h.cube(TEETH, loc=(-0.05, -0.185, -0.075), rot=(0, 0.25, 0.1), scale=(0.028, 0.02, 0.045))
    h.cube(TEETH, loc=(-0.005, -0.19, -0.07), rot=(0, -0.15, 0), scale=(0.026, 0.02, 0.05))
    h.cube(TEETH, loc=(0.05, -0.185, -0.078), rot=(0, 0.35, -0.12), scale=(0.03, 0.02, 0.04))
    h.cube(TEETH, loc=(0.02, -0.185, -0.12), rot=(0, -0.3, 0.1), scale=(0.026, 0.02, 0.04))
    # Глаза: один большой выпученный, второй прищуренный
    h.ico(WHITE, loc=(-0.07, -0.16, 0.05), r=0.042)
    h.ico(BLACK, loc=(-0.079, -0.193, 0.057), r=0.017)
    h.ico(WHITE, loc=(0.07, -0.165, 0.05), r=0.026)
    h.ico(BLACK, loc=(0.074, -0.185, 0.053), r=0.012)
    # Злые брови
    h.cube((0.25, 0.15, 0.08), loc=(-0.07, -0.165, 0.10), rot=(0, -0.45, 0), scale=(0.06, 0.02, 0.018))
    h.cube((0.25, 0.15, 0.08), loc=(0.07, -0.168, 0.085), rot=(0, 0.5, 0), scale=(0.055, 0.02, 0.018))
    # Соломенная шляпа с торчащей соломинкой
    h.cone(STRAW, loc=(0, 0, 0.17), r1=0.30, r2=0.06, depth=0.13, seg=10)
    h.cyl(STRAW, loc=(0.16, -0.1, 0.2), rot=(0.5, 0.6, 0), r=0.006, depth=0.16, seg=4)
    objs.append(h.done())

    for name in ["ArmL", "ArmR"]:
        a = B(name)
        a.cyl(TUNIC, loc=(0, 0, -0.16), r=0.07, depth=0.34, seg=8)   # рукав
        a.ico(SKIN, loc=(0, 0, -0.38), r=0.062)                       # кисть
        objs.append(a.done())

    for name in ["LegL", "LegR"]:
        l = B(name)
        l.cyl(PANTS, loc=(0, 0, -0.36), r=0.082, depth=0.72, seg=8)  # портки
        l.cube(STRAW, loc=(0, -0.05, -0.76), scale=(0.10, 0.20, 0.07))  # лапоть
        objs.append(l.done())

    export_glb(objs, "peasant.glb")


# ============ РЫЦАРЬ (бегун с мечом) ============
def build_knight():
    objs = []

    t = B("Torso")
    t.cube(STEEL, M_METAL, loc=(0, 0, 0), scale=(0.54, 0.38, 0.56))            # кираса
    t.cube((0.85, 0.88, 0.95), M_METAL, loc=(0, -0.20, 0.06), scale=(0.42, 0.06, 0.32))  # нагрудник
    t.cube(BRASS, M_METAL, loc=(0, -0.225, 0.06), scale=(0.30, 0.015, 0.05))   # латунная окантовка
    t.ico(STEEL, M_METAL, loc=(-0.31, 0, 0.24), r=0.135, scale=(1, 1, 0.8))    # наплечники
    t.ico(STEEL, M_METAL, loc=(0.31, 0, 0.24), r=0.135, scale=(1, 1, 0.8))
    t.cube(WOOD_DARK, loc=(0, 0, -0.26), scale=(0.55, 0.39, 0.07))             # пояс
    t.cube(CRIMSON, loc=(0, -0.21, -0.13), scale=(0.18, 0.04, 0.22))           # гербовая накидка
    objs.append(t.done())

    h = B("Head")
    h.cyl(STEEL, M_METAL, loc=(0, 0, 0), r=0.17, depth=0.30, seg=10)           # шлем
    h.ico(STEEL, M_METAL, loc=(0, 0, 0.15), r=0.17, scale=(1, 1, 0.55))        # купол
    h.cube(BLACK, loc=(0, -0.165, 0.03), scale=(0.15, 0.03, 0.028))            # щель визора
    h.cube(STEEL_DARK, M_METAL, loc=(0, -0.17, -0.06), scale=(0.12, 0.03, 0.07))  # решётка
    h.cube(BRASS, M_METAL, loc=(0, -0.155, 0.10), scale=(0.18, 0.025, 0.02))   # латунный обод
    h.cone(CRIMSON, loc=(0, 0.10, 0.30), rot=(0.6, 0, 0), r1=0.05, r2=0.008, depth=0.28, seg=7)  # плюмаж
    objs.append(h.done())

    a = B("ArmL")
    a.cyl(STEEL, M_METAL, loc=(0, 0, -0.16), r=0.075, depth=0.34, seg=8)
    a.ico(STEEL_DARK, M_METAL, loc=(0, 0, -0.38), r=0.07)
    objs.append(a.done())

    a = B("ArmR")
    a.cyl(STEEL, M_METAL, loc=(0, 0, -0.16), r=0.075, depth=0.34, seg=8)
    a.ico(STEEL_DARK, M_METAL, loc=(0, 0, -0.38), r=0.07)
    # СТАЛЬНОЙ МЕЧ вперёд из кулака
    a.cyl(WOOD_DARK, loc=(0, 0.06, -0.40), rot=(math.pi / 2, 0, 0), r=0.022, depth=0.14, seg=6)  # рукоять
    a.cube(BRASS, M_METAL, loc=(0, -0.04, -0.40), scale=(0.11, 0.025, 0.025))                    # гарда
    a.cube(STEEL, M_METAL, loc=(0, -0.34, -0.40), scale=(0.022, 0.58, 0.06))                     # клинок
    a.cube(STEEL, M_METAL, loc=(0, -0.65, -0.40), rot=(0.5, 0, 0), scale=(0.022, 0.06, 0.05))    # остриё
    objs.append(a.done())

    for name in ["LegL", "LegR"]:
        l = B(name)
        l.cyl(STEEL, M_METAL, loc=(0, 0, -0.36), r=0.085, depth=0.72, seg=8)
        l.cube(STEEL_DARK, M_METAL, loc=(0, -0.05, -0.76), scale=(0.10, 0.21, 0.07))  # сабатон
        objs.append(l.done())

    export_glb(objs, "knight.glb")


# ============ ГОВНО (снаряд) ============
def build_poop():
    p = B("Poop")
    p.ico(POOP, loc=(0, 0, -0.04), r=0.16, scale=(1, 1, 0.62), sub=1)
    p.ico(POOP_LIGHT, loc=(0.012, 0, 0.05), r=0.115, scale=(1, 1, 0.7), sub=1)
    p.ico(POOP, loc=(-0.005, 0.01, 0.115), r=0.075, scale=(1, 1, 0.75), sub=1)
    p.cone(POOP_LIGHT, loc=(0.02, -0.01, 0.18), rot=(0.3, 0.5, 0), r1=0.035, r2=0.006, depth=0.08, seg=6)  # завиток
    # Глазки
    p.ico(WHITE, loc=(-0.055, -0.10, 0.06), r=0.042)
    p.ico(WHITE, loc=(0.055, -0.10, 0.06), r=0.042)
    p.ico(BLACK, loc=(-0.05, -0.135, 0.065), r=0.018)
    p.ico(BLACK, loc=(0.06, -0.135, 0.065), r=0.018)
    # Мухи
    p.ico(BLACK, loc=(-0.12, 0.07, 0.16), r=0.014)
    p.ico(BLACK, loc=(0.13, 0.03, 0.21), r=0.012)
    export_glb([p.done()], "poop.glb")


# ============ ДЕРЕВЯННЫЙ СТОЛ ============
def build_table():
    t = B("Table")
    for i, y in enumerate([-0.30, 0.0, 0.30]):
        shade = 0.92 + 0.08 * (i % 2)
        t.cube((WOOD[0] * shade, WOOD[1] * shade, WOOD[2] * shade),
               loc=(0, y, 0.745), scale=(1.32, 0.285, 0.06))
    for sx in [-0.52, 0.52]:
        t.cube(WOOD_DARK, loc=(sx, 0, 0.36), rot=(0.45, 0, 0), scale=(0.07, 0.08, 0.80))
        t.cube(WOOD_DARK, loc=(sx, 0, 0.36), rot=(-0.45, 0, 0), scale=(0.07, 0.08, 0.80))
    t.cube(WOOD_DARK, loc=(0, 0, 0.30), rot=(0, math.pi / 2, 0), scale=(0.06, 0.06, 1.0))
    export_glb([t.done()], "table_wood.glb")


# ============ БОЧКА ============
def build_barrel():
    b = B("Barrel")
    b.cyl(WOOD, loc=(0, 0, 0.11), r=0.27, depth=0.22, seg=12)
    b.cyl((WOOD[0] * 1.1, WOOD[1] * 1.1, WOOD[2] * 1.1), loc=(0, 0, 0.42), r=0.33, depth=0.44, seg=12)
    b.cyl(WOOD, loc=(0, 0, 0.74), r=0.27, depth=0.22, seg=12)
    for z in [0.22, 0.63]:
        b.cyl((0.2, 0.2, 0.24), M_METAL, loc=(0, 0, z), r=0.345, depth=0.045, seg=12)
    b.cyl(WOOD_DARK, loc=(0, -0.3, 0.42), rot=(math.pi / 2, 0, 0), r=0.04, depth=0.1, seg=6)  # пробка
    export_glb([b.done()], "barrel.glb")


# ============ ТЕЛЕГА ============
def build_cart():
    c = B("Cart")
    for i, x in enumerate([-0.36, -0.12, 0.12, 0.36]):
        shade = 0.9 + 0.1 * (i % 2)
        c.cube((WOOD[0] * shade, WOOD[1] * shade, WOOD[2] * shade),
               loc=(x, 0, 0.55), scale=(0.235, 2.0, 0.06))
    for sx in [-0.5, 0.5]:
        c.cube(WOOD_DARK, loc=(sx, 0, 0.68), scale=(0.06, 2.0, 0.22))
    c.cube(WOOD_DARK, loc=(0, 1.0, 0.68), scale=(1.06, 0.06, 0.22))
    for sx in [-0.56, 0.56]:
        c.cyl(WOOD_DARK, loc=(sx, 0.35, 0.45), rot=(0, math.pi / 2, 0), r=0.45, depth=0.08, seg=10)
        c.ico(BRASS, M_METAL, loc=(sx * 1.08, 0.35, 0.45), r=0.07)  # латунная ступица
    for sx in [-0.3, 0.3]:
        c.cyl(WOOD, loc=(sx, -1.35, 0.5), rot=(math.pi / 2 - 0.15, 0, 0), r=0.035, depth=0.9, seg=6)
    export_glb([c.done()], "cart.glb")


# ============ ИЗБА ============
def build_hut():
    h = B("Hut")
    for i in range(5):
        z = 0.24 + i * 0.42
        shade = 0.88 + 0.12 * (i % 2)
        col = (WOOD[0] * shade, WOOD[1] * shade, WOOD[2] * shade)
        for y in [-1.45, 1.45]:
            h.cyl(col, loc=(0, y, z), rot=(0, math.pi / 2, 0), r=0.21, depth=3.5, seg=8)
        for x in [-1.65, 1.65]:
            h.cyl(col, loc=(x, 0, z + 0.21), rot=(math.pi / 2, 0, 0), r=0.21, depth=3.3, seg=8)
    # Соломенная крыша-пирамида
    h.cone(STRAW, loc=(0, 0, 3.0), rot=(0, 0, math.pi / 4), r1=2.7, r2=0.15, depth=1.5, seg=4)
    # Дверь и тёплое окно
    h.cube(WOOD_DARK, loc=(0, -1.72, 0.95), scale=(0.7, 0.1, 1.5))
    h.cube((1.0, 0.8, 0.35), M_GLOW_WARM, loc=(1.0, -1.72, 1.3), scale=(0.55, 0.08, 0.5))
    # Кирпичная труба с дымком (стимпанк-набалдашник)
    h.cube(BRICK, loc=(0.8, 0.5, 3.5), scale=(0.4, 0.4, 1.2))
    h.cyl(COPPER, M_METAL, loc=(0.8, 0.5, 4.2), r=0.14, depth=0.25, seg=8)
    export_glb([h.done()], "hut.glb")


# ============ ФАХВЕРКОВЫЙ ДОМ (2 варианта) ============
def build_house(idx):
    h = B("House%d" % idx)
    PLASTER = (0.80, 0.74, 0.62) if idx == 1 else (0.74, 0.70, 0.58)
    BEAM = (0.24, 0.16, 0.09)
    TILE = (0.58, 0.26, 0.16) if idx == 1 else (0.45, 0.30, 0.20)
    SHUT = (0.35, 0.45, 0.28) if idx == 1 else (0.50, 0.28, 0.18)
    w, d = 5.6, 5.0
    wall_h = 2.6
    # Каменный цоколь
    h.cube(STONE, loc=(0, 0, 0.3), scale=(w, d, 0.6))
    z = 0.6
    for fl in range(2):
        over = fl * 0.3
        ww, dd = w + over * 2, d + over * 2
        h.cube(PLASTER, loc=(0, 0, z + wall_h / 2), scale=(ww, dd, wall_h))
        # Фахверк-балки и окна вокруг ВСЕХ четырёх стен
        for dx, dy in [(0, -1), (0, 1), (-1, 0), (1, 0)]:
            along_x = (dy != 0)
            half = (ww if along_x else dd) / 2.0
            off = (dd if along_x else ww) / 2.0 + 0.05

            def wp(t, zz):
                # точка на стене: t вдоль стены, zz высота
                return (t if along_x else dx * off, dy * off if along_x else t, zz)

            beam_h = (half * 2, 0.1, 0.18) if along_x else (0.1, half * 2, 0.18)
            post = (0.18, 0.1, wall_h) if along_x else (0.1, 0.18, wall_h)
            h.cube(BEAM, loc=wp(0, z + 0.09), scale=beam_h)
            h.cube(BEAM, loc=wp(0, z + wall_h - 0.09), scale=beam_h)
            for t in (-half + 0.12, 0, half - 0.12):
                h.cube(BEAM, loc=wp(t, z + wall_h / 2), scale=post)
            diag_rot = (0, 0.85, 0) if along_x else (0.85, 0, 0)
            diag_rot2 = (0, -0.85, 0) if along_x else (-0.85, 0, 0)
            diag_s = (0.14, 0.09, wall_h * 1.02) if along_x else (0.09, 0.14, wall_h * 1.02)
            h.cube(BEAM, loc=wp(-half / 2, z + wall_h / 2), rot=diag_rot, scale=diag_s)
            h.cube(BEAM, loc=wp(half / 2, z + wall_h / 2), rot=diag_rot2, scale=diag_s)
            # Окна со ставнями (на заднюю стену не тратимся)
            if (dx, dy) == (0, 1):
                continue
            for t in (-half / 2, half / 2):
                win_s = (0.6, 0.08, 0.75) if along_x else (0.08, 0.6, 0.75)
                cross_v = (0.07, 0.06, 0.75) if along_x else (0.06, 0.07, 0.75)
                cross_h = (0.6, 0.06, 0.07) if along_x else (0.06, 0.6, 0.07)
                shut_s = (0.24, 0.07, 0.75) if along_x else (0.07, 0.24, 0.75)
                shut_off = 0.45
                h.cube((0.13, 0.11, 0.09), loc=wp(t, z + wall_h * 0.55), scale=win_s)
                h.cube(BEAM, loc=wp(t, z + wall_h * 0.55), scale=cross_v)
                h.cube(BEAM, loc=wp(t, z + wall_h * 0.55), scale=cross_h)
                h.cube(SHUT, loc=wp(t - shut_off, z + wall_h * 0.55), scale=shut_s)
                h.cube(SHUT, loc=wp(t + shut_off, z + wall_h * 0.55), scale=shut_s)
        z += wall_h
    # Дверь
    h.cube(WOOD_DARK, loc=(1.0 if idx == 1 else -1.0, -d / 2 - 0.08, 1.55), scale=(0.95, 0.16, 1.9))
    h.ico(BRASS, M_METAL, loc=(0.65 if idx == 1 else -1.35, -d / 2 - 0.18, 1.5), r=0.05)
    # Чердак и двускатная крыша (конёк вдоль X)
    h.cube(PLASTER, loc=(0, 0, z + 0.7), scale=(w + 0.4, d - 0.8, 1.5))
    roof_w = w + 1.2
    h.cube(TILE, loc=(0, -(d / 4 + 0.15), z + 0.85), rot=(0.82, 0, 0), scale=(roof_w, d * 0.78, 0.16))
    h.cube(TILE, loc=(0, (d / 4 + 0.15), z + 0.85), rot=(-0.82, 0, 0), scale=(roof_w, d * 0.78, 0.16))
    h.cube(BEAM, loc=(0, 0, z + 1.72), scale=(roof_w, 0.32, 0.2))
    # Труба
    h.cube(BRICK, loc=(-1.4 if idx == 1 else 1.4, 0.9, z + 2.1), scale=(0.5, 0.5, 1.5))
    export_glb([h.done()], "house%d.glb" % idx)


# ============ РЫНОЧНЫЙ ЛОТОК ============
def build_stall():
    s = B("Stall")
    # Прилавок
    s.cube(WOOD, loc=(0, 0, 0.85), scale=(2.4, 1.2, 0.1))
    s.cube(WOOD_DARK, loc=(0, 0, 0.42), scale=(2.2, 1.0, 0.75))
    # Стойки
    for sx in (-1.1, 1.1):
        for sy in (-0.55, 0.55):
            s.cube(WOOD_DARK, loc=(sx, sy, 1.1), scale=(0.12, 0.12, 2.2))
    # Полосатый навес
    for i in range(6):
        x = -1.25 + i * 0.5
        col = CRIMSON if i % 2 == 0 else (0.92, 0.88, 0.80)
        s.cube(col, loc=(x, 0, 2.28), rot=(0.35, 0, 0), scale=(0.5, 1.7, 0.07))
    # Товары: тыквы и мешки
    s.ico((0.9, 0.5, 0.12), loc=(-0.6, -0.2, 1.05), r=0.18, scale=(1, 1, 0.8))
    s.ico((0.85, 0.45, 0.1), loc=(-0.25, 0.15, 1.02), r=0.14, scale=(1, 1, 0.8))
    s.ico((0.6, 0.5, 0.35), loc=(0.5, 0, 1.1), r=0.22, scale=(1, 1.2, 0.9))
    s.ico((0.55, 0.45, 0.3), loc=(0.95, -0.25, 1.05), r=0.17, scale=(1, 1, 0.85))
    export_glb([s.done()], "stall.glb")


# ============ КОЛОДЕЦ ============
def build_well():
    w = B("Well")
    w.cyl(STONE, loc=(0, 0, 0.4), r=0.85, depth=0.8, seg=10)
    w.cyl(BLACK, loc=(0, 0, 0.82), r=0.65, depth=0.05, seg=10)
    for sx in (-0.75, 0.75):
        w.cube(WOOD_DARK, loc=(sx, 0, 1.5), scale=(0.14, 0.14, 1.5))
    w.cyl(WOOD, loc=(0, 0, 1.45), rot=(0, math.pi / 2, 0), r=0.07, depth=1.4, seg=6)
    # Крыша
    w.cube((0.58, 0.26, 0.16), loc=(0, -0.35, 2.35), rot=(0.7, 0, 0), scale=(2.0, 0.9, 0.08))
    w.cube((0.58, 0.26, 0.16), loc=(0, 0.35, 2.35), rot=(-0.7, 0, 0), scale=(2.0, 0.9, 0.08))
    # Ведро
    w.cyl(WOOD_DARK, loc=(0.25, 0, 1.05), r=0.13, depth=0.22, seg=8)
    export_glb([w.done()], "well.glb")


# ============ ГИРЛЯНДА ФЛАЖКОВ ============
def build_pennants():
    p = B("Pennants")
    cols = [CRIMSON, (0.22, 0.4, 0.7), (0.85, 0.72, 0.2), (0.3, 0.55, 0.3)]
    n = 11
    for i in range(n + 1):
        t = i / n
        x = -3.5 + 7.0 * t
        sag = -0.55 * math.sin(math.pi * t)
        if i < n:
            x2 = -3.5 + 7.0 * (i + 1) / n
            sag2 = -0.55 * math.sin(math.pi * (i + 1) / n)
            mid = ((x + x2) / 2, 0, (sag + sag2) / 2)
            ang = math.atan2(sag2 - sag, x2 - x)
            p.cube(WOOD_DARK, loc=mid, rot=(0, -ang, 0), scale=(0.68, 0.03, 0.03))  # верёвка
            p.cube(cols[i % 4], loc=(mid[0], 0, mid[2] - 0.22), rot=(0, -ang, 0), scale=(0.3, 0.02, 0.4))
    export_glb([p.done()], "pennants.glb")


# ============ ДЕРЕВЬЯ ============
def build_pine():
    t = B("Pine")
    t.cyl(WOOD_DARK, loc=(0, 0, 0.6), r=0.18, depth=1.2, seg=7)
    t.cone(PINE, loc=(0, 0, 1.9), r1=1.5, r2=0.05, depth=2.2, seg=8)
    t.cone(PINE_DARK, loc=(0, 0, 3.3), r1=1.1, r2=0.04, depth=1.8, seg=8)
    t.cone(PINE, loc=(0, 0, 4.5), r1=0.7, r2=0.02, depth=1.5, seg=7)
    export_glb([t.done()], "pine.glb")


def build_oak():
    t = B("Oak")
    t.cyl(WOOD_DARK, loc=(0, 0, 0.9), rot=(0.06, 0.04, 0), r=0.22, depth=1.8, seg=7)
    t.ico(LEAF, loc=(0, 0, 2.5), r=1.3, scale=(1, 1, 0.85), sub=1)
    t.ico(PINE, loc=(0.8, 0.4, 2.1), r=0.8, sub=1)
    t.ico((LEAF[0] * 1.2, LEAF[1] * 1.2, LEAF[2] * 1.2), loc=(-0.7, -0.3, 2.2), r=0.75, sub=1)
    export_glb([t.done()], "oak.glb")


# ============ СРЕДНЕВЕКОВАЯ МЕГАСТРУКТУРА (стимпанк-замок) ============
def build_megastructure():
    m = B("Mega")
    tiers = [(58, 30, 0), (46, 27, 30), (35, 25, 57), (25, 23, 82), (16, 21, 105)]
    for ti, (r, h, z0) in enumerate(tiers):
        col = BRICK if ti % 2 == 0 else STONE
        m.cyl(col, loc=(0, 0, z0 + h / 2), r=r, depth=h, seg=16)
        # Зубцы по кромке яруса
        n = max(10, int(r * 0.45))
        for i in range(n):
            a = i / n * 2 * math.pi
            m.cube(STONE_DARK, loc=(math.cos(a) * (r - 1.2), math.sin(a) * (r - 1.2), z0 + h + 1.1),
                   rot=(0, 0, a), scale=(2.4, 2.6, 2.2))
        # Тёплые окна-бойницы
        for row in range(3):
            wz = z0 + 5.5 + row * 7.5
            if wz > z0 + h - 2:
                continue
            wn = max(12, int(r * 0.55))
            for i in range(wn):
                if random.random() < 0.42:
                    continue
                a = (i + 0.37 * row) / wn * 2 * math.pi
                mat = M_GLOW_FIRE if random.random() < 0.18 else M_GLOW_WARM
                m.cube((1, 1, 1), mat,
                       loc=(math.cos(a) * r, math.sin(a) * r, wz),
                       rot=(0, 0, a), scale=(0.6, 1.5, 2.8))
        # Гербовые знамёна
        if ti < 4:
            for i in range(4):
                a = (i + 0.5) / 4 * 2 * math.pi + ti * 0.4
                m.cube(CRIMSON, loc=(math.cos(a) * (r + 0.4), math.sin(a) * (r + 0.4), z0 + h - 6),
                       rot=(0, 0, a), scale=(0.3, 3.5, 9))
    # Контрфорсы
    for i in range(8):
        a = (i + 0.5) / 8 * 2 * math.pi
        m.cube(STONE_DARK, loc=(math.cos(a) * 64, math.sin(a) * 64, 13),
               rot=(0, -0.95, a), scale=(30, 4.5, 5))
    # ГИГАНТСКИЕ ШЕСТЕРНИ (Warcraft-стимпанк) на фасаде
    m.gear(BRASS, M_METAL, loc=(-28, -51, 38), rot=(math.pi / 2, 0, 0.4), r=9, depth=2.5, teeth=12)
    m.gear(COPPER, M_METAL, loc=(-14, -54, 47), rot=(math.pi / 2, 0, 0.2), r=5.5, depth=2.2, teeth=10)
    m.gear(BRASS, M_METAL, loc=(30, -47, 64), rot=(math.pi / 2, 0, -0.3), r=7, depth=2.5, teeth=11)
    # Медные трубы вдоль стены с паровыми клапанами
    for x, top in [(-40, 70), (42, 88), (12, 102)]:
        m.cyl(COPPER, M_METAL, loc=(x * 0.8, -math.sqrt(max(1, 58 * 58 - x * x)) * 0.8, top / 2),
              r=1.3, depth=top, seg=8)
        m.ico(BRASS, M_METAL, loc=(x * 0.8, -math.sqrt(max(1, 58 * 58 - x * x)) * 0.8, top), r=2.0)
    # Дымовые трубы
    for a_deg, tier_top in [(30, 57), (160, 82), (260, 30)]:
        a = math.radians(a_deg)
        rr = 30
        m.cube(BRICK2, loc=(math.cos(a) * rr, math.sin(a) * rr, tier_top + 5), scale=(3, 3, 12))
    # Ворота с решёткой
    m.cube(WOOD_DARK, loc=(0, -56.5, 10), scale=(16, 6, 20))
    for i in range(5):
        m.cube(STEEL_DARK, M_METAL, loc=(-6 + i * 3, -58.5, 10), scale=(0.6, 1.2, 19))
    m.cube(STEEL_DARK, M_METAL, loc=(0, -58.5, 14), scale=(15, 1.2, 0.6))
    m.cube(STEEL_DARK, M_METAL, loc=(0, -58.5, 7), scale=(15, 1.2, 0.6))
    # Шпиль с флагом и сигнальным огнём
    m.cone(STONE_DARK, loc=(0, 0, 141), r1=13, r2=1.2, depth=30, seg=10)
    m.cyl(WOOD_DARK, loc=(0, 0, 165), r=0.7, depth=20, seg=6)
    m.cube(CRIMSON, loc=(4.5, 0, 172), scale=(9, 0.25, 4.5))
    m.ico((1, 0.45, 0.1), M_GLOW_FIRE, loc=(0, 0, 176), r=1.8)
    export_glb([m.done()], "megastructure.glb")


clear_scene()
MATS = make_materials()
build_megastructure()
build_peasant()
build_knight()
build_poop()
build_table()
build_barrel()
build_cart()
build_hut()
build_pine()
build_oak()
build_house(1)
build_house(2)
build_stall()
build_well()
build_pennants()

BLEND_PATH = os.path.join(BLEND_DIR, "anger_head_models.blend")
bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
print("BLEND SAVED ->", BLEND_PATH)
print("ALL MODELS DONE ->", OUT)
