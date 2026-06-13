class_name MainMenu
extends Node3D

# Главное меню: на фоне мегаструктура и крестьяне, кидающиеся какахами.

const SLOGANS := [
	"эпическая сага о мужике с членом на лбу",
	"легенда гласит: лбом можно всё",
	"тысяча лет до изобретения стыда",
	"рыцари. замки. позор.",
	"член на лбу: не баг, а фича",
	"симулятор члена на лбу в условиях феодализма",
	"официальная игра про лобовой шлепок",
	"одобрено лордом. осуждено церковью.",
	"шлёпай, прыгай, отбивай говно",
	"твой лоб: твоё оружие",
	"speedrun по средневековью лицом вперёд",
	"физика ещё никогда не была такой неприличной",
	"основано на реальных средневековых событиях",
	"так пало королевство",
	"историки это отрицают",
]

var sfx: Sfx
var cam: Camera3D
var buttons_box: VBoxContainer
var levels_panel: Control
var settings: SettingsMenu
var title_label: Label
var subtitle_label: Label
var peasants_left: Array = []
var peasants_right: Array = []
var throw_timers: Array = []
var anim_t := 0.0


func _ready() -> void:
	SettingsStore.load_settings()
	Engine.time_scale = 1.0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sfx = Sfx.new()
	add_child(sfx)
	_build_world()
	_build_ui()
	if OS.get_environment("ANGER_TEST") == "1":
		_test_flow()


func _test_flow() -> void:
	await get_tree().create_timer(2.6).timeout
	DirAccess.open("user://").make_dir_recursive("shots")
	get_viewport().get_texture().get_image().save_png("user://shots/00_main_menu.png")
	print("SHOT main_menu")
	buttons_box.visible = false
	levels_panel.visible = true
	await get_tree().create_timer(0.4).timeout
	get_viewport().get_texture().get_image().save_png("user://shots/00_levels_grid.png")
	print("SHOT levels_grid")
	Game.next_level = 0
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _build_world() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.52, 0.85)
	sky_mat.sky_horizon_color = Color(0.74, 0.83, 0.94)
	sky_mat.ground_bottom_color = Color(0.35, 0.4, 0.35)
	sky_mat.ground_horizon_color = Color(0.7, 0.78, 0.85)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.82, 0.92)
	env.fog_density = 0.002
	env.fog_sky_affect = 0.0
	env.ssao_enabled = true
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-48, 38, 0)
	add_child(sun)

	# Поле, мегаструктура, леса
	var grass := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(800, 800)
	grass.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.40, 0.52, 0.25)
	grass.material_override = gmat
	grass.position = Vector3(0, 0, -200)
	add_child(grass)

	var mega: Node3D = (load("res://assets/models/megastructure.glb") as PackedScene).instantiate()
	add_child(mega)
	mega.position = Vector3(15, 0, -150)
	_spawn_forest(Vector3(-45, 0, -80), 22, 14)
	_spawn_forest(Vector3(60, 0, -100), 25, 12)

	# Арена говнометания: две команды крестьян друг напротив друга
	for i in 3:
		peasants_left.append(_spawn_peasant(Vector3(-6.0, 0, -16 - i * 3.5), -90))
		peasants_right.append(_spawn_peasant(Vector3(6.0, 0, -17.5 - i * 3.5), 90))
		throw_timers.append(randf_range(0.3, 1.5))
		throw_timers.append(randf_range(0.3, 1.5))

	cam = Camera3D.new()
	cam.fov = 65
	add_child(cam)
	cam.position = Vector3(0, 2.6, -6)
	cam.look_at(Vector3(2, 16, -150), Vector3.UP)


func _spawn_forest(center: Vector3, spread: float, count: int) -> void:
	var pine := load("res://assets/models/pine.glb") as PackedScene
	var oak := load("res://assets/models/oak.glb") as PackedScene
	for i in count:
		var tree: Node3D = (oak if i % 3 == 0 else pine).instantiate()
		add_child(tree)
		tree.position = center + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
		tree.scale = Vector3.ONE * randf_range(1.5, 3.0)
		tree.rotation.y = randf_range(0.0, TAU)


func _spawn_peasant(pos: Vector3, rot_y_deg: float) -> Node3D:
	var holder := StaticBody3D.new()
	holder.collision_layer = 1
	holder.collision_mask = 0
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.8
	cap.radius = 0.35
	col.shape = cap
	col.position = Vector3(0, 0.9, 0)
	holder.add_child(col)

	var model := Node3D.new()
	model.rotation.y = PI  # фронт моделей смотрит в +Z
	holder.add_child(model)
	var inst: Node3D = (load("res://assets/models/peasant.glb") as PackedScene).instantiate()
	var pivots := {
		"Torso": Vector3(0, 1.14, 0), "Head": Vector3(0, 1.63, 0),
		"ArmL": Vector3(-0.33, 1.36, 0), "ArmR": Vector3(0.33, 1.36, 0),
		"LegL": Vector3(-0.13, 0.85, 0), "LegR": Vector3(0.13, 0.85, 0),
	}
	for child in inst.get_children():
		if child is MeshInstance3D and pivots.has(String(child.name)):
			var mi := child as MeshInstance3D
			var pivot := Node3D.new()
			pivot.name = String(mi.name) + "Pivot"
			pivot.position = pivots[String(mi.name)]
			model.add_child(pivot)
			mi.get_parent().remove_child(mi)
			pivot.add_child(mi)
			mi.position = Vector3.ZERO
	inst.queue_free()

	add_child(holder)
	holder.global_position = pos
	holder.rotation_degrees = Vector3(0, rot_y_deg, 0)
	return holder


