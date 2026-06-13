class_name Table
extends KillerProp

# Столик: можно шлёпнуть, торнадить или запустить в злодея.
# При сильном ударе разлетается на доски, доски тоже убивают.

var _shattered := false


func _on_contact(body: Node) -> void:
	super(body)
	if not _shattered and linear_velocity.length() > 6.0:
		shatter()


func shatter() -> void:
	if _shattered:
		return
	_shattered = true
	Game.I.sfx.play("crack", 0.9, 2.0)
	Game.I.ui.popup("В ЩЕПКИ!", Color(0.85, 0.6, 0.3))
	for i in 6:
		var plank := KillerProp.new()
		plank.kill_label = "ДОСКОЙ"
		plank.mass = 0.8
		plank.collision_layer = 16
		plank.collision_mask = 1 | 2 | 8 | 16
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.55, 0.06, 0.24)
		col.shape = shape
		plank.add_child(col)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.55, 0.06, 0.24)
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.48, 0.32, 0.16) if i % 2 == 0 else Color(0.36, 0.23, 0.11)
		mi.material_override = mat
		plank.add_child(mi)
		Game.I.add_child(plank)
		plank.global_position = global_position + Vector3(
			randf_range(-0.5, 0.5), 0.4 + randf_range(0, 0.4), randf_range(-0.4, 0.4))
		plank.rotation = Vector3(randf_range(0, TAU), randf_range(0, TAU), randf_range(0, TAU))
		plank.linear_velocity = linear_velocity * randf_range(0.6, 1.1) \
			+ Vector3(randf_range(-3, 3), randf_range(1, 4), randf_range(-3, 3))
		plank.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
		Game.I.get_tree().create_timer(7.0).timeout.connect(plank.queue_free)
	queue_free()


static func create(pos: Vector3, rot_y_deg: float, _color: Color) -> Table:
	var t := Table.new()
	t.kill_label = "СТОЛОМ"
	t.position = pos
	t.rotation_degrees = Vector3(0, rot_y_deg, 0)
	t.mass = 7.0
	t.collision_layer = 16
	t.collision_mask = 1 | 2 | 8 | 16

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.35, 0.8, 0.95)
	col.shape = box
	col.position = Vector3(0, 0.4, 0)
	t.add_child(col)

	var model: Node3D = (load("res://assets/models/table_wood.glb") as PackedScene).instantiate()
	t.add_child(model)
	return t
