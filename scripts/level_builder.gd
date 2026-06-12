class_name LevelBuilder
extends Object

# Уровень: улица (z +8..-62), здание с комнатами (-62..-88), переулок (-88..-102),
# двор с ямой и ящиками (-102..-130), скалодром (-130..-138), крыши с разрывами,
# батутами и движущейся платформой (-138..-176), башня с финишем (-176..-186).


static func build(root: Node3D) -> void:
	_environment(root)
	_street(root)
	_building_interior(root)
	_alley_and_finish(root)
	_props_and_enemies(root)


static func _environment(root: Node3D) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.26, 0.21, 0.20)
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.08, 0.07)
	env.fog_density = 0.0045  # пожиже, чтобы видеть мегаструктуру
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.1
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	root.add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.5, 0.6, 1.0)
	moon.light_energy = 0.25
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50, 35, 0)
	root.add_child(moon)

	# МЕГАСТРУКТУРА: исполинский замок-улей нависает над посадом
	var mega: Node3D = (load("res://assets/models/megastructure.glb") as PackedScene).instantiate()
	root.add_child(mega)
	mega.position = Vector3(0, 0, -300)
	var mega2: Node3D = (load("res://assets/models/megastructure.glb") as PackedScene).instantiate()
	root.add_child(mega2)
	mega2.position = Vector3(140, 0, -180)
	mega2.scale = Vector3.ONE * 0.45
	mega2.rotation.y = 1.2
	var mega3: Node3D = (load("res://assets/models/megastructure.glb") as PackedScene).instantiate()
	root.add_child(mega3)
	mega3.position = Vector3(-160, 0, -120)
	mega3.scale = Vector3.ONE * 0.3
	mega3.rotation.y = -0.7

	# ЛЕСА: роща за спавном, опушки за домами, исполинский лес на горизонте
	_forest(root, Vector3(0, 0, 30), 9, 12, 0.8, 1.5)
	_forest(root, Vector3(-23, 0, -28), 7, 10, 1.3, 2.0)
	_forest(root, Vector3(24, 0, -48), 7, 10, 1.3, 2.0)
	_forest(root, Vector3(-80, 0, -150), 40, 18, 3.5, 6.0)
	_forest(root, Vector3(90, 0, -230), 50, 18, 4.0, 6.5)
	_forest(root, Vector3(-50, 0, -255), 30, 12, 4.0, 6.0)


static func _forest(root: Node3D, center: Vector3, spread: float, count: int,
		scale_min: float, scale_max: float) -> void:
	var pine := load("res://assets/models/pine.glb") as PackedScene
	var oak := load("res://assets/models/oak.glb") as PackedScene
	for i in count:
		var tree: Node3D = (oak if i % 3 == 0 else pine).instantiate()
		root.add_child(tree)
		tree.position = center + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
		tree.scale = Vector3.ONE * randf_range(scale_min, scale_max)
		tree.rotation.y = randf_range(0.0, TAU)


static func box(root: Node3D, pos: Vector3, size: Vector3, color: Color, emissive := false) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	sb.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.6
	mi.material_override = mat
	sb.add_child(mi)
	root.add_child(sb)
	return sb


static func neon(root: Node3D, pos: Vector3, rot_y_deg: float, text: String, color: Color, scale_mult := 1.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0, rot_y_deg, 0)
	root.add_child(holder)

	# Деревянная доска-вывеска, подсвеченная фонарём
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(text.length() * 0.42 + 0.6, 1.1) * scale_mult
	quad.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.26, 0.17, 0.09)
	mat.roughness = 0.9
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.15
	quad.material_override = mat
	holder.add_child(quad)

	var label := Label3D.new()
	label.text = text
	label.font_size = int(120 * scale_mult)
	label.pixel_size = 0.005
	label.modulate = color
	label.outline_size = 16
	label.outline_modulate = color.darkened(0.6)
	label.position = Vector3(0, 0, 0.03)
	holder.add_child(label)

	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 7.0
	light.light_energy = 1.6
	light.position = Vector3(0, 0, 0.6)
	holder.add_child(light)


static func _omni(root: Node3D, pos: Vector3, color: Color, range_m := 16.0, energy := 2.5) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.omni_range = range_m
	l.light_energy = energy
	root.add_child(l)


