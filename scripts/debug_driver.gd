class_name DebugDriver
extends Node

# Автопрогон для визуальной проверки без фокуса окна:
# godot --path . -- --screenshot-test
# Скриншоты падают в user://shots/

var step := 0
var t := 0.0
var shots_taken := 0
var test_proj: Projectile


func _ready() -> void:
	DirAccess.open("user://").make_dir_recursive("shots")


func _shot(tag: String) -> void:
	var img := get_viewport().get_texture().get_image()
	shots_taken += 1
	img.save_png("user://shots/%02d_%s.png" % [shots_taken, tag])
	var p := Game.I.player
	var info := ""
	for i in p.appendage.pts.size():
		var local := p.cam.to_local(p.appendage.pts[i])
		info += " s%d=(%.2f,%.2f,%.2f)" % [i, local.x, local.y, local.z]
	print("SHOT %s:%s" % [tag, info])


func _process(delta: float) -> void:
	t += delta
	var p := Game.I.player
	if p == null:
		return
	if not Game.I.started:
		if t > 0.25 and shots_taken == 0:
			_shot("menu")
		if t > 0.5:
			Game.I.choose_mode(false)
		return
	match step:
		0:
			if t > 0.8:
				_shot("spawn")
				Input.action_press("move_forward")
				step = 1
		1:
			if t > 2.6:
				_shot("running")
				step = 2
		2:
			if t > 3.2:
				Input.action_release("move_forward")
				p.head.rotation.x = -1.2  # смотрим под ноги
				Input.action_press("pogo")
				step = 3
		3:
			Input.action_release("pogo")
			if t > 3.45:
				_shot("pogo_air")
				step = 4
		4:
			if t > 4.6:
				_shot("pogo_apex")
				p.head.rotation.x = 0.0
				step = 5
		5:
			if t > 5.5:
				# Телепорт к двери здания
				p.global_position = Vector3(0, 1.2, -59.9)
				p.rotation.y = 0.0
				p.head.rotation.x = 0.0
				p.velocity = Vector3.ZERO
				step = 6
		6:
			if t > 6.5:
				_shot("door_before")
				Input.action_press("attack")
				step = 7
		7:
			Input.action_release("attack")
			if t > 7.3:
				_shot("door_after")
				step = 8
		8:
			if t > 7.9:
				# Телепорт к врагам в комнате 1, целимся в стрелка
				p.global_position = Vector3(-1, 1.2, -68)
				p.velocity = Vector3.ZERO
				p.look_at(Vector3(-3, 1.2, -70), Vector3.UP)
				p.head.rotation.x = 0.0
				step = 9
		9:
			if t > 8.7:
				_shot("room1")
				Input.action_press("attack")
				step = 10
		10:
			Input.action_release("attack")
			if t > 9.5:
				_shot("after_attack")
				step = 11
		11:
			if t > 10.2:
				# Резкий разворот: проверка инерции члена
				p.rotation.y += PI
				step = 12
		12:
			if t > 10.6:
				_shot("turn_swing")
				step = 13
		13:
			if t > 11.2:
				# Торнадо в комнате 2
				p.global_position = Vector3(0, 1.2, -80)
				p.rotation.y = 0.0
				p.head.rotation.x = 0.0
				p.velocity = Vector3.ZERO
				Input.action_press("tornado")
				step = 14
		14:
			Input.action_release("tornado")
			if t > 12.1:
				_shot("tornado_after")
				step = 15
		15:
			if t > 12.7:
				# Крюк-кошка через яму во дворе
				p.global_position = Vector3(0, 1.2, -103.5)
				p.rotation.y = 0.0
				p.head.rotation.x = 0.26
				p.velocity = Vector3.ZERO
				Input.action_press("hook")
				step = 16
		16:
			Input.action_release("hook")
			if t > 13.3:
				_shot("hook_flight")
				step = 17
		17:
			if t > 14.6:
				_shot("hook_done")
				step = 18
		18:
			if t > 15.2:
				# Обзор двора с ямой
				p.global_position = Vector3(0, 2.0, -106.0)
				p.rotation.y = 0.0
				p.head.rotation.x = -0.3
				p.velocity = Vector3.ZERO
				step = 19
		19:
			if t > 15.9:
				_shot("courtyard")
				step = 20
		20:
			if t > 16.3:
				# Обзор крыш
				p.global_position = Vector3(3, 7.5, -146)
				p.rotation.y = 0.0
				p.head.rotation.x = -0.12
				p.velocity = Vector3.ZERO
				step = 21
		21:
			if t > 17.0:
				_shot("roofs")
				step = 22
		22:
			if t > 17.4:
				# Тест стола: встаём перед уличным столиком, рядом спавним бегуна
				p.global_position = Vector3(-5.0, 1.2, -11.3)
				p.rotation.y = 0.0
				p.head.rotation.x = -0.25
				p.velocity = Vector3.ZERO
				var e := Enemy.create(Vector3(-5.0, 0.1, -17.0), Enemy.Type.RUNNER)
				Game.I.add_child(e)
				var e2 := Enemy.create(Vector3(-3.4, 0.1, -15.0), Enemy.Type.SHOOTER)
				Game.I.add_child(e2)
				step = 23
		23:
			if t > 18.1:
				_print_tables("before")
				_shot("table_before")
				Input.action_press("attack")
				step = 24
		24:
			Input.action_release("attack")
			if t > 18.9:
				_print_tables("after")
				_shot("table_after")
				step = 25
		25:
			if t > 19.4:
				# Тест отбивания шара
				p.global_position = Vector3(0, 1.2, -30)
				p.rotation.y = 0.0
				p.head.rotation.x = 0.0
				p.velocity = Vector3.ZERO
				test_proj = Projectile.new()
				test_proj.vel = Vector3(0, 0, 6.0)
				Game.I.add_child(test_proj)
				test_proj.global_position = Vector3(0, 1.6, -34.5)
				step = 26
		26:
			if t > 19.9:
				Input.action_press("attack")
				step = 27
		27:
			Input.action_release("attack")
			if t > 20.5:
				if is_instance_valid(test_proj):
					print("DEFLECT: deflected=%s vel=%s" % [test_proj.deflected, test_proj.vel])
				else:
					print("DEFLECT: projectile freed (hit wall/enemy)")
				_shot("deflect")
				step = 28
		28:
			if t > 21.0:
				# Телепорт в финиш-зону текущего уровня
				p.global_position = (Game.I.level_def["finish_pos"] as Vector3) + Vector3(0, -0.4, 0)
				p.head.rotation.x = 0.0
				p.velocity = Vector3.ZERO
				step = 29
		29:
			if t > 22.0:
				_shot("finish")
				step = 30
		30:
			if t > 22.8:
				print("DEBUG DRIVER DONE, shots: ", shots_taken)
				get_tree().quit(0)


func _print_tables(tag: String) -> void:
	for c in Game.I.get_children():
		if c is Table:
			var tb := c as Table
			if tb.global_position.z > -20:
				print("TABLE %s: pos=%s sleeping=%s" % [tag, tb.global_position, tb.sleeping])