func _process(delta: float) -> void:
	anim_t += delta
	# Камера легонько дышит
	if cam:
		cam.position.x = sin(anim_t * 0.15) * 0.8
	# Крестьяне машут руками и кидаются
	var all_peasants := peasants_left + peasants_right
	for i in all_peasants.size():
		var p: Node3D = all_peasants[i]
		var arm := _find_pivot(p, "ArmRPivot")
		if arm:
			arm.rotation.x = -1.2 + sin(anim_t * 3.0 + i * 1.7) * 0.5
		var arm_l := _find_pivot(p, "ArmLPivot")
		if arm_l:
			arm_l.rotation.x = sin(anim_t * 2.0 + i) * 0.3
		throw_timers[i] -= delta
		if throw_timers[i] <= 0.0:
			throw_timers[i] = randf_range(1.0, 2.6)
			_throw(p, i < peasants_left.size())


func _find_pivot(holder: Node3D, pivot_name: String) -> Node3D:
	for child in holder.get_children():
		if child is Node3D:
			var found := child.get_node_or_null(pivot_name)
			if found:
				return found as Node3D
	return null


func _throw(from: Node3D, from_left: bool) -> void:
	var targets := peasants_right if from_left else peasants_left
	var target: Node3D = targets.pick_random()
	var aim := target.global_position + Vector3(0, 1.2, 0)
	var dir := (aim - (from.global_position + Vector3(0, 1.5, 0))).normalized()
	# Спавним снаружи коллизии метателя, иначе какаха умирает мгновенно
	var muzzle := from.global_position + Vector3(0, 1.5, 0) + dir * 0.9
	var proj := Projectile.new()
	proj.vel = dir * 8.0
	add_child(proj)
	proj.global_position = muzzle
	sfx.play("pop", 0.6, -10.0)


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var title := Label.new()
	title_label = title
	title.text = "ANGER HEAD"
	title.add_theme_font_size_override("font_size", 110)
	title.add_theme_color_override("font_color", Color(1.0, 0.4, 0.6))
	title.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.05))
	title.add_theme_constant_override("outline_size", 18)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 40
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.add_child(title)

	var subtitle := Label.new()
	subtitle_label = subtitle
	subtitle.text = SLOGANS.pick_random()
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	subtitle.add_theme_constant_override("outline_size", 8)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	subtitle.offset_top = 170
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.add_child(subtitle)

	buttons_box = VBoxContainer.new()
	buttons_box.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons_box.add_theme_constant_override("separation", 18)
	buttons_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	buttons_box.offset_top = 60
	buttons_box.offset_bottom = 60
	buttons_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	buttons_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	canvas.add_child(buttons_box)

	_menu_button(buttons_box, "НАЧАТЬ", func() -> void:
		buttons_box.visible = false
		title_label.visible = false
		subtitle_label.visible = false
		levels_panel.visible = true)
	_menu_button(buttons_box, "НАСТРОЙКИ", func() -> void:
		settings.visible = true)
	_menu_button(buttons_box, "ВЫХОД", func() -> void:
		get_tree().quit())

	_build_levels_panel(canvas)

	settings = SettingsMenu.new()
	settings.visible = false
	canvas.add_child(settings)


func _menu_button(parent: Control, text: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 40)
	b.custom_minimum_size = Vector2(320, 64)
	b.pressed.connect(on_press)
	parent.add_child(b)


func _build_levels_panel(canvas: CanvasLayer) -> void:
	levels_panel = Control.new()
	levels_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	levels_panel.visible = false
	canvas.add_child(levels_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.04, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	levels_panel.add_child(dim)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 24)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	levels_panel.add_child(vbox)

	var header := Label.new()
	header.text = "ВЫБОР УРОВНЯ"
	header.add_theme_font_size_override("font_size", 48)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(header)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	vbox.add_child(grid)

	for i in Levels.TOTAL_CARDS:
		grid.add_child(_level_card(i))

	var back := Button.new()
	back.text = "НАЗАД"
	back.add_theme_font_size_override("font_size", 28)
	back.pressed.connect(func() -> void:
		levels_panel.visible = false
		buttons_box.visible = true
		title_label.visible = true
		subtitle_label.visible = true)
	vbox.add_child(back)


func _level_card(i: int) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(300, 250)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 10
	v.offset_bottom = -10
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var exists := i < Levels.count()
	var is_unlocked := exists and Levels.unlocked(i)

	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(280, 150)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if exists and ResourceLoader.exists(Levels.DEFS[i]["preview"]):
		pic.texture = load(Levels.DEFS[i]["preview"])
	if not is_unlocked:
		pic.modulate = Color(0.3, 0.3, 0.3)
	v.add_child(pic)

	var name_l := Label.new()
	name_l.add_theme_font_size_override("font_size", 24)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)

	var result_l := Label.new()
	result_l.add_theme_font_size_override("font_size", 17)
	result_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(result_l)

	if not exists:
		name_l.text = "СКОРО"
		name_l.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		result_l.text = "…"
		card.disabled = true
	elif not is_unlocked:
		name_l.text = "%d. %s" % [i + 1, Levels.DEFS[i]["name"]]
		name_l.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		result_l.text = "ЗАКРЫТО: пройди предыдущий"
		card.disabled = true
	else:
		name_l.text = "%d. %s" % [i + 1, Levels.DEFS[i]["name"]]
		var best := Levels.get_best(i)
		if best >= 0.0:
			result_l.text = "ЛУЧШЕЕ: %.2f с   [%s]" % [best, Levels.medal_for(i, best)]
			result_l.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
		else:
			result_l.text = "НЕ ПРОЙДЕН"
			result_l.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		card.pressed.connect(func() -> void:
			Game.next_level = i
			get_tree().change_scene_to_file("res://scenes/main.tscn"))
	return card