static func _street(root: Node3D) -> void:
	var asphalt := Color(0.12, 0.12, 0.16)
	var pavement := Color(0.2, 0.19, 0.24)
	box(root, Vector3(0, -0.5, -43.5), Vector3(46, 1, 125), asphalt)
	box(root, Vector3(-6.9, 0.075, -27), Vector3(2.4, 0.15, 72), pavement)
	box(root, Vector3(6.9, 0.075, -27), Vector3(2.4, 0.15, 72), pavement)
	# Разметка
	for i in 9:
		box(root, Vector3(0, 0.011, -4.0 - i * 6.5), Vector3(0.25, 0.02, 2.6), Color(0.85, 0.8, 0.3))

	# Фасады: кирпич и камень, слева повыше, справа лесенкой (пого-маршрут)
	var left_h := [8.0, 10.0, 7.0, 9.0, 11.0, 8.0]
	var right_h := [5.0, 6.0, 7.0, 8.0, 9.0, 10.0]
	for i in 6:
		var z := 0.0 - 5.5 - i * 11.0
		var lc := Color(0.40 + 0.05 * (i % 3), 0.21, 0.14) if i % 2 == 0 else Color(0.36, 0.33, 0.30)
		var rc := Color(0.34, 0.31, 0.29) if i % 2 == 0 else Color(0.42, 0.22, 0.15)
		box(root, Vector3(-10.2, left_h[i] / 2.0, z), Vector3(6.4, left_h[i], 11.0), lc)
		box(root, Vector3(10.2, right_h[i] / 2.0, z), Vector3(6.4, right_h[i], 11.0), rc)
		# Зубцы-мерлоны по кромке крыш
		for k in 4:
			box(root, Vector3(-6.85, left_h[i] + 0.45, z - 3.9 + k * 2.6), Vector3(0.5, 0.9, 1.0),
				Color(0.28, 0.26, 0.25))
			box(root, Vector3(6.85, right_h[i] + 0.45, z - 3.9 + k * 2.6), Vector3(0.5, 0.9, 1.0),
				Color(0.28, 0.26, 0.25))

	# Тёплые окна на фасадах (свечи и горны)
	for i in 5:
		box(root, Vector3(-6.95, 3.0 + (i % 3), -9.0 - i * 10.0), Vector3(0.1, 0.7, 2.2),
			Color(1.0, 0.78, 0.35) if i % 2 == 0 else Color(1.0, 0.55, 0.15), true)
		box(root, Vector3(6.95, 2.5 + (i % 2), -13.0 - i * 9.0), Vector3(0.1, 0.7, 2.2),
			Color(1.0, 0.7, 0.3) if i % 2 == 0 else Color(1.0, 0.45, 0.1), true)

	# Вывески посада (тёплый фонарный свет)
	neon(root, Vector3(-6.9, 4.2, -16), 90, "СЕНОВАЛ У АШОТА", Color(1.0, 0.75, 0.4))
	neon(root, Vector3(6.9, 5.0, -26), -90, "БАНЯ 18+", Color(1.0, 0.6, 0.25))
	neon(root, Vector3(-6.9, 3.6, -38), 90, "КУЗНЕЦ-24", Color(1.0, 0.5, 0.12))
	neon(root, Vector3(6.9, 4.4, -48), -90, "ЛОМБАРД ЛОРДА", Color(1.0, 0.8, 0.35))
	neon(root, Vector3(0, 3.6, -61.55), 0, "▼ В ЗАМОК ▼", Color(1.0, 0.45, 0.2))

	# Избы вдоль улицы (утоплены в фасады, торчит крыльцо)
	_hut(root, Vector3(-7.6, 0, -9), -90)
	_hut(root, Vector3(7.6, 0, -21), 90)
	_hut(root, Vector3(-7.6, 0, -33), -90)
	_hut(root, Vector3(7.6, 0, -47), 90)

	# Факельный свет вдоль улицы
	_omni(root, Vector3(0, 6, -14), Color(1.0, 0.65, 0.3))
	_omni(root, Vector3(0, 6, -30), Color(1.0, 0.55, 0.22))
	_omni(root, Vector3(0, 6, -48), Color(1.0, 0.7, 0.35))

	# Стена в начале, чтобы не убежать назад
	box(root, Vector3(0, 4, 9), Vector3(20, 8, 1), Color(0.1, 0.09, 0.16))


