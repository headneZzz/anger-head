class_name Game
extends Node3D

static var I: Game
static var next_level := 0

const CHECKPOINTS: Array[Vector3] = [
	Vector3(0, 1.3, 5),      # спавн
	Vector3(0, 1.3, -92),    # переулок
	Vector3(0, 1.3, -104),   # двор перед ямой
	Vector3(0, 7.5, -141),   # начало крыш
]

var level_index := 0
var level_def: Dictionary

var time_elapsed := 0.0
var started := false
var easy_mode := false
var lives := 1
var finished := false
var dead := false
var kills := 0
var total_enemies := 0
var paused_menu := false

var player: Player
var ui: UI
var sfx: Sfx
var test_invuln := false

var fisheye_mat: ShaderMaterial
var fisheye_current := 0.12
var fisheye_target := 0.12
var fisheye_punch_amount := 0.0

var pause_layer: PauseMenu


func _ready() -> void:
	I = self
	Engine.time_scale = 1.0
	get_tree().paused = false
	SettingsStore.load_settings()
	level_index = next_level
	level_def = Levels.DEFS[level_index]
	sfx = Sfx.new()
	add_child(sfx)
	LevelBuilder.build(self)
	_build_finish()
	player = Player.new()
	player.position = level_def["spawn"]
	add_child(player)

	# Динамический fish eye: слой 1, под UI (слой 2)
	var fisheye_layer := CanvasLayer.new()
	fisheye_layer.layer = 1
	add_child(fisheye_layer)
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fisheye_mat = ShaderMaterial.new()
	fisheye_mat.shader = load("res://shaders/fisheye.gdshader")
	rect.material = fisheye_mat
	fisheye_layer.add_child(rect)

	ui = UI.new()
	ui.layer = 2
	add_child(ui)
	ui.show_mode_select()
	if "--screenshot-test" in OS.get_cmdline_user_args() or OS.get_environment("ANGER_TEST") == "1":
		test_invuln = true
		add_child(DebugDriver.new())


func _build_finish() -> void:
	var pad: Vector3 = level_def["pad"]
	if pad != Vector3.INF:
		LevelBuilder.box(self, pad, Vector3(3.8, 0.16, 3.8), Color(1.0, 0.85, 0.3), true)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = level_def["finish_size"]
	col.shape = shape
	area.add_child(col)
	add_child(area)
	area.global_position = level_def["finish_pos"]
	area.body_entered.connect(func(body: Node) -> void:
		if body is Player:
			finish_reached()
	)


func choose_mode(easy: bool) -> void:
	if started:
		return
	easy_mode = easy
	lives = 3 if easy else 1
	started = true
	ui.hide_mode_select()
	ui.update_hearts(lives, easy_mode)
	sfx.play("pop", 1.2)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if started and not finished and not dead:
		time_elapsed += delta
		ui.set_time(time_elapsed)
	fisheye_punch_amount = maxf(fisheye_punch_amount - delta * 1.2, 0.0)
	var goal := clampf((fisheye_target + fisheye_punch_amount) * SettingsStore.fisheye, 0.0, 0.9)
	fisheye_current = lerpf(fisheye_current, goal, 1.0 - exp(-7.0 * delta))
	fisheye_mat.set_shader_parameter("strength", fisheye_current)


func fisheye_punch(amount: float) -> void:
	fisheye_punch_amount = minf(fisheye_punch_amount + amount, 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
		return
	if paused_menu:
		return
	if not started:
		if event.is_action_pressed("mode_1"):
			choose_mode(false)
		elif event.is_action_pressed("mode_2"):
			choose_mode(true)
		return
	if event.is_action_pressed("restart"):
		restart()
	elif event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ===== Пауза =====

func _toggle_pause() -> void:
	if finished:
		return
	if paused_menu:
		_resume()
		return
	paused_menu = true
	if pause_layer == null:
		pause_layer = PauseMenu.new()
		pause_layer.resumed.connect(_resume)
		pause_layer.menu_requested.connect(to_menu)
		add_child(pause_layer)
	pause_layer.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _resume() -> void:
	paused_menu = false
	if pause_layer:
		pause_layer.visible = false
	get_tree().paused = false
	if started and not finished and not dead:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ===== Переходы =====

func restart() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()


func continue_next() -> void:
	next_level = level_index + 1
	restart()


func to_menu() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


# ===== Геймплейные события =====

func hitstop(duration := 0.07, time_scale := 0.05) -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func register_enemy() -> void:
	total_enemies += 1


func enemy_killed() -> void:
	kills += 1
	ui.set_kills(kills, total_enemies)


func player_hit(reason: String, respawn := false, source := Vector3.INF) -> void:
	if dead or finished or player.invuln > 0.0:
		return
	if easy_mode and lives > 1:
		lives -= 1
		player.invuln = 1.5
		ui.update_hearts(lives, easy_mode)
		ui.popup("ОЙ! ЖИЗНЕЙ: %d" % lives, Color(1.0, 0.25, 0.3))
		ui.self_slap_flash()
		sfx.play("slap", 0.7, 2.0)
		player.fx.add_trauma(0.6)
		if source != Vector3.INF:
			var away := (player.global_position - source)
			away.y = 0.0
			player.velocity = away.normalized() * 9.0 + Vector3.UP * 5.0
		if respawn:
			_respawn_player()
		return
	player_died(reason)


func pit_fall() -> void:
	player_hit("УТОНУЛ В ВЫГРЕБНОЙ ЯМЕ", true)


func _respawn_player() -> void:
	# Последний пройденный чекпоинт: самый дальний (мин. z) из тех, что позади игрока
	var best := CHECKPOINTS[0]
	for c in CHECKPOINTS:
		if c.z >= player.global_position.z - 0.5 and c.z < best.z:
			best = c
	# Не телепортируем раньше спавна уровня
	var spawn: Vector3 = level_def["spawn"]
	if best.z > spawn.z:
		best = spawn
	player.global_position = best
	player.velocity = Vector3.ZERO


func player_died(reason: String) -> void:
	if dead or finished:
		return
	if test_invuln:
		print("TEST: player would die: ", reason)
		return
	dead = true
	sfx.play("trombone", 1.0, -3.0, 0.0)
	ui.show_death(reason)
	player.on_death()
	await get_tree().create_timer(1.7, true, false, true).timeout
	restart()


func finish_reached() -> void:
	if finished or dead or not started:
		return
	finished = true
	sfx.play("win")
	var best := Levels.save_best(level_index, time_elapsed)
	var has_next := level_index + 1 < Levels.count()
	ui.show_win(time_elapsed, Levels.medal_for(level_index, time_elapsed), best,
		kills, total_enemies, has_next)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