static func _doorway_wall(root: Node3D, z: float, width: float, height: float, color: Color) -> void:
	var gap := 1.3
	var seg_w := (width - gap) / 2.0
	var off := gap / 2.0 + seg_w / 2.0
	box(root, Vector3(-off, height / 2.0, z), Vector3(seg_w, height, 0.6), color)
	box(root, Vector3(off, height / 2.0, z), Vector3(seg_w, height, 0.6), color)
	var lintel_h := height - 2.3
	if lintel_h > 0.05:
		box(root, Vector3(0, 2.3 + lintel_h / 2.0, z), Vector3(gap + 0.2, lintel_h, 0.6), color)


static func _building_interior(root: Node3D) -> void:
	var wall := Color(0.16, 0.12, 0.2)
	# Передняя стена с дверным проёмом
	_doorway_wall(root, -62, 14.6, 8.0, Color(0.12, 0.1, 0.2))
	root.add_child(Door.create(Vector3(0, 1.12, -62), 0.0, Color(0.55, 0.3, 0.2)))

	# Боковые стены и потолок (крыша сверху проходимая)
	box(root, Vector3(-7.3, 2.2, -75), Vector3(0.6, 4.4, 26.6), wall)
	box(root, Vector3(7.3, 2.2, -75), Vector3(0.6, 4.4, 26.6), wall)
	box(root, Vector3(0, 4.4, -75), Vector3(15.2, 0.4, 26.6), Color(0.14, 0.12, 0.19))

	# Перегородка между комнатами + вторая дверь
	_doorway_wall(root, -75, 14.0, 4.2, wall)
	root.add_child(Door.create(Vector3(0, 1.12, -75), 0.0, Color(0.25, 0.45, 0.5)))

	# Задняя стена с выходом в переулок (без двери)
	_doorway_wall(root, -88, 14.0, 4.2, wall)

	# Интерьерный свет
	_omni(root, Vector3(0, 3.4, -68), Color(1.0, 0.7, 0.4), 12.0, 2.0)
	_omni(root, Vector3(0, 3.4, -82), Color(1.0, 0.4, 0.4), 12.0, 2.0)
	neon(root, Vector3(-6.9, 2.6, -70), 90, "НЕ ГАДИТЬ", Color(1.0, 0.7, 0.3), 0.6)
	neon(root, Vector3(6.9, 2.6, -80), -90, "ВЫХОД ТАМ", Color(1.0, 0.9, 0.3), 0.6)


static func _alley_and_finish(root: Node3D) -> void:
	var wall := Color(0.1, 0.1, 0.17)
	# Переулок (z -88..-102)
	box(root, Vector3(-2.3, 3, -95), Vector3(0.6, 6, 14.4), wall)
	box(root, Vector3(2.3, 3, -95), Vector3(0.6, 6, 14.4), wall)
	box(root, Vector3(-1.5, 0.5, -91), Vector3(0.9, 1.0, 0.9), Color(0.2, 0.35, 0.2))
	box(root, Vector3(1.6, 0.5, -93), Vector3(0.9, 1.0, 0.9), Color(0.35, 0.2, 0.2))
	_omni(root, Vector3(0, 5, -96), Color(1.0, 0.6, 0.25), 14.0, 2.5)
	neon(root, Vector3(0, 4.2, -101.6), 0, "РЫЦАРСКИЙ ПАРКУР", Color(1.0, 0.75, 0.35))

	# Стены всей паркур-зоны
	box(root, Vector3(-7.3, 7, -145), Vector3(0.6, 14, 86), wall)
	box(root, Vector3(7.3, 7, -145), Vector3(0.6, 14, 86), wall)
	box(root, Vector3(-4.8, 3, -102), Vector3(5.2, 6, 0.6), wall)
	box(root, Vector3(4.8, 3, -102), Vector3(5.2, 6, 0.6), wall)

	# ДВОР С ЯМОЙ ПОЗОРА (z -102..-130)
	box(root, Vector3(0, -0.5, -104), Vector3(14.6, 1, 4.4), Color(0.14, 0.13, 0.18))
	box(root, Vector3(0, -8.5, -116), Vector3(14.6, 1, 20.6), Color(0.05, 0.05, 0.09))
	box(root, Vector3(0, -0.5, -128), Vector3(14.6, 1, 4.4), Color(0.14, 0.13, 0.18))
	box(root, Vector3(-7.3, -4, -116), Vector3(0.6, 8, 20.6), wall)
	box(root, Vector3(7.3, -4, -116), Vector3(0.6, 8, 20.6), wall)
	box(root, Vector3(0, -4, -106), Vector3(14.6, 8, 0.6), wall)
	box(root, Vector3(0, -4, -126), Vector3(14.6, 8, 0.6), wall)

	var kill := Area3D.new()
	kill.collision_layer = 0
	kill.collision_mask = 2
	var kcol := CollisionShape3D.new()
	var kshape := BoxShape3D.new()
	kshape.size = Vector3(14, 2.5, 19)
	kcol.shape = kshape
	kill.add_child(kcol)
	root.add_child(kill)
	kill.global_position = Vector3(0, -6.2, -116)
	kill.body_entered.connect(func(body: Node) -> void:
		if body is Player:
			Game.I.pit_fall()
	)

	# Столбы-ящики через яму
	var crate_data := [
		[-2.5, 0.8, -108.5], [1.5, 1.3, -111.5], [-1.0, 0.9, -114.5],
		[2.5, 1.6, -118.0], [-2.0, 1.1, -121.0], [1.0, 1.8, -124.0],
	]
	for i in crate_data.size():
		var cd: Array = crate_data[i]
		var top: float = cd[1]
		var c := Color(0.5, 0.35, 0.15) if i % 2 == 0 else Color(0.3, 0.4, 0.5)
		box(root, Vector3(cd[0], (top - 8.0) / 2.0, cd[2]), Vector3(1.8, top + 8.0, 1.8), c)

	_hook_cube(root, Vector3(0, 6, -116))
	neon(root, Vector3(-6.9, 3.5, -112), 90, "ВЫГРЕБНАЯ ЯМА", Color(1.0, 0.3, 0.3))
	neon(root, Vector3(6.9, 5.0, -118), -90, "E: КРЮК", Color(1.0, 0.7, 0.3), 0.8)
	_omni(root, Vector3(0, 4, -116), Color(1.0, 0.55, 0.2))

	# СКАЛОДРОМ (z -130..-138)
	var ledge_color := Color(0.35, 0.25, 0.55)
	var ledges := [
		[-3.5, 1.1, -132.5], [0.5, 2.2, -135.0], [3.5, 3.3, -132.5],
		[0.0, 4.4, -135.5], [-3.0, 5.5, -137.2],
	]
	for l in ledges:
		box(root, Vector3(l[0], l[1] - 0.25, l[2]), Vector3(2.8, 0.5, 2.8), ledge_color)
	box(root, Vector3(0, 3, -138.7), Vector3(14.6, 6, 0.6), wall)
	_hook_cube(root, Vector3(0, 9.5, -137.5))
	neon(root, Vector3(-6.9, 6.0, -134), 90, "ВВЕРХ", Color(1.0, 0.8, 0.4))
	_omni(root, Vector3(0, 8, -134), Color(1.0, 0.65, 0.3))

	# КРЫШИ (y 6, z -138.8..-176)
	box(root, Vector3(0, -0.5, -159), Vector3(14.6, 1, 58), Color(0.1, 0.1, 0.14))
	box(root, Vector3(0, 5.7, -143.5), Vector3(14.6, 0.6, 9.4), Color(0.16, 0.14, 0.22))
	box(root, Vector3(0, 5.7, -156), Vector3(14.6, 0.6, 8), Color(0.15, 0.15, 0.21))
	box(root, Vector3(0, 5.7, -171), Vector3(14.6, 0.6, 10), Color(0.16, 0.14, 0.22))
	_bounce_pad(root, Vector3(0, 0, -150))
	_bounce_pad(root, Vector3(0, 0, -163))
	_moving_platform(root, Vector3(0, 5.95, -161.8), Vector3(0, 5.95, -164.2))
	_hook_cube(root, Vector3(0, 10, -152.5))
	_hook_cube(root, Vector3(0, 10, -166.5))
	neon(root, Vector3(6.9, 8.5, -155), -90, "НЕ СМОТРИ ВНИЗ", Color(1.0, 0.8, 0.2))
	_omni(root, Vector3(0, 9, -145), Color(1.0, 0.7, 0.35))
	_omni(root, Vector3(0, 9, -158), Color(1.0, 0.55, 0.25))
	_omni(root, Vector3(0, 9, -171), Color(1.0, 0.6, 0.2))

	root.add_child(Enemy.create(Vector3(3, 6.1, -145), Enemy.Type.SHOOTER))
	root.add_child(Enemy.create(Vector3(-3, 6.1, -157), Enemy.Type.SHOOTER))
	root.add_child(Enemy.create(Vector3(2, 6.1, -170), Enemy.Type.SHOOTER))
	root.add_child(Enemy.create(Vector3(-2, 6.1, -173), Enemy.Type.RUNNER))

	# БАШНЯ С ФИНИШЕМ (z -176..-186)
	box(root, Vector3(0, 4.9, -181), Vector3(8, 9.8, 8), Color(0.12, 0.1, 0.2))
	box(root, Vector3(5.7, 7.15, -177), Vector3(2.6, 0.5, 2.6), ledge_color)
	box(root, Vector3(5.7, 8.55, -181.5), Vector3(2.6, 0.5, 2.6), ledge_color)
	_hook_cube(root, Vector3(0, 13.5, -181))
	box(root, Vector3(0, 9.9, -181), Vector3(4, 0.2, 4), Color(1.0, 0.85, 0.3), true)
	neon(root, Vector3(0, 12.8, -184.7), 0, "ТРОН", Color(1.0, 0.85, 0.35), 1.4)
	box(root, Vector3(0, 8, -188.3), Vector3(16, 16, 0.8), wall)
	_omni(root, Vector3(0, 13, -181), Color(1.0, 0.75, 0.3))

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.4, 2.6, 4.4)
	col.shape = shape
	area.add_child(col)
	root.add_child(area)
	area.global_position = Vector3(0, 11.2, -181)
	area.body_entered.connect(func(body: Node) -> void:
		if body is Player:
			Game.I.finish_reached()
	)


static func _hook_cube(root: Node3D, pos: Vector3) -> void:
	# Латунный фонарь-мишень для крюка
	box(root, pos, Vector3(0.85, 0.85, 0.85), Color(1.0, 0.7, 0.25), true)
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.7, 0.3)
	l.omni_range = 5.0
	l.light_energy = 1.2
	root.add_child(l)


static func _bounce_pad(root: Node3D, pos: Vector3, power := 14.5) -> void:
	# Стог сена: пружинит
	box(root, pos + Vector3(0, 0.35, 0), Vector3(3.2, 0.7, 3.2), Color(0.78, 0.66, 0.28))
	box(root, pos + Vector3(0, 0.85, 0), Vector3(2.2, 0.5, 2.2), Color(0.85, 0.72, 0.32))
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.2, 1.2, 3.2)
	col.shape = shape
	area.add_child(col)
	root.add_child(area)
	area.global_position = pos + Vector3(0, 0.9, 0)
	area.body_entered.connect(func(body: Node) -> void:
		if body is Player:
			(body as Player).velocity.y = power
			Game.I.sfx.play("boing", 0.8)
			Game.I.ui.popup("СТОГ!", Color(0.9, 0.8, 0.3))
	)


static func _moving_platform(root: Node3D, a: Vector3, b: Vector3, period := 2.4) -> void:
	var p := AnimatableBody3D.new()
	p.sync_to_physics = true
	p.collision_layer = 1
	p.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3, 0.5, 3)
	col.shape = shape
	p.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3, 0.5, 3)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.30, 0.15)
	mat.roughness = 0.85
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.3)
	mat.emission_energy_multiplier = 0.25
	mi.material_override = mat
	p.add_child(mi)
	root.add_child(p)
	p.position = a
	var tw := root.create_tween().set_loops()
	tw.tween_property(p, "position", b, period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(p, "position", a, period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func _cart(root: Node3D, pos: Vector3, rot_y_deg: float) -> void:
	var cart := KillerProp.new()
	cart.kill_label = "ТЕЛЕГОЙ"
	cart.position = pos
	cart.rotation_degrees = Vector3(0, rot_y_deg, 0)
	cart.mass = 35.0
	cart.collision_layer = 16
	cart.collision_mask = 1 | 2 | 8 | 16

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.3, 1.0, 2.3)
	col.shape = shape
	col.position = Vector3(0, 0.5, 0)
	cart.add_child(col)

	var model: Node3D = (load("res://assets/models/cart.glb") as PackedScene).instantiate()
	cart.add_child(model)
	root.add_child(cart)


static func _barrel(root: Node3D, pos: Vector3) -> void:
	var barrel := KillerProp.new()
	barrel.kill_label = "БОЧКОЙ"
	barrel.position = pos
	barrel.rotation_degrees = Vector3(0, randf_range(0, 360), 0)
	barrel.mass = 10.0
	barrel.collision_layer = 16
	barrel.collision_mask = 1 | 2 | 8 | 16

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.36
	shape.height = 0.88
	col.shape = shape
	col.position = Vector3(0, 0.44, 0)
	barrel.add_child(col)

	var model: Node3D = (load("res://assets/models/barrel.glb") as PackedScene).instantiate()
	barrel.add_child(model)
	root.add_child(barrel)


static func _hut(root: Node3D, pos: Vector3, rot_y_deg: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = Vector3(0, rot_y_deg, 0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.6, 2.4, 3.4)
	col.shape = shape
	col.position = Vector3(0, 1.2, 0)
	body.add_child(col)
	var model: Node3D = (load("res://assets/models/hut.glb") as PackedScene).instantiate()
	body.add_child(model)
	root.add_child(body)


static func _props_and_enemies(root: Node3D) -> void:
	_cart(root, Vector3(-3.4, 0.2, -16), 8)
	_cart(root, Vector3(3.6, 0.2, -34), 175)

	# Столы трактира у сеновала + интерьер замка
	root.add_child(Table.create(Vector3(-5.0, 0.2, -13.5), 15, Color(0.75, 0.2, 0.25)))
	root.add_child(Table.create(Vector3(-4.7, 0.2, -18.5), -20, Color(0.75, 0.2, 0.25)))
	root.add_child(Table.create(Vector3(2.0, 0.1, -68.0), 30, Color(0.25, 0.5, 0.55)))
	root.add_child(Table.create(Vector3(-2.0, 0.1, -78.0), 0, Color(0.25, 0.5, 0.55)))
	root.add_child(Table.create(Vector3(2.5, 0.1, -83.0), 45, Color(0.25, 0.5, 0.55)))

	# Бочки (метательные)
	_barrel(root, Vector3(5.6, 0, -12))
	_barrel(root, Vector3(-5.5, 0, -26))
	_barrel(root, Vector3(4.4, 0, -58))
	_barrel(root, Vector3(3.2, 0, -65.5))
	_barrel(root, Vector3(-4.0, 0, -84))
	_barrel(root, Vector3(1.8, 0, -104))

	# Улица
	root.add_child(Enemy.create(Vector3(-2, 0.1, -24), Enemy.Type.RUNNER))
	root.add_child(Enemy.create(Vector3(2.5, 0.1, -44), Enemy.Type.RUNNER))
	root.add_child(Enemy.create(Vector3(0, 0.1, -56), Enemy.Type.SHOOTER))
	# Комната 1
	root.add_child(Enemy.create(Vector3(-3, 0.1, -70), Enemy.Type.SHOOTER))
	root.add_child(Enemy.create(Vector3(3, 0.1, -72), Enemy.Type.RUNNER))
	# Комната 2
	root.add_child(Enemy.create(Vector3(-3.5, 0.1, -80), Enemy.Type.SHOOTER))
	root.add_child(Enemy.create(Vector3(3.5, 0.1, -84), Enemy.Type.SHOOTER))
	root.add_child(Enemy.create(Vector3(0, 0.1, -86), Enemy.Type.RUNNER))
